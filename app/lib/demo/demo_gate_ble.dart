import 'dart:async';
import 'dart:typed_data';

import '../ble/gate_ble.dart';
import '../ble/models.dart';
import '../ble/settings.dart';

/// A GATE that exists only in memory, for screenshots and trying the app
/// without hardware. All values are placeholders.
class DemoGateBle extends GateBle {
  DemoGateBle();

  static const deviceId = 'DE:MO:00:00:00:01';
  static const deviceName = 'GATE_A1B2C3D4E5F6';

  /// Public place (Brandenburger Tor, Berlin).
  static const lat = 52.516275;
  static const lon = 13.377704;

  final _scan = StreamController<List<ScanHit>>.broadcast();
  final _scanning = StreamController<bool>.broadcast();
  Timer? _scanTimer;
  Timer? _statusTimer;
  int _up = 187;
  bool _alarm = false;
  bool _gateAuto = false;
  bool _gnss = true;
  bool _wifi = true;

  final Map<String, dynamic> _settings = {
    'admin': '+49...',
    'pin': '',
    'ssid': 'GATE',
    'wpass': 'change-me',
    'blepin': '123456',
    'vibev': 3,
    'entry': 180,
    'armdel': 15,
    'asms': 5,
    'aquiet': 15,
    'check': 90,
    'covretry': 12,
    'battlo': 11.8,
    'battcr': 11.2,
    'gauto': false,
    'wifiign': true,
  };

  static const _info = <String, dynamic>{
    'serial': 'A1B2C3D4E5F6',
    'fw': '3.0.0',
    'build': 'Dec 21 2026 18:00:00',
    'hw': 'rev 1',
    'cores': 2,
    'heap': 168,
    'sketch': 1412,
    'free': 1920,
    'sht31': true,
    'wkTimer': 41,
    'wkMotion': 6,
    'wkIgn': 23,
    'nonet': 1,
    'smsIn': 4,
    'smsOut': 9,
    'lastNet': 0,
    'lastSms': 312,
    'uptime': 2885,
  };

  static const _bootLog = [
    '00:00:00 INFO GATE 3.0.0 (Dec 21 2026 18:00:00), boot 18',
    '00:00:00 INFO wake-up: ignition',
    '00:00:00  OK  settings loaded',
    '00:00:01  OK  SHT31 found',
    '00:00:01  OK  ignition came on',
    '00:00:01 INFO battery 12.71 V',
    '00:00:02  OK  Wi-Fi access point GATE on 192.168.4.1',
    '00:00:03  OK  BLE advertising as GATE_A1B2C3D4E5F6',
    '00:00:03 INFO powering up the modem',
    '00:00:05 INFO modem answers, SIM ready',
    '00:00:06 INFO waiting for the network, up to 60 s',
    '00:00:14  OK  registered, CSQ 17 (-79 dBm)',
    '00:00:14 INFO inbox empty',
    '00:00:15 INFO GNSS on',
    '00:00:24 INFO door remote: button 1 pulse',
    '00:00:31  OK  fix after 16 s, 8 satellites',
    '00:00:52 INFO BLE client connected',
    '00:00:53  OK  BLE bonded, encrypted link',
    '00:01:10 INFO 11 satellites, HDOP 0.8',
    '00:01:30 INFO battery 12.68 V, charging',
    '00:02:00 INFO climate 8.4 C, 61 %',
    '00:02:12 INFO web client 192.168.4.2',
    '00:02:40 INFO status SMS queue empty',
    '00:03:00 INFO battery 12.68 V',
    '00:03:05 INFO STATUS subscribed',
  ];

  GateStatus _status() => GateStatus(
    speed: 0,
    fix: _gnss,
    gnss: _gnss,
    sats: _gnss ? 11 : 0,
    lat: _gnss ? lat : 0,
    lon: _gnss ? lon : 0,
    hdop: 0.8,
    temp: 8.4,
    hum: 61,
    batt: 12.68,
    battLow: (_settings['battlo'] as num).toDouble(),
    battCrit: (_settings['battcr'] as num).toDouble(),
    ign: true,
    net: true,
    rssi: -79,
    alarm: _alarm,
    gate: _gateAuto,
    busy: false,
    cov: 'ok',
    lowBatt: false,
    outbox: 0,
    wifi: _wifi,
    up: _up,
    boot: 18,
    vib: 0,
    fw: '3.0.0',
  );

  @override
  int get mtu => 517;

  @override
  bool get statusPolling => false;

  @override
  Stream<List<ScanHit>> get scanResults => _scan.stream;

  @override
  Stream<bool> get isScanning => _scanning.stream;

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    _scanTimer?.cancel();
    _scanning.add(true);
    const hit = ScanHit(id: deviceId, name: deviceName, rssi: -58);
    var n = 0;
    _scanTimer = Timer.periodic(const Duration(milliseconds: 700), (t) {
      _scan.add(const [hit]);
      if (++n * 700 >= timeout.inMilliseconds) {
        t.cancel();
        _scanning.add(false);
      }
    });
  }

  @override
  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanning.add(false);
  }

  @override
  Future<void> connect(String id, {String? name}) async {
    await stopScan();
    setState(LinkState(LinkPhase.connecting, deviceId: id, name: name));
    await Future<void>.delayed(const Duration(milliseconds: 400));
    setState(LinkState(LinkPhase.pairing, deviceId: id, name: name, mtu: 517));
    await Future<void>.delayed(const Duration(milliseconds: 600));
    clearLog();
    for (final l in _bootLog) {
      emitLog(l);
    }
    emitStatus(_status());
    _statusTimer?.cancel();
    _statusTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _up++;
      emitStatus(_status());
    });
    setState(
      LinkState(
        LinkPhase.connected,
        deviceId: id,
        name: name ?? deviceName,
        mtu: 517,
      ),
    );
  }

  @override
  Future<void> disconnect() async {
    _statusTimer?.cancel();
    setState(LinkState.idle);
  }

  @override
  Future<GateSettings> readSettings() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return GateSettings(Map.of(_settings));
  }

  @override
  Future<GateInfo> readInfo() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return GateInfo({..._info, 'uptime': 2885 + _up ~/ 60});
  }

  String _stamp() {
    final s = _up;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(s ~/ 3600)}:${two(s ~/ 60 % 60)}:${two(s % 60)}';
  }

  @override
  Future<void> writeCommandRaw(List<int> bytes) async {
    final cmd = String.fromCharCodes(bytes).trim().toUpperCase();
    final msg = switch (cmd) {
      'GATE' => 'door pulse sent',
      'SW2' => 'button 2 sent',
      'GATE AUTO' => 'door remote repeating',
      'GATE STOP' => 'door remote stopped',
      'BUZZER' => 'buzzer 2 s',
      'GPS ON' => 'GNSS on',
      'GPS OFF' => 'GNSS off',
      'LOCATE' => 'fix, 11 satellites',
      'ALARM ON' => 'alarm armed',
      'ALARM OFF' => 'alarm cleared',
      'MODEM ON' => 'registered, -79 dBm',
      'BALANCE' => 'credit 9.87 EUR',
      'TESTSMS' => 'status SMS sent',
      'WIFI ON' => 'Wi-Fi access point on',
      'WIFI OFF' => 'Wi-Fi access point off',
      'LOWBATT RESET' => 'low battery latch cleared',
      'COVERAGE RESET' => 'coverage state cleared',
      'BLE FORGET' => 'all bonds deleted (demo)',
      'SLEEP' => 'ignition is on, sleep refused',
      'REBOOT' => 'restarting (demo)',
      'FACTORY' => 'settings cleared (demo)',
      _ => 'unknown command',
    };
    final ok = cmd != 'SLEEP' && msg != 'unknown command';
    switch (cmd) {
      case 'GATE AUTO':
        _gateAuto = true;
      case 'GATE STOP':
        _gateAuto = false;
      case 'ALARM ON':
        _alarm = true;
      case 'ALARM OFF':
        _alarm = false;
      case 'GPS ON':
        _gnss = true;
      case 'GPS OFF':
        _gnss = false;
      case 'WIFI ON':
        _wifi = true;
      case 'WIFI OFF':
        _wifi = false;
    }
    Timer(const Duration(milliseconds: 300), () {
      emitLog('${_stamp()} ${ok ? ' OK ' : 'WARN'} $cmd: $msg');
      emitResponse(GateResponse(cmd: cmd, ok: ok, msg: msg));
      emitStatus(_status());
    });
  }

  @override
  Future<void> writeSettingsRaw(List<int> bytes) async {
    final m = decodeJsonObject(bytes);
    _settings.addAll(m);
    Timer(const Duration(milliseconds: 300), () {
      emitLog('${_stamp()}  OK  settings saved (${m.keys.join(', ')})');
      emitResponse(const GateResponse(cmd: 'SETTINGS', ok: true, msg: 'saved'));
    });
  }

  // Firmware update: accepts everything, nothing is flashed.
  @override
  Future<void> prepareOta() async {}

  @override
  Future<void> writeOtaControl(String text) async {
    Timer(const Duration(milliseconds: 200), () {
      if (text.startsWith('BEGIN')) {
        emitOta(const OtaMessage(OtaKind.ready, chunk: 508));
      } else if (text == 'END') {
        emitOta(const OtaMessage(OtaKind.done));
      } else if (text == 'ABORT') {
        emitOta(const OtaMessage(OtaKind.error, msg: 'aborted'));
      }
    });
  }

  @override
  Future<void> writeOtaData(Uint8List chunk) =>
      Future<void>.delayed(const Duration(milliseconds: 8));

  @override
  void dispose() {
    _scanTimer?.cancel();
    _statusTimer?.cancel();
    _scan.close();
    _scanning.close();
    super.dispose();
  }
}
