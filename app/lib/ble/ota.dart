import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'models.dart';

/// Largest attribute value BLE allows in one write.
const int maxAttrLen = 512;

/// What the OTA flow needs from the BLE link.
abstract class OtaTransport {
  /// Negotiated ATT MTU.
  int get mtu;

  /// Notifications of OTA_CONTROL.
  Stream<OtaMessage> get otaMessages;

  /// Enables OTA_CONTROL notifications.
  Future<void> prepareOta();

  /// Writes text to OTA_CONTROL.
  Future<void> writeOtaControl(String text);

  /// Writes one chunk to OTA_DATA, with response.
  Future<void> writeOtaData(Uint8List chunk);
}

/// Reasons to refuse a firmware file before uploading.
enum OtaFileError { empty, mergedImage, notAppImage, tooLarge }

enum OtaPhase { idle, starting, sending, verifying, done, failed, aborted }

class OtaProgress {
  const OtaProgress(
    this.phase, {
    this.sent = 0,
    this.total = 0,
    this.bytesPerSecond = 0,
    this.eta,
    this.message,
    this.chunk = 0,
  });

  final OtaPhase phase;
  final int sent;
  final int total;
  final double bytesPerSecond;
  final Duration? eta;

  /// Error text from GATE or the BLE stack.
  final String? message;

  /// Chunk size in use.
  final int chunk;

  double get fraction => total == 0 ? 0 : sent / total;

  bool get running =>
      phase == OtaPhase.starting ||
      phase == OtaPhase.sending ||
      phase == OtaPhase.verifying;
}

/// Firmware update over BLE as described in docs/ble-protocol.md:
/// BEGIN size, chunks with response, END, ABORT.
class OtaUpdater {
  OtaUpdater(
    this.transport, {
    this.beginTimeout = const Duration(seconds: 30),
    this.endTimeout = const Duration(seconds: 60),
  });

  final OtaTransport transport;
  final Duration beginTimeout;
  final Duration endTimeout;

  /// ESP32 application images start with this magic byte.
  static const imageMagic = 0xE9;

  /// Largest sensible app image (OTA partition of the 4 MB layouts).
  static const maxImageSize = 4 * 1024 * 1024;

  static const _badNames = ['full', 'merged', 'bootloader', 'partition'];

  /// Checks file name and first byte. Returns null if the file looks fine.
  static OtaFileError? checkFile(String name, Uint8List bytes) {
    final n = name.toLowerCase();
    if (_badNames.any(n.contains)) return OtaFileError.mergedImage;
    if (bytes.isEmpty) return OtaFileError.empty;
    if (bytes.length > maxImageSize) return OtaFileError.tooLarge;
    if (bytes[0] != imageMagic) return OtaFileError.notAppImage;
    return null;
  }

  final _progress = StreamController<OtaProgress>.broadcast();
  OtaProgress _last = const OtaProgress(OtaPhase.idle);
  bool _abort = false;
  Completer<OtaMessage>? _waiter;
  OtaMessage? _asyncError;

  Stream<OtaProgress> get progress => _progress.stream;
  OtaProgress get current => _last;

  void _emit(OtaProgress p) {
    _last = p;
    if (!_progress.isClosed) _progress.add(p);
  }

  /// Requests cancellation. The running [run] writes ABORT and ends with
  /// [OtaPhase.aborted].
  void abort() {
    _abort = true;
    final w = _waiter;
    if (w != null && !w.isCompleted) {
      w.complete(const OtaMessage(OtaKind.aborted));
    }
  }

  /// Uploads [image]. Never throws, the result is the final progress.
  Future<OtaProgress> run(Uint8List image) async {
    _abort = false;
    _asyncError = null;
    final total = image.length;
    _emit(OtaProgress(OtaPhase.starting, total: total));

    final sub = transport.otaMessages.listen((m) {
      if (m.kind == OtaKind.progress) return;
      final w = _waiter;
      if (w != null && !w.isCompleted) {
        w.complete(m);
      } else if (m.kind == OtaKind.error || m.kind == OtaKind.aborted) {
        _asyncError = m;
      }
    });

    var sent = 0;
    var chunk = 0;
    try {
      await transport.prepareOta();
      final ready = await _ask('BEGIN $total', beginTimeout);
      if (_abort) return await _aborted(sent, total);
      if (ready.kind != OtaKind.ready) return _fail(ready, sent, total);

      // ATT allows at most 512 bytes per attribute value, Android enforces
      // it even when the MTU (517) would allow 514.
      final mtuPayload = math.min(transport.mtu - 3, maxAttrLen);
      chunk = math.min(ready.chunk ?? mtuPayload, mtuPayload);
      if (chunk <= 0) {
        return _fail(const OtaMessage(OtaKind.error, msg: 'mtu'), 0, total);
      }

      final watch = Stopwatch()..start();
      var lastEmit = -1000;
      while (sent < total) {
        if (_abort) return await _aborted(sent, total);
        final err = _asyncError;
        if (err != null) return _fail(err, sent, total);
        final end = math.min(sent + chunk, total);
        await transport.writeOtaData(Uint8List.sublistView(image, sent, end));
        sent = end;
        final ms = watch.elapsedMilliseconds;
        if (ms - lastEmit >= 100 || sent == total) {
          lastEmit = ms;
          final bps = ms == 0 ? 0.0 : sent * 1000 / ms;
          _emit(
            OtaProgress(
              OtaPhase.sending,
              sent: sent,
              total: total,
              chunk: chunk,
              bytesPerSecond: bps,
              eta: bps <= 0
                  ? null
                  : Duration(
                      milliseconds: ((total - sent) * 1000 / bps).round(),
                    ),
            ),
          );
        }
      }

      final err = _asyncError;
      if (err != null) return _fail(err, sent, total);
      _emit(OtaProgress(OtaPhase.verifying, sent: sent, total: total));
      final done = await _ask('END', endTimeout);
      if (_abort) return await _aborted(sent, total);
      if (done.kind != OtaKind.done) return _fail(done, sent, total);
      final p = OtaProgress(OtaPhase.done, sent: sent, total: total);
      _emit(p);
      return p;
    } on TimeoutException {
      await _tryAbortWrite();
      return _fail(
        const OtaMessage(OtaKind.error, msg: 'timeout'),
        sent,
        total,
      );
    } catch (e) {
      await _tryAbortWrite();
      return _fail(OtaMessage(OtaKind.error, msg: '$e'), sent, total);
    } finally {
      _waiter = null;
      unawaited(sub.cancel());
    }
  }

  Future<OtaMessage> _ask(String text, Duration timeout) async {
    final w = _waiter = Completer<OtaMessage>();
    await transport.writeOtaControl(text);
    return w.future.timeout(timeout);
  }

  Future<OtaProgress> _aborted(int sent, int total) async {
    await _tryAbortWrite();
    final p = OtaProgress(OtaPhase.aborted, sent: sent, total: total);
    _emit(p);
    return p;
  }

  Future<void> _tryAbortWrite() async {
    try {
      await transport.writeOtaControl('ABORT');
    } catch (_) {
      // Link may be gone already.
    }
  }

  OtaProgress _fail(OtaMessage m, int sent, int total) {
    final p = OtaProgress(
      m.kind == OtaKind.aborted ? OtaPhase.aborted : OtaPhase.failed,
      sent: sent,
      total: total,
      message:
          m.msg ?? (m.kind == OtaKind.unknown ? 'unexpected answer' : null),
    );
    _emit(p);
    return p;
  }

  void dispose() => _progress.close();
}

/// Encodes control text.
List<int> otaControlBytes(String text) => utf8.encode(text);
