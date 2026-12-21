// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'GATE suchen';

  @override
  String get scanHint =>
      'GATE ist nur erreichbar, solange es wach ist: Zündung an, laufender Alarm oder ein kurzes Aufwachen. Im Tiefschlaf ist der Funk aus, schalte also zuerst die Zündung ein.';

  @override
  String get scanStart => 'Suchen';

  @override
  String get scanStop => 'Suche stoppen';

  @override
  String get scanning => 'Suche läuft…';

  @override
  String get scanEmpty =>
      'Kein GATE gefunden. Schalte die Zündung ein, bleib in der Nähe und suche erneut.';

  @override
  String scanFilterNote(String prefix) {
    return 'Nur Geräte mit dem Namen $prefix… und dem GATE Dienst werden angezeigt.';
  }

  @override
  String get nearby => 'In der Nähe';

  @override
  String get lastDevice => 'Zuletzt verbunden';

  @override
  String get connect => 'Verbinden';

  @override
  String get forgetDevice => 'Gerät vergessen';

  @override
  String serialLabel(String serial) {
    return 'Seriennummer $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Verbinde mit $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Kopple mit $name…';
  }

  @override
  String get pairingTitle => 'Kopplung';

  @override
  String pairingHint(String pin) {
    return 'Gib die 6 stellige PIN deines GATE ein (Standard $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android zeigt jetzt den Kopplungsdialog. Falls er nicht erscheint, sieh in den Benachrichtigungen nach. Die Kopplung ist nur einmal nötig und übersteht Neustarts und Tiefschlaf.';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get errBluetoothOff =>
      'Bluetooth ist aus. Schalte es ein und versuche es erneut.';

  @override
  String get errUnsupported => 'Dieses Handy unterstützt kein Bluetooth LE.';

  @override
  String get errPermission =>
      'Bluetooth Berechtigung fehlt. Erlaube \"Geräte in der Nähe\" (Android 11 und älter: Standort) für GATE in den Android Einstellungen.';

  @override
  String get errTimeout =>
      'GATE antwortet nicht. Ist die Zündung an und das Handy nah genug?';

  @override
  String get errAuth =>
      'Kopplung fehlgeschlagen. Prüfe die PIN und versuche es erneut. Wurden die Handys auf GATE gelöscht (BLE FORGET) oder die PIN geändert, entferne GATE zuerst in den Bluetooth Einstellungen deines Handys.';

  @override
  String get errNotGate =>
      'Dieses Gerät bietet den GATE Dienst nicht an (Firmware 3 oder neuer nötig).';

  @override
  String get errFailed => 'Verbindung fehlgeschlagen.';

  @override
  String errNoAnswer(String cmd) {
    return 'Keine Antwort von GATE auf $cmd.';
  }

  @override
  String get connectionLost => 'Verbindung verloren, verbinde neu…';

  @override
  String get disconnect => 'Trennen';

  @override
  String get keepScreenOn => 'Bildschirm anlassen';

  @override
  String get screenStaysOn =>
      'Bildschirm bleibt an, solange GATE verbunden ist';

  @override
  String get screenNormal => 'Bildschirm schaltet wie gewohnt ab';

  @override
  String get tabHome => 'Status';

  @override
  String get tabControl => 'Steuerung';

  @override
  String get tabSettings => 'Einstellungen';

  @override
  String get tabDevice => 'Gerät';

  @override
  String get waitingForData => 'Warte auf Daten…';

  @override
  String get on => 'AN';

  @override
  String get off => 'aus';

  @override
  String get gpsFix => 'Fix';

  @override
  String get gpsSearch => 'Suche';

  @override
  String get pillDoorAuto => 'TOR wiederholt';

  @override
  String get pillCoverageBad => 'Kein Netz am Stellplatz';

  @override
  String get pillLowBatt => 'Batterie schwach';

  @override
  String pillOutbox(int count) {
    return '$count SMS wartend';
  }

  @override
  String get pillBusy => 'beschäftigt';

  @override
  String get cardSats => 'Satelliten';

  @override
  String get cardBatt => 'Batterie';

  @override
  String get gpsSearching => 'Suche Satelliten';

  @override
  String get gnssOff => 'GNSS ist aus';

  @override
  String get openInMaps => 'In Karten öffnen';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Wach $up · Start $boot · Stöße $vib · Firmware $fw';
  }

  @override
  String get statusPolling => 'Liveupdates nicht verfügbar, lese alle 2 s';

  @override
  String get controlIdle => 'Tippe auf eine Taste, um einen Befehl zu senden.';

  @override
  String commandRunning(String cmd) {
    return '$cmd läuft…';
  }

  @override
  String get deviceBusy => 'GATE arbeitet noch an einem Befehl';

  @override
  String get modemHint =>
      'Modembefehle werden eingereiht und können bis zu einer Minute dauern.';

  @override
  String get sectionDoor => 'Torfernbedienung';

  @override
  String get sectionAlarm => 'Alarm';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Wartung';

  @override
  String get sectionDanger => 'Gefahrenbereich';

  @override
  String get cmdGate => 'Einzelner Impuls';

  @override
  String get cmdSw2 => 'Zweite Taste';

  @override
  String get cmdGateAuto => 'Wiederholung starten';

  @override
  String get cmdGateStop => 'Wiederholung stoppen';

  @override
  String get cmdBuzzer => 'Summer (2 s)';

  @override
  String get cmdGpsOn => 'GNSS an';

  @override
  String get cmdGpsOff => 'GNSS aus';

  @override
  String get cmdLocate => 'Orten (bis 30 s)';

  @override
  String get cmdAlarmOn => 'Alarm scharf';

  @override
  String get cmdAlarmOff => 'Alarm aus';

  @override
  String get cmdModemOn => 'Modem an';

  @override
  String get cmdBalance => 'Guthaben';

  @override
  String get cmdTestSms => 'Testnachricht';

  @override
  String get cmdLowBattReset => 'Batteriewarnung zurücksetzen';

  @override
  String get cmdCoverageReset => 'Netzabdeckung zurücksetzen';

  @override
  String get cmdBleForget => 'Alle Handys vergessen';

  @override
  String get cmdSleep => 'Jetzt schlafen';

  @override
  String get cmdReboot => 'Neustart';

  @override
  String get cmdFactory => 'Werkseinstellungen';

  @override
  String get confirmGeneric => 'Bist du sicher?';

  @override
  String get confirmOk => 'Ausführen';

  @override
  String get confirmBleForget =>
      'Alle gekoppelten Handys werden auf GATE gelöscht, auch dieses. Jedes Handy muss neu koppeln, und du musst GATE in den Bluetooth Einstellungen dieses Handys entfernen.';

  @override
  String get confirmSleep =>
      'GATE geht jetzt in den Tiefschlaf (die Zündung muss aus sein). Bluetooth bleibt aus, bis es wieder aufwacht.';

  @override
  String get confirmReboot =>
      'GATE startet neu. Die App verbindet sich danach wieder.';

  @override
  String get confirmFactory =>
      'Alle Einstellungen werden gelöscht und GATE startet mit den Standardwerten neu, auch mit der Standard PIN für Bluetooth.';

  @override
  String get reload => 'Neu laden';

  @override
  String get save => 'Speichern';

  @override
  String get settingsInvalid => 'Bitte korrigiere die markierten Felder.';

  @override
  String get settingsNoChanges => 'Nichts geändert.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Einstellungen konnten nicht gelesen werden: $error';
  }

  @override
  String get blepinNote =>
      'Eine neue Bluetooth PIN gilt nach einem Neustart von GATE. Entferne GATE dann in den Bluetooth Einstellungen deines Handys und kopple neu.';

  @override
  String get blepinRestartNote =>
      'Die neue Bluetooth PIN gilt nach einem Neustart.';

  @override
  String get groupPhone => 'Telefon und SMS';

  @override
  String get groupAlarm => 'Alarm';

  @override
  String get groupParking => 'Parken';

  @override
  String get groupBattery => 'Batterie';

  @override
  String get groupDoor => 'Torfernbedienung';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Admin Telefonnummer';

  @override
  String get setAdminHelp =>
      'Darf SMS Befehle senden und bekommt alle Nachrichten';

  @override
  String get setPin => 'SIM PIN';

  @override
  String get setPinHelp => '4 bis 8 Ziffern, leer ohne PIN';

  @override
  String get setBlepin => 'Bluetooth PIN';

  @override
  String get setBlepinHelp => 'Genau 6 Ziffern, gilt nach einem Neustart';

  @override
  String get setVibev => 'Stöße für Diebstahl';

  @override
  String get setVibevHelp =>
      '1 bis 10 Stöße innerhalb von 10 s gelten als Diebstahl';

  @override
  String get setEntry => 'Eingangsverzögerung (s)';

  @override
  String get setEntryHelp => '0 bis 900 s, bevor der Alarm losgeht';

  @override
  String get setArmdel => 'Schärfverzögerung (min)';

  @override
  String get setArmdelHelp =>
      '0 bis 240 min ohne Alarm nach dem Ausschalten der Zündung';

  @override
  String get setAsms => 'Meldeintervall im Alarm (min)';

  @override
  String get setAsmsHelp => '1 bis 60 min, solange der Alarm läuft';

  @override
  String get setAquiet => 'Alarm endet nach (min)';

  @override
  String get setAquietHelp => '1 bis 240 min ohne Bewegung';

  @override
  String get setCheck => 'SMS Abruf (min)';

  @override
  String get setCheckHelp => '15 bis 720 min im geparkten Zustand';

  @override
  String get setCovretry => 'Neuer Versuch ohne Netz (h)';

  @override
  String get setCovretryHelp =>
      '0 bis 168 h, 0 = erst wenn das Motorrad bewegt wird';

  @override
  String get setBattlo => 'Batterie schwach (V)';

  @override
  String get setBattloHelp => '9 bis 13 V';

  @override
  String get setBattcr => 'Batterie kritisch (V)';

  @override
  String get setBattcrHelp => '9 bis 13 V, unter der Schwelle für schwach';

  @override
  String get setGauto => 'Torfernbedienung mit Zündung';

  @override
  String get setGautoHelp =>
      'Löst die Torfernbedienung bei eingeschalteter Zündung automatisch aus';

  @override
  String get errRequired => 'Pflichtfeld';

  @override
  String get errLength => 'Falsche Länge';

  @override
  String get errDigits => 'Nur Ziffern';

  @override
  String get errExactDigits => 'Genau 6 Ziffern';

  @override
  String get errPinDigits => '4 bis 8 Ziffern oder leer';

  @override
  String get errRange => 'Außerhalb des Bereichs';

  @override
  String get errNumber => 'Keine Zahl';

  @override
  String get errCritAboveLow => 'Muss unter der Schwelle für schwach liegen';

  @override
  String get infoTitle => 'Geräteinformationen';

  @override
  String get infoSerial => 'Seriennummer';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Erstellt';

  @override
  String get infoHw => 'Hardware';

  @override
  String get infoCores => 'CPU Kerne';

  @override
  String get infoHeap => 'Freier Heap';

  @override
  String get infoSketch => 'Firmwaregröße';

  @override
  String get infoFree => 'Freier App Speicher';

  @override
  String get infoWakes => 'Aufwachen Timer / Bewegung / Zündung';

  @override
  String get infoNonet => 'Aufwachen ohne Netz';

  @override
  String get infoSms => 'SMS ein / aus';

  @override
  String get infoLastNet => 'Letztes Netz';

  @override
  String get infoLastSms => 'Letzte SMS';

  @override
  String get infoUptime => 'Gesamte Wachzeit';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days T $hours h $minutes min';
  }

  @override
  String get never => 'nie';

  @override
  String minutesAgo(int minutes) {
    return 'vor $minutes min';
  }

  @override
  String get logClear => 'Leeren';

  @override
  String get logEmpty => 'Noch keine Protokollzeilen';

  @override
  String get otaTitle => 'Firmwareupdate';

  @override
  String get otaHint =>
      'Nimm das reine Anwendungsimage GATE_vX.Y.Z.bin. Das zusammengeführte Image für eine leere Platine wird abgelehnt. Updates gehen nur über Bluetooth, halte das Handy in der Nähe.';

  @override
  String get otaPick => '.bin wählen';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Update starten';

  @override
  String get otaAbort => 'Abbrechen';

  @override
  String otaConfirm(String name) {
    return '$name auf GATE laden? Halte das Handy in der Nähe und die Zündung an, bis es fertig ist.';
  }

  @override
  String get otaErrName =>
      'Das sieht nach einem zusammengeführten, Bootloader oder Partitions Image aus. Nimm das reine Anwendungsimage GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'Kein ESP32 Anwendungsimage (erstes Byte ist nicht 0xE9).';

  @override
  String get otaErrEmpty => 'Die Datei ist leer.';

  @override
  String get otaErrTooLarge => 'Die Datei ist zu groß für GATE.';

  @override
  String get otaStarting => 'Bereite das Update vor…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent von $total kB · $speed kB/s · noch $eta';
  }

  @override
  String get otaVerifying => 'GATE prüft das Image…';

  @override
  String get otaDone =>
      'Update fertig. GATE startet jetzt neu, die App verbindet sich wieder.';

  @override
  String otaFailed(String msg) {
    return 'Update fehlgeschlagen: $msg. Die alte Firmware läuft weiter.';
  }

  @override
  String get otaAborted =>
      'Update abgebrochen. Die alte Firmware läuft weiter.';

  @override
  String get otaRestartNote =>
      'GATE startet nach einem erfolgreichen Update neu, die Verbindung bricht kurz ab. Die Torfernbedienung funktioniert während des Updates weiter.';

  @override
  String get tabLog => 'Log';

  @override
  String get logFilterAll => 'Alle';

  @override
  String get logFilterErrors => 'Fehler';

  @override
  String get logFilterWarnings => 'Warnungen';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Bewegung';

  @override
  String get logPause => 'Mitlaufen anhalten';

  @override
  String get logResume => 'Mitlaufen fortsetzen';

  @override
  String logLineCount(int count) {
    return '$count Zeilen, live';
  }

  @override
  String logPausedCount(int count) {
    return 'Angehalten, $count Zeilen';
  }

  @override
  String get logCopy => 'Alles kopieren';

  @override
  String get logCopied => 'Protokoll in die Zwischenablage kopiert';

  @override
  String get logShare => 'Teilen';

  @override
  String get logShareSubject => 'GATE Protokoll';

  @override
  String get logNoMatch => 'Keine Zeilen für diesen Filter';

  @override
  String get appLanguage => 'App Sprache';

  @override
  String get languageSystem => 'Systemsprache';
}
