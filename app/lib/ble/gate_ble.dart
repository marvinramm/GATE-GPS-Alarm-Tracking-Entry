import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'models.dart';
import 'ota.dart';
import 'protocol.dart';
import 'settings.dart';

/// Phase of the link to one GATE.
enum LinkPhase { idle, connecting, pairing, connected, reconnecting }

/// Why the last connect attempt failed.
enum LinkError {
  bluetoothOff,
  unsupported,
  permission,
  timeout,
  auth,
  notGate,
  failed,
}

@immutable
class LinkState {
  const LinkState(
    this.phase, {
    this.deviceId,
    this.name,
    this.error,
    this.detail,
    this.mtu = 23,
  });

  static const idle = LinkState(LinkPhase.idle);

  final LinkPhase phase;
  final String? deviceId;
  final String? name;
  final LinkError? error;
  final String? detail;
  final int mtu;

  String? get serial => name == null ? null : serialFromName(name!);

  bool get isOnline => phase == LinkPhase.connected;

  /// Connected now or trying to get back.
  bool get hasSession =>
      phase == LinkPhase.connected || phase == LinkPhase.reconnecting;

  @override
  String toString() => 'LinkState($phase $name $error $detail)';
}

/// A GATE found while scanning.
@immutable
class ScanHit {
  const ScanHit({required this.id, required this.name, required this.rssi});

  final String id;
  final String name;
  final int rssi;

  String get serial => serialFromName(name) ?? name;
}

/// Error of a single operation (read, write, command).
class GateBleException implements Exception {
  GateBleException(this.error, [this.detail]);

  final LinkError error;
  final String? detail;

  @override
  String toString() =>
      'GateBleException($error${detail == null ? '' : ': $detail'})';
}

/// The BLE service the UI talks to. [FbpGateBle] is the real implementation,
/// widget tests use a fake. Shared logic (command/response matching, log
/// buffer, streams) lives here so the fake exercises it too.
abstract class GateBle implements OtaTransport {
  GateBle();

  static const maxLogLines = 500;

  final _states = StreamController<LinkState>.broadcast();
  final _status = StreamController<GateStatus>.broadcast();
  final _responses = StreamController<GateResponse>.broadcast();
  final _logChanged = StreamController<void>.broadcast();
  final _ota = StreamController<OtaMessage>.broadcast();
  final List<String> _log = [];

  LinkState _state = LinkState.idle;
  GateStatus? _lastStatus;
  Future<void>? _commandChain;

  // ---- connection ----

  LinkState get state => _state;
  Stream<LinkState> get states => _states.stream;

  /// Results of the running scan (only GATE devices), sorted by RSSI.
  Stream<List<ScanHit>> get scanResults;
  Stream<bool> get isScanning;
  Future<void> startScan({Duration timeout = const Duration(seconds: 15)});
  Future<void> stopScan();

  /// Connects, requests the MTU, bonds and subscribes. Throws
  /// [GateBleException] and leaves [state] idle with the error set.
  Future<void> connect(String id, {String? name});

  /// User initiated disconnect, no reconnect.
  Future<void> disconnect();

  // ---- data ----

  GateStatus? get lastStatus => _lastStatus;
  Stream<GateStatus> get status => _status.stream;

  /// True when STATUS notify failed and the service polls every 2 s.
  bool get statusPolling;

  Stream<GateResponse> get responses => _responses.stream;

  Future<GateSettings> readSettings();
  Future<GateInfo> readInfo();

  /// Log lines, oldest first, at most [maxLogLines].
  List<String> get log => List.unmodifiable(_log);
  Stream<void> get logChanged => _logChanged.stream;

  void clearLog() {
    _log.clear();
    _logChanged.add(null);
  }

  @override
  Stream<OtaMessage> get otaMessages => _ota.stream;

  // ---- for implementations ----

  @protected
  void setState(LinkState s) {
    _state = s;
    _states.add(s);
  }

  @protected
  void emitStatus(GateStatus s) {
    _lastStatus = s;
    _status.add(s);
  }

  @protected
  void emitResponse(GateResponse r) => _responses.add(r);

  @protected
  void emitOta(OtaMessage m) => _ota.add(m);

  @protected
  void emitLog(String text) {
    for (final line in text.split('\n')) {
      final l = line.trimRight();
      if (l.isEmpty) continue;
      _log.add(l);
    }
    if (_log.length > maxLogLines) {
      _log.removeRange(0, _log.length - maxLogLines);
    }
    _logChanged.add(null);
  }

  /// Raw write to COMMAND.
  @protected
  Future<void> writeCommandRaw(List<int> bytes);

  /// Raw write to SETTINGS.
  @protected
  Future<void> writeSettingsRaw(List<int> bytes);

  // ---- commands ----

  /// Sends [command] and waits for its RESPONSE. Commands are serialized.
  /// Throws [TimeoutException] if no answer arrives in time.
  Future<GateResponse> sendCommand(String command, {Duration? timeout}) {
    final t =
        timeout ??
        GateCommand.all
            .firstWhere(
              (c) => c.text == command.toUpperCase(),
              orElse: () => GateCommand(command),
            )
            .timeout;
    return _serialized(
      () => _request(command, () => writeCommandRaw(utf8.encode(command)), t),
    );
  }

  /// Writes the changed keys and waits for the SETTINGS response.
  Future<GateResponse> writeSettings(
    Map<String, Object> changes, {
    Duration timeout = const Duration(seconds: 10),
  }) {
    return _serialized(
      () => _request(
        'SETTINGS',
        () => writeSettingsRaw(GateSettings.encode(changes)),
        timeout,
      ),
    );
  }

  Future<T> _serialized<T>(Future<T> Function() op) {
    final prev = _commandChain ?? Future<void>.value();
    final result = prev.then((_) => op());
    _commandChain = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  Future<GateResponse> _request(
    String cmd,
    Future<void> Function() write,
    Duration timeout,
  ) async {
    final c = Completer<GateResponse>();
    final sub = responses.listen((r) {
      if (!c.isCompleted && r.answers(cmd)) c.complete(r);
    });
    try {
      await write();
      return await c.future.timeout(timeout);
    } finally {
      unawaited(sub.cancel());
    }
  }

  @mustCallSuper
  void dispose() {
    _states.close();
    _status.close();
    _responses.close();
    _logChanged.close();
    _ota.close();
  }
}
