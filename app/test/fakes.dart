import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:gate/ble/gate_ble.dart';
import 'package:gate/ble/models.dart';
import 'package:gate/ble/settings.dart';

const statusJson =
    '{"speed":42.4,"fix":true,"gnss":true,"sats":9,"lat":48.137154,'
    '"lon":11.576124,"hdop":0.9,"temp":21.3,"hum":45.0,"batt":12.61,'
    '"battLow":11.8,"battCrit":11.2,"ign":true,"net":true,"rssi":-85,'
    '"alarm":false,"gate":true,"busy":false,"cov":"ok","lowBatt":false,'
    '"outbox":0,"wifi":true,"up":123,"boot":17,"vib":3,"fw":"3.0.0"}';

const settingsJson =
    '{"admin":"+49123","pin":"","ssid":"GATE-Ninja","wpass":"change-me",'
    '"blepin":"123456","vibev":3,"entry":180,"armdel":15,"asms":5,"aquiet":15,'
    '"check":90,"covretry":12,"battlo":11.8,"battcr":11.2,"gauto":true,'
    '"wifiign":true}';

const infoJson =
    '{"serial":"A1B2C3D4E5F6","fw":"3.0.0","build":"Dec 21 2026 18:00:00",'
    '"hw":"rev 1","cores":2,"heap":142,"sketch":1650,"free":1920,"sht31":true,'
    '"wkTimer":12,"wkMotion":3,"wkIgn":20,"nonet":2,"smsIn":4,"smsOut":7,'
    '"lastNet":35,"lastSms":-1,"uptime":5400}';

GateStatus statusFrom(String json) => GateStatus.fromBytes(utf8.encode(json));

/// In-memory GATE for widget and service tests.
class FakeGateBle extends GateBle {
  FakeGateBle({this.autoRespond = true});

  /// Answer every command with ok.
  bool autoRespond;

  final scan = StreamController<List<ScanHit>>.broadcast();
  final scanningCtrl = StreamController<bool>.broadcast();
  final List<String> commands = [];
  final List<Map<String, dynamic>> settingsWrites = [];
  final List<String> otaControl = [];
  final List<int> otaChunkSizes = [];
  Map<String, dynamic> settings = jsonDecode(settingsJson);
  bool polling = false;
  int scans = 0;
  LinkError? connectError;
  final List<String> connects = [];

  @override
  int mtu = 517;

  @override
  Stream<List<ScanHit>> get scanResults => scan.stream;

  @override
  Stream<bool> get isScanning => scanningCtrl.stream;

  @override
  Future<void> startScan({
    Duration timeout = const Duration(seconds: 15),
  }) async {
    scans++;
  }

  @override
  Future<void> stopScan() async {}

  @override
  Future<void> connect(String id, {String? name}) async {
    connects.add(id);
    setState(LinkState(LinkPhase.connecting, deviceId: id, name: name));
    if (connectError != null) {
      setState(
        LinkState(
          LinkPhase.idle,
          deviceId: id,
          name: name,
          error: connectError,
        ),
      );
      throw GateBleException(connectError!);
    }
    setState(
      LinkState(LinkPhase.connected, deviceId: id, name: name, mtu: mtu),
    );
  }

  @override
  Future<void> disconnect() async => setState(LinkState.idle);

  /// Simulates a dropped link.
  void dropLink() => setState(
    LinkState(
      LinkPhase.reconnecting,
      deviceId: state.deviceId,
      name: state.name,
    ),
  );

  void pushStatus(GateStatus s) => emitStatus(s);
  void pushResponse(GateResponse r) => emitResponse(r);
  void pushLog(String line) => emitLog(line);
  void pushOta(OtaMessage m) => emitOta(m);

  @override
  bool get statusPolling => polling;

  @override
  Future<GateSettings> readSettings() async => GateSettings(Map.of(settings));

  @override
  Future<GateInfo> readInfo() async =>
      GateInfo(jsonDecode(infoJson) as Map<String, dynamic>);

  @override
  Future<void> writeCommandRaw(List<int> bytes) async {
    final c = utf8.decode(bytes);
    commands.add(c);
    if (autoRespond) {
      scheduleMicrotask(
        () => emitResponse(GateResponse(cmd: c, ok: true, msg: 'done $c')),
      );
    }
  }

  @override
  Future<void> writeSettingsRaw(List<int> bytes) async {
    final m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    settingsWrites.add(m);
    settings.addAll(m);
    scheduleMicrotask(
      () => emitResponse(
        const GateResponse(cmd: 'SETTINGS', ok: true, msg: 'saved'),
      ),
    );
  }

  @override
  Future<void> prepareOta() async {}

  @override
  Future<void> writeOtaControl(String text) async {
    otaControl.add(text);
    if (text.startsWith('BEGIN')) {
      scheduleMicrotask(
        () => emitOta(const OtaMessage(OtaKind.ready, chunk: 508)),
      );
    } else if (text == 'END') {
      scheduleMicrotask(() => emitOta(const OtaMessage(OtaKind.done)));
    }
  }

  @override
  Future<void> writeOtaData(Uint8List chunk) async {
    otaChunkSizes.add(chunk.length);
  }
}
