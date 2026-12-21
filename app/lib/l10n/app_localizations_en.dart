// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Find your GATE';

  @override
  String get scanHint =>
      'GATE is only reachable while it is awake: ignition on, alarm running or a short wake-up. In deep sleep its radio is off, so switch the ignition on first.';

  @override
  String get scanStart => 'Scan';

  @override
  String get scanStop => 'Stop scanning';

  @override
  String get scanning => 'Scanning…';

  @override
  String get scanEmpty =>
      'No GATE found. Switch the ignition on, stay close and scan again.';

  @override
  String scanFilterNote(String prefix) {
    return 'Only devices named $prefix… with the GATE service are listed.';
  }

  @override
  String get nearby => 'Nearby';

  @override
  String get lastDevice => 'Last device';

  @override
  String get connect => 'Connect';

  @override
  String get forgetDevice => 'Forget device';

  @override
  String serialLabel(String serial) {
    return 'Serial $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Connecting to $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Pairing with $name…';
  }

  @override
  String get pairingTitle => 'Pairing';

  @override
  String pairingHint(String pin) {
    return 'Enter the 6 digit PIN of your GATE (default $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android shows its pairing dialog now. If you do not see it, check the notifications. You only pair once, the bond survives restarts and deep sleep.';

  @override
  String get cancel => 'Cancel';

  @override
  String get errBluetoothOff => 'Bluetooth is off. Switch it on and try again.';

  @override
  String get errUnsupported => 'This phone does not support Bluetooth LE.';

  @override
  String get errPermission =>
      'Bluetooth permission missing. Allow \"Nearby devices\" (Android 11 and older: location) for GATE in the Android settings.';

  @override
  String get errTimeout =>
      'GATE did not answer. Is the ignition on and the phone close enough?';

  @override
  String get errAuth =>
      'Pairing failed. Check the PIN and try again. If the phones were deleted on GATE (BLE FORGET) or the PIN changed, remove GATE in the Bluetooth settings of your phone first.';

  @override
  String get errNotGate =>
      'This device does not offer the GATE service (firmware 3 or newer needed).';

  @override
  String get errFailed => 'Connection failed.';

  @override
  String errNoAnswer(String cmd) {
    return 'No answer from GATE to $cmd.';
  }

  @override
  String get connectionLost => 'Connection lost, reconnecting…';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get keepScreenOn => 'Keep screen on';

  @override
  String get screenStaysOn => 'Screen stays on while GATE is connected';

  @override
  String get screenNormal => 'Screen turns off as usual';

  @override
  String get tabHome => 'Status';

  @override
  String get tabControl => 'Control';

  @override
  String get tabSettings => 'Settings';

  @override
  String get tabDevice => 'Device';

  @override
  String get waitingForData => 'Waiting for data…';

  @override
  String get on => 'ON';

  @override
  String get off => 'off';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'search';

  @override
  String get pillDoorAuto => 'DOOR repeating';

  @override
  String get pillCoverageBad => 'Coverage bad';

  @override
  String get pillLowBatt => 'Low battery';

  @override
  String pillOutbox(int count) {
    return '$count SMS waiting';
  }

  @override
  String get pillBusy => 'busy';

  @override
  String get cardSats => 'Satellites';

  @override
  String get cardBatt => 'Battery';

  @override
  String get gpsSearching => 'Searching for satellites';

  @override
  String get gnssOff => 'GNSS is off';

  @override
  String get openInMaps => 'Open in Maps';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Awake $up · boot $boot · shocks $vib · firmware $fw';
  }

  @override
  String get statusPolling => 'Live updates unavailable, reading every 2 s';

  @override
  String get controlIdle => 'Tap a button to send a command.';

  @override
  String commandRunning(String cmd) {
    return '$cmd running…';
  }

  @override
  String get deviceBusy => 'GATE is still busy with a queued command';

  @override
  String get modemHint =>
      'Modem commands are queued and can take up to a minute.';

  @override
  String get sectionDoor => 'Door remote';

  @override
  String get sectionAlarm => 'Alarm';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Maintenance';

  @override
  String get sectionDanger => 'Danger zone';

  @override
  String get cmdGate => 'Single pulse';

  @override
  String get cmdSw2 => 'Second button';

  @override
  String get cmdGateAuto => 'Start repeating';

  @override
  String get cmdGateStop => 'Stop repeating';

  @override
  String get cmdBuzzer => 'Buzzer (2 s)';

  @override
  String get cmdGpsOn => 'GNSS on';

  @override
  String get cmdGpsOff => 'GNSS off';

  @override
  String get cmdLocate => 'Locate (up to 30 s)';

  @override
  String get cmdAlarmOn => 'Arm alarm';

  @override
  String get cmdAlarmOff => 'Disarm alarm';

  @override
  String get cmdModemOn => 'Modem on';

  @override
  String get cmdBalance => 'Prepaid credit';

  @override
  String get cmdTestSms => 'Test SMS';

  @override
  String get cmdLowBattReset => 'Reset low battery';

  @override
  String get cmdCoverageReset => 'Reset coverage';

  @override
  String get cmdBleForget => 'Forget all phones';

  @override
  String get cmdSleep => 'Deep sleep now';

  @override
  String get cmdReboot => 'Restart';

  @override
  String get cmdFactory => 'Factory reset';

  @override
  String get confirmGeneric => 'Are you sure?';

  @override
  String get confirmOk => 'Do it';

  @override
  String get confirmBleForget =>
      'All paired phones are deleted on GATE, this one too. Every phone has to pair again, and you have to remove GATE in the Bluetooth settings of this phone.';

  @override
  String get confirmSleep =>
      'GATE goes to deep sleep now (the ignition must be off). Bluetooth stays off until it wakes up.';

  @override
  String get confirmReboot => 'GATE restarts. The app reconnects afterwards.';

  @override
  String get confirmFactory =>
      'All settings are cleared and GATE restarts with the defaults, including the default Bluetooth PIN.';

  @override
  String get reload => 'Reload';

  @override
  String get save => 'Save';

  @override
  String get settingsInvalid => 'Please fix the marked fields.';

  @override
  String get settingsNoChanges => 'Nothing changed.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Could not read the settings: $error';
  }

  @override
  String get blepinNote =>
      'A new Bluetooth PIN takes effect after a restart of GATE. Then remove GATE in the Bluetooth settings of your phone and pair again.';

  @override
  String get blepinRestartNote =>
      'The new Bluetooth PIN is active after a restart.';

  @override
  String get groupPhone => 'Phone and SMS';

  @override
  String get groupAlarm => 'Alarm';

  @override
  String get groupParking => 'Parking';

  @override
  String get groupBattery => 'Battery';

  @override
  String get groupDoor => 'Door remote';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Admin phone number';

  @override
  String get setAdminHelp => 'May send SMS commands and receives all messages';

  @override
  String get setPin => 'SIM PIN';

  @override
  String get setPinHelp => '4 to 8 digits, empty without PIN';

  @override
  String get setBlepin => 'Bluetooth PIN';

  @override
  String get setBlepinHelp => 'Exactly 6 digits, active after a restart';

  @override
  String get setVibev => 'Shocks for theft';

  @override
  String get setVibevHelp => '1 to 10 shocks inside 10 s count as theft';

  @override
  String get setEntry => 'Entry delay (s)';

  @override
  String get setEntryHelp => '0 to 900 s before the alarm goes off';

  @override
  String get setArmdel => 'Arming delay (min)';

  @override
  String get setArmdelHelp =>
      '0 to 240 min without alarm after the ignition goes off';

  @override
  String get setAsms => 'Alarm report interval (min)';

  @override
  String get setAsmsHelp => '1 to 60 min while the alarm runs';

  @override
  String get setAquiet => 'Alarm clears after (min)';

  @override
  String get setAquietHelp => '1 to 240 min without motion';

  @override
  String get setCheck => 'Inbox check (min)';

  @override
  String get setCheckHelp => '15 to 720 min while parked';

  @override
  String get setCovretry => 'Retry with bad coverage (h)';

  @override
  String get setCovretryHelp => '0 to 168 h, 0 = only when the bike moves';

  @override
  String get setBattlo => 'Low battery (V)';

  @override
  String get setBattloHelp => '9 to 13 V';

  @override
  String get setBattcr => 'Critical battery (V)';

  @override
  String get setBattcrHelp => '9 to 13 V, below the low threshold';

  @override
  String get setGauto => 'Door remote with ignition';

  @override
  String get setGautoHelp =>
      'Fire the door remote automatically while the ignition is on';

  @override
  String get errRequired => 'Required';

  @override
  String get errLength => 'Wrong length';

  @override
  String get errDigits => 'Digits only';

  @override
  String get errExactDigits => 'Exactly 6 digits';

  @override
  String get errPinDigits => '4 to 8 digits or empty';

  @override
  String get errRange => 'Out of range';

  @override
  String get errNumber => 'Not a number';

  @override
  String get errCritAboveLow => 'Must be below the low battery threshold';

  @override
  String get infoTitle => 'Device information';

  @override
  String get infoSerial => 'Serial';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Build';

  @override
  String get infoHw => 'Hardware';

  @override
  String get infoCores => 'CPU cores';

  @override
  String get infoHeap => 'Free heap';

  @override
  String get infoSketch => 'Firmware size';

  @override
  String get infoFree => 'Free app space';

  @override
  String get infoWakes => 'Wake-ups timer / motion / ignition';

  @override
  String get infoNonet => 'Wake-ups without network';

  @override
  String get infoSms => 'SMS in / out';

  @override
  String get infoLastNet => 'Last network';

  @override
  String get infoLastSms => 'Last SMS';

  @override
  String get infoUptime => 'Total awake time';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days d $hours h $minutes min';
  }

  @override
  String get never => 'never';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min ago';
  }

  @override
  String get logClear => 'Clear';

  @override
  String get logEmpty => 'No log lines yet';

  @override
  String get otaTitle => 'Firmware update';

  @override
  String get otaHint =>
      'Use the plain application image GATE_vX.Y.Z.bin. The merged image for an empty board is rejected. Updates work over Bluetooth only, keep the phone close.';

  @override
  String get otaPick => 'Choose .bin';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Start update';

  @override
  String get otaAbort => 'Abort';

  @override
  String otaConfirm(String name) {
    return 'Upload $name to GATE? Keep the phone close and the ignition on until it is done.';
  }

  @override
  String get otaErrName =>
      'This looks like a merged, bootloader or partition image. Use the plain application image GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'Not an ESP32 application image (first byte is not 0xE9).';

  @override
  String get otaErrEmpty => 'The file is empty.';

  @override
  String get otaErrTooLarge => 'The file is too large for GATE.';

  @override
  String get otaStarting => 'Preparing the update…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent of $total kB · $speed kB/s · $eta left';
  }

  @override
  String get otaVerifying => 'GATE verifies the image…';

  @override
  String get otaDone => 'Update done. GATE restarts now, the app reconnects.';

  @override
  String otaFailed(String msg) {
    return 'Update failed: $msg. The old firmware keeps running.';
  }

  @override
  String get otaAborted => 'Update aborted. The old firmware keeps running.';

  @override
  String get otaRestartNote =>
      'GATE restarts after a successful update, the connection drops for a few seconds. The door remote keeps working during the update.';

  @override
  String get tabLog => 'Log';

  @override
  String get logFilterAll => 'All';

  @override
  String get logFilterErrors => 'Errors';

  @override
  String get logFilterWarnings => 'Warnings';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Motion';

  @override
  String get logPause => 'Pause auto scroll';

  @override
  String get logResume => 'Resume auto scroll';

  @override
  String logLineCount(int count) {
    return '$count lines, live';
  }

  @override
  String logPausedCount(int count) {
    return 'Paused, $count lines';
  }

  @override
  String get logCopy => 'Copy all';

  @override
  String get logCopied => 'Log copied to the clipboard';

  @override
  String get logShare => 'Share';

  @override
  String get logShareSubject => 'GATE log';

  @override
  String get logNoMatch => 'No lines for this filter';

  @override
  String get appLanguage => 'App language';

  @override
  String get languageSystem => 'System default';
}
