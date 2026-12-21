import 'dart:convert';

/// Decodes a characteristic value into a JSON object.
///
/// Throws [FormatException] when the bytes are no JSON object.
Map<String, dynamic> decodeJsonObject(List<int> bytes) {
  final text = utf8.decode(bytes, allowMalformed: true).trim();
  // Some stacks pad values with NUL bytes.
  final clean = text.replaceAll('\u0000', '');
  final v = jsonDecode(clean);
  if (v is! Map<String, dynamic>) {
    throw const FormatException('JSON object expected');
  }
  return v;
}

double? _d(Object? v) => v is num ? v.toDouble() : null;
int _i(Object? v, [int def = 0]) => v is num ? v.toInt() : def;
bool _b(Object? v) => v == true || v == 1;
String _s(Object? v, [String def = '']) => v is String ? v : def;

/// Live data from the STATUS characteristic.
class GateStatus {
  const GateStatus({
    this.speed = 0,
    this.fix = false,
    this.gnss = false,
    this.sats = 0,
    this.lat = 0,
    this.lon = 0,
    this.hdop = 0,
    this.temp,
    this.hum,
    this.batt = 0,
    this.battLow = 11.8,
    this.battCrit = 11.2,
    this.ign = false,
    this.net = false,
    this.rssi = 0,
    this.alarm = false,
    this.gate = false,
    this.busy = false,
    this.cov = 'ok',
    this.lowBatt = false,
    this.outbox = 0,
    this.wifi = false,
    this.up = 0,
    this.boot = 0,
    this.vib = 0,
    this.fw = '',
  });

  factory GateStatus.fromJson(Map<String, dynamic> j) => GateStatus(
    speed: _d(j['speed']) ?? 0,
    fix: _b(j['fix']),
    gnss: _b(j['gnss']),
    sats: _i(j['sats']),
    lat: _d(j['lat']) ?? 0,
    lon: _d(j['lon']) ?? 0,
    hdop: _d(j['hdop']) ?? 0,
    temp: _d(j['temp']),
    hum: _d(j['hum']),
    batt: _d(j['batt']) ?? 0,
    battLow: _d(j['battLow']) ?? 11.8,
    battCrit: _d(j['battCrit']) ?? 11.2,
    ign: _b(j['ign']),
    net: _b(j['net']),
    rssi: _i(j['rssi']),
    alarm: _b(j['alarm']),
    gate: _b(j['gate']),
    busy: _b(j['busy']),
    cov: _s(j['cov'], 'ok'),
    lowBatt: _b(j['lowBatt']),
    outbox: _i(j['outbox']),
    wifi: _b(j['wifi']),
    up: _i(j['up']),
    boot: _i(j['boot']),
    vib: _i(j['vib']),
    fw: _s(j['fw']),
  );

  factory GateStatus.fromBytes(List<int> b) =>
      GateStatus.fromJson(decodeJsonObject(b));

  final double speed;
  final bool fix;
  final bool gnss;
  final int sats;
  final double lat;
  final double lon;
  final double hdop;
  final double? temp;
  final double? hum;
  final double batt;
  final double battLow;
  final double battCrit;
  final bool ign;
  final bool net;
  final int rssi;
  final bool alarm;
  final bool gate;
  final bool busy;
  final String cov;
  final bool lowBatt;
  final int outbox;
  final bool wifi;
  final int up;
  final int boot;
  final int vib;
  final String fw;

  bool get coverageBad => cov == 'bad';

  /// Coordinates are only meaningful with a fix or a stored position.
  bool get hasPosition => lat != 0 || lon != 0;

  BatteryLevel get batteryLevel {
    if (batt < battCrit) return BatteryLevel.bad;
    if (batt < battLow) return BatteryLevel.warn;
    return BatteryLevel.ok;
  }
}

enum BatteryLevel { ok, warn, bad }

/// A RESPONSE notification: `{"cmd":"GATE","ok":true,"msg":"door pulse sent"}`.
class GateResponse {
  const GateResponse({required this.cmd, required this.ok, required this.msg});

  factory GateResponse.fromJson(Map<String, dynamic> j) =>
      GateResponse(cmd: _s(j['cmd']), ok: _b(j['ok']), msg: _s(j['msg']));

  factory GateResponse.fromBytes(List<int> b) =>
      GateResponse.fromJson(decodeJsonObject(b));

  final String cmd;
  final bool ok;
  final String msg;

  bool get isBusy => !ok && msg.toLowerCase() == 'busy';

  /// True if this response answers [command] (case insensitive). Responses
  /// without `cmd` (like the busy answer) match any command.
  bool answers(String command) {
    if (cmd.isEmpty) return true;
    final c = cmd.trim().toUpperCase();
    final w = command.trim().toUpperCase();
    return c == w || w.startsWith('$c ') || c.startsWith('$w ');
  }

  @override
  String toString() => '$cmd ${ok ? 'ok' : 'failed'}: $msg';
}

/// INFO characteristic, typed getters over the raw map so new keys still show.
class GateInfo {
  const GateInfo(this.raw);

  factory GateInfo.fromBytes(List<int> b) => GateInfo(decodeJsonObject(b));

  final Map<String, dynamic> raw;

  String get serial => _s(raw['serial']);
  String get fw => _s(raw['fw']);
  String get build => _s(raw['build']);
  String get hw => _s(raw['hw']);
  int get cores => _i(raw['cores']);
  int get heapKb => _i(raw['heap']);
  int get sketchKb => _i(raw['sketch']);
  int get freeKb => _i(raw['free']);
  bool get sht31 => _b(raw['sht31']);
  int get wkTimer => _i(raw['wkTimer']);
  int get wkMotion => _i(raw['wkMotion']);
  int get wkIgn => _i(raw['wkIgn']);
  int get nonet => _i(raw['nonet']);
  int get smsIn => _i(raw['smsIn']);
  int get smsOut => _i(raw['smsOut']);

  /// Minutes ago, -1 if never.
  int get lastNet => _i(raw['lastNet'], -1);
  int get lastSms => _i(raw['lastSms'], -1);

  /// Minutes since the first power-up.
  int get uptime => _i(raw['uptime']);
}

/// Message on OTA_CONTROL: `{"ota":"ready","chunk":508}` etc.
class OtaMessage {
  const OtaMessage(this.kind, {this.chunk, this.bytes, this.msg});

  factory OtaMessage.fromJson(Map<String, dynamic> j) {
    final k = switch (_s(j['ota']).toLowerCase()) {
      'ready' => OtaKind.ready,
      'progress' => OtaKind.progress,
      'done' => OtaKind.done,
      'error' => OtaKind.error,
      'aborted' || 'abort' => OtaKind.aborted,
      _ => OtaKind.unknown,
    };
    return OtaMessage(
      k,
      chunk: j['chunk'] is num ? (j['chunk'] as num).toInt() : null,
      bytes: j['bytes'] is num ? (j['bytes'] as num).toInt() : null,
      msg: j['msg'] is String ? j['msg'] as String : null,
    );
  }

  factory OtaMessage.fromBytes(List<int> b) =>
      OtaMessage.fromJson(decodeJsonObject(b));

  final OtaKind kind;
  final int? chunk;
  final int? bytes;
  final String? msg;
}

enum OtaKind { ready, progress, done, error, aborted, unknown }
