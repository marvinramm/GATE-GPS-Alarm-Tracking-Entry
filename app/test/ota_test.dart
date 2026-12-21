import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gate/ble/models.dart';
import 'package:gate/ble/ota.dart';

/// Scriptable OTA transport.
class FakeTransport implements OtaTransport {
  FakeTransport({
    this.mtu = 517,
    this.readyChunk = 508,
    this.beginAnswer,
    this.endAnswer = const OtaMessage(OtaKind.done),
    this.errorAfterChunks,
    this.silent = false,
  });

  @override
  int mtu;
  final int readyChunk;
  final OtaMessage? beginAnswer;
  final OtaMessage endAnswer;

  /// Push an async error after this many chunks.
  final int? errorAfterChunks;

  /// Never answer (timeouts).
  final bool silent;

  final _ctrl = StreamController<OtaMessage>.broadcast();
  final control = <String>[];
  final chunks = <Uint8List>[];
  bool prepared = false;
  void Function(int chunkCount)? onChunk;

  @override
  Stream<OtaMessage> get otaMessages => _ctrl.stream;

  @override
  Future<void> prepareOta() async => prepared = true;

  @override
  Future<void> writeOtaControl(String text) async {
    control.add(text);
    if (silent) return;
    if (text.startsWith('BEGIN ')) {
      final a = beginAnswer ?? OtaMessage(OtaKind.ready, chunk: readyChunk);
      scheduleMicrotask(() => _ctrl.add(a));
    } else if (text == 'END') {
      scheduleMicrotask(() => _ctrl.add(endAnswer));
    }
  }

  @override
  Future<void> writeOtaData(Uint8List chunk) async {
    // Copy: the updater passes views of the image.
    chunks.add(Uint8List.fromList(chunk));
    if (chunks.length % 129 == 0) {
      _ctrl.add(OtaMessage(OtaKind.progress, bytes: chunks.length * 508));
    }
    if (errorAfterChunks != null && chunks.length == errorAfterChunks) {
      _ctrl.add(const OtaMessage(OtaKind.error, msg: 'flash write failed'));
    }
    onChunk?.call(chunks.length);
    await Future<void>.delayed(Duration.zero);
  }
}

Uint8List image(int size) {
  final b = Uint8List(size);
  for (var i = 0; i < size; i++) {
    b[i] = i & 0xFF;
  }
  b[0] = 0xE9;
  return b;
}

void main() {
  group('file check', () {
    test('refuses merged, bootloader, partition, full images', () {
      for (final n in [
        'GATE_v3.0.0_full.bin',
        'GATE_v3.0.0.merged.bin',
        'bootloader.bin',
        'partition-table.bin',
        'GATE_FULL.bin',
      ]) {
        expect(
          OtaUpdater.checkFile(n, image(100)),
          OtaFileError.mergedImage,
          reason: n,
        );
      }
    });

    test('checks the magic byte and size', () {
      expect(OtaUpdater.checkFile('GATE_v3.0.0.bin', image(100)), isNull);
      final bad = image(100)..[0] = 0x00;
      expect(
        OtaUpdater.checkFile('GATE_v3.0.0.bin', bad),
        OtaFileError.notAppImage,
      );
      expect(OtaUpdater.checkFile('a.bin', Uint8List(0)), OtaFileError.empty);
    });
  });

  group('upload', () {
    test('BEGIN size, chunks of the announced size in order, END', () async {
      final t = FakeTransport();
      final img = image(508 * 10 + 77);
      final u = OtaUpdater(t);
      final phases = <OtaPhase>[];
      u.progress.listen((p) => phases.add(p.phase));
      final r = await u.run(img);
      await Future<void>.delayed(Duration.zero); // deliver queued events
      expect(r.phase, OtaPhase.done);
      expect(t.prepared, isTrue);
      expect(t.control, ['BEGIN ${img.length}', 'END']);
      expect(t.chunks.length, 11);
      expect(t.chunks.take(10).every((c) => c.length == 508), isTrue);
      expect(t.chunks.last.length, 77);
      expect(t.chunks.expand((c) => c).toList(), img.toList());
      expect(phases.first, OtaPhase.starting);
      expect(phases, contains(OtaPhase.sending));
      expect(phases, contains(OtaPhase.verifying));
      expect(phases.last, OtaPhase.done);
      expect(r.sent, img.length);
    });

    test('chunk is limited by the MTU', () async {
      final t = FakeTransport(mtu: 247);
      final r = await OtaUpdater(t).run(image(1000));
      expect(r.phase, OtaPhase.done);
      expect(t.chunks.map((c) => c.length).toList(), [244, 244, 244, 244, 24]);
    });

    test('smaller announced chunk wins over the MTU', () async {
      final t = FakeTransport(readyChunk: 100);
      await OtaUpdater(t).run(image(250));
      expect(t.chunks.map((c) => c.length).toList(), [100, 100, 50]);
    });

    test('error at BEGIN sends no data', () async {
      final t = FakeTransport(
        beginAnswer: const OtaMessage(OtaKind.error, msg: 'too big'),
      );
      final r = await OtaUpdater(t).run(image(5000));
      expect(r.phase, OtaPhase.failed);
      expect(r.message, 'too big');
      expect(t.chunks, isEmpty);
      expect(t.control, ['BEGIN 5000']);
    });

    test('error notification during the transfer stops it', () async {
      final t = FakeTransport(errorAfterChunks: 3);
      final r = await OtaUpdater(t).run(image(508 * 20));
      expect(r.phase, OtaPhase.failed);
      expect(r.message, 'flash write failed');
      expect(t.chunks.length, 3);
      expect(t.control, isNot(contains('END')));
    });

    test('bad image at END', () async {
      final t = FakeTransport(
        endAnswer: const OtaMessage(OtaKind.error, msg: 'verify failed'),
      );
      final r = await OtaUpdater(t).run(image(2000));
      expect(r.phase, OtaPhase.failed);
      expect(r.message, 'verify failed');
      expect(t.control.last, 'END');
    });

    test('abort writes ABORT', () async {
      final t = FakeTransport();
      final u = OtaUpdater(t);
      t.onChunk = (n) {
        if (n == 5) u.abort();
      };
      final r = await u.run(image(508 * 20));
      expect(r.phase, OtaPhase.aborted);
      expect(t.chunks.length, 5);
      expect(t.control.last, 'ABORT');
    });

    test('no answer to BEGIN times out and aborts', () async {
      final t = FakeTransport(silent: true);
      final u = OtaUpdater(t, beginTimeout: const Duration(milliseconds: 50));
      final r = await u.run(image(100));
      expect(r.phase, OtaPhase.failed);
      expect(r.message, 'timeout');
      expect(t.control, ['BEGIN 100', 'ABORT']);
    });

    test('write failure aborts', () async {
      final t = _ThrowingTransport();
      final r = await OtaUpdater(t).run(image(2000));
      expect(r.phase, OtaPhase.failed);
      expect(t.control.last, 'ABORT');
    });

    test('progress has speed and eta', () async {
      final t = FakeTransport();
      final u = OtaUpdater(t);
      final sending = <OtaProgress>[];
      u.progress.listen((p) {
        if (p.phase == OtaPhase.sending) sending.add(p);
      });
      await u.run(image(508 * 4));
      await Future<void>.delayed(Duration.zero);
      expect(sending, isNotEmpty);
      expect(sending.last.sent, 508 * 4);
      expect(sending.last.fraction, 1.0);
      expect(sending.last.chunk, 508);
    });
  });
}

class _ThrowingTransport extends FakeTransport {
  @override
  Future<void> writeOtaData(Uint8List chunk) async {
    if (chunks.length == 1) throw StateError('link lost');
    await super.writeOtaData(chunk);
  }
}
