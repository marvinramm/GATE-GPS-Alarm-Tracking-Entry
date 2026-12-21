/// Constants of the GATE BLE protocol (docs/ble-protocol.md).
library;

class GateUuids {
  GateUuids._();

  static const service = '47415445-0000-4c2b-9f1d-6a7e5a3b0001';
  static const status = '47415445-0000-4c2b-9f1d-6a7e5a3b0002';
  static const command = '47415445-0000-4c2b-9f1d-6a7e5a3b0003';
  static const response = '47415445-0000-4c2b-9f1d-6a7e5a3b0004';
  static const settings = '47415445-0000-4c2b-9f1d-6a7e5a3b0005';
  static const info = '47415445-0000-4c2b-9f1d-6a7e5a3b0006';
  static const log = '47415445-0000-4c2b-9f1d-6a7e5a3b0007';
  static const otaControl = '47415445-0000-4c2b-9f1d-6a7e5a3b0008';
  static const otaData = '47415445-0000-4c2b-9f1d-6a7e5a3b0009';
}

/// Advertised name prefix, followed by the 12 hex digit serial.
const gateNamePrefix = 'GATE_';

/// MTU requested right after connecting.
const gateRequestedMtu = 517;

/// Default passkey of the public firmware.
const gateDefaultPin = '123456';

/// Returns the serial for an advertised name, or null if it is no GATE.
String? serialFromName(String name) {
  if (!name.startsWith(gateNamePrefix)) return null;
  final s = name.substring(gateNamePrefix.length);
  return s.isEmpty ? null : s;
}

/// All commands of the COMMAND characteristic.
class GateCommand {
  const GateCommand(this.text, {this.danger = false, this.modem = false});

  /// Text written to COMMAND.
  final String text;

  /// Needs a confirm dialog.
  final bool danger;

  /// Queued on the modem, the answer may take up to a minute.
  final bool modem;

  static const gate = GateCommand('GATE');
  static const sw2 = GateCommand('SW2');
  static const gateAuto = GateCommand('GATE AUTO');
  static const gateStop = GateCommand('GATE STOP');
  static const buzzer = GateCommand('BUZZER');
  static const gpsOn = GateCommand('GPS ON', modem: true);
  static const gpsOff = GateCommand('GPS OFF', modem: true);
  static const locate = GateCommand('LOCATE', modem: true);
  static const alarmOn = GateCommand('ALARM ON');
  static const alarmOff = GateCommand('ALARM OFF');
  static const modemOn = GateCommand('MODEM ON', modem: true);
  static const balance = GateCommand('BALANCE', modem: true);
  static const testSms = GateCommand('TESTSMS', modem: true);
  static const wifiOn = GateCommand('WIFI ON');
  static const wifiOff = GateCommand('WIFI OFF');
  static const lowBattReset = GateCommand('LOWBATT RESET');
  static const coverageReset = GateCommand('COVERAGE RESET');
  static const bleForget = GateCommand('BLE FORGET', danger: true);
  static const sleep = GateCommand('SLEEP', danger: true);
  static const reboot = GateCommand('REBOOT', danger: true);
  static const factory = GateCommand('FACTORY', danger: true);

  static const all = [
    gate,
    sw2,
    gateAuto,
    gateStop,
    buzzer,
    gpsOn,
    gpsOff,
    locate,
    alarmOn,
    alarmOff,
    modemOn,
    balance,
    testSms,
    wifiOn,
    wifiOff,
    lowBattReset,
    coverageReset,
    bleForget,
    sleep,
    reboot,
    factory,
  ];

  /// How long to wait for the RESPONSE notification.
  Duration get timeout =>
      modem ? const Duration(seconds: 75) : const Duration(seconds: 10);

  @override
  String toString() => text;
}
