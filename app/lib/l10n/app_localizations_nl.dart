// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Zoek je GATE';

  @override
  String get scanHint =>
      'GATE is alleen bereikbaar als hij wakker is: contact aan, alarm actief of kort ontwaakt. In diepe slaap staat de radio uit, zet dus eerst het contact aan.';

  @override
  String get scanStart => 'Zoeken';

  @override
  String get scanStop => 'Zoeken stoppen';

  @override
  String get scanning => 'Zoeken…';

  @override
  String get scanEmpty =>
      'Geen GATE gevonden. Zet het contact aan, blijf in de buurt en zoek opnieuw.';

  @override
  String scanFilterNote(String prefix) {
    return 'Alleen apparaten met de naam $prefix… en de GATE-service worden getoond.';
  }

  @override
  String get nearby => 'In de buurt';

  @override
  String get lastDevice => 'Laatste apparaat';

  @override
  String get connect => 'Verbinden';

  @override
  String get forgetDevice => 'Apparaat vergeten';

  @override
  String serialLabel(String serial) {
    return 'Serienummer $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Verbinden met $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Koppelen met $name…';
  }

  @override
  String get pairingTitle => 'Koppelen';

  @override
  String pairingHint(String pin) {
    return 'Voer de 6-cijferige PIN van je GATE in (standaard $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android toont nu het koppelvenster. Zie je het niet, kijk dan bij de meldingen. Je koppelt maar één keer, de koppeling blijft bewaard na herstarts en diepe slaap.';

  @override
  String get cancel => 'Annuleren';

  @override
  String get errBluetoothOff =>
      'Bluetooth staat uit. Zet het aan en probeer het opnieuw.';

  @override
  String get errUnsupported => 'Deze telefoon ondersteunt geen Bluetooth LE.';

  @override
  String get errPermission =>
      'Bluetooth-toestemming ontbreekt. Sta \"Apparaten in de buurt\" (Android 11 en ouder: locatie) toe voor GATE in de Android-instellingen.';

  @override
  String get errTimeout =>
      'GATE antwoordt niet. Staat het contact aan en is de telefoon dichtbij genoeg?';

  @override
  String get errAuth =>
      'Koppelen mislukt. Controleer de PIN en probeer het opnieuw. Zijn de telefoons op GATE gewist (BLE FORGET) of is de PIN gewijzigd, verwijder GATE dan eerst in de Bluetooth-instellingen van je telefoon.';

  @override
  String get errNotGate =>
      'Dit apparaat biedt de GATE-service niet aan (firmware 3 of nieuwer nodig).';

  @override
  String get errFailed => 'Verbinding mislukt.';

  @override
  String errNoAnswer(String cmd) {
    return 'Geen antwoord van GATE op $cmd.';
  }

  @override
  String get connectionLost => 'Verbinding verbroken, opnieuw verbinden…';

  @override
  String get disconnect => 'Verbreken';

  @override
  String get keepScreenOn => 'Scherm aan laten';

  @override
  String get screenStaysOn => 'Het scherm blijft aan zolang GATE verbonden is';

  @override
  String get screenNormal => 'Het scherm gaat zoals gewoonlijk uit';

  @override
  String get tabHome => 'Status';

  @override
  String get tabControl => 'Bediening';

  @override
  String get tabSettings => 'Instellingen';

  @override
  String get tabDevice => 'Apparaat';

  @override
  String get waitingForData => 'Wachten op gegevens…';

  @override
  String get on => 'AAN';

  @override
  String get off => 'uit';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'zoeken';

  @override
  String get pillDoorAuto => 'POORT herhaalt';

  @override
  String get pillCoverageBad => 'Slecht bereik';

  @override
  String get pillLowBatt => 'Accu bijna leeg';

  @override
  String pillOutbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SMS\'en wachten',
      one: '$count SMS wacht',
    );
    return '$_temp0';
  }

  @override
  String get pillBusy => 'bezig';

  @override
  String get cardSats => 'Satellieten';

  @override
  String get cardBatt => 'Accu';

  @override
  String get gpsSearching => 'Satellieten zoeken';

  @override
  String get gnssOff => 'GNSS staat uit';

  @override
  String get openInMaps => 'Openen in Maps';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Wakker $up · starts $boot · schokken $vib · firmware $fw';
  }

  @override
  String get statusPolling => 'Live-updates niet beschikbaar, lezen elke 2 s';

  @override
  String get controlIdle => 'Tik op een knop om een opdracht te sturen.';

  @override
  String commandRunning(String cmd) {
    return '$cmd bezig…';
  }

  @override
  String get deviceBusy => 'GATE is nog bezig met een opdracht in de wachtrij';

  @override
  String get modemHint =>
      'Modemopdrachten komen in een wachtrij en kunnen tot een minuut duren.';

  @override
  String get sectionDoor => 'Poortafstandsbediening';

  @override
  String get sectionAlarm => 'Alarm';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Onderhoud';

  @override
  String get sectionDanger => 'Gevarenzone';

  @override
  String get cmdGate => 'Enkele puls';

  @override
  String get cmdSw2 => 'Tweede knop';

  @override
  String get cmdGateAuto => 'Herhalen starten';

  @override
  String get cmdGateStop => 'Herhalen stoppen';

  @override
  String get cmdBuzzer => 'Zoemer (2 s)';

  @override
  String get cmdGpsOn => 'GNSS aan';

  @override
  String get cmdGpsOff => 'GNSS uit';

  @override
  String get cmdLocate => 'Lokaliseren (tot 30 s)';

  @override
  String get cmdAlarmOn => 'Alarm inschakelen';

  @override
  String get cmdAlarmOff => 'Alarm uitschakelen';

  @override
  String get cmdModemOn => 'Modem aan';

  @override
  String get cmdBalance => 'Prepaidtegoed';

  @override
  String get cmdTestSms => 'Test-SMS';

  @override
  String get cmdLowBattReset => 'Lege accu resetten';

  @override
  String get cmdCoverageReset => 'Bereik resetten';

  @override
  String get cmdBleForget => 'Alle telefoons vergeten';

  @override
  String get cmdSleep => 'Nu diepe slaap';

  @override
  String get cmdReboot => 'Herstarten';

  @override
  String get cmdFactory => 'Fabrieksinstellingen';

  @override
  String get confirmGeneric => 'Weet je het zeker?';

  @override
  String get confirmOk => 'Uitvoeren';

  @override
  String get confirmBleForget =>
      'Alle gekoppelde telefoons worden op GATE gewist, ook deze. Elke telefoon moet opnieuw koppelen, en je moet GATE verwijderen in de Bluetooth-instellingen van deze telefoon.';

  @override
  String get confirmSleep =>
      'GATE gaat nu in diepe slaap (het contact moet uit zijn). Bluetooth blijft uit tot hij weer ontwaakt.';

  @override
  String get confirmReboot =>
      'GATE herstart. De app maakt daarna opnieuw verbinding.';

  @override
  String get confirmFactory =>
      'Alle instellingen worden gewist en GATE herstart met de standaardwaarden, ook met de standaard-PIN voor Bluetooth.';

  @override
  String get reload => 'Opnieuw laden';

  @override
  String get save => 'Opslaan';

  @override
  String get settingsInvalid => 'Corrigeer de gemarkeerde velden.';

  @override
  String get settingsNoChanges => 'Niets gewijzigd.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Kon de instellingen niet lezen: $error';
  }

  @override
  String get blepinNote =>
      'Een nieuwe Bluetooth-PIN geldt na een herstart van GATE. Verwijder GATE daarna in de Bluetooth-instellingen van je telefoon en koppel opnieuw.';

  @override
  String get blepinRestartNote =>
      'De nieuwe Bluetooth-PIN is actief na een herstart.';

  @override
  String get groupPhone => 'Telefoon en SMS';

  @override
  String get groupAlarm => 'Alarm';

  @override
  String get groupParking => 'Parkeren';

  @override
  String get groupBattery => 'Accu';

  @override
  String get groupDoor => 'Poortafstandsbediening';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Telefoonnummer beheerder';

  @override
  String get setAdminHelp =>
      'Mag SMS-opdrachten sturen en ontvangt alle berichten';

  @override
  String get setPin => 'SIM-PIN';

  @override
  String get setPinHelp => '4 tot 8 cijfers, leeg zonder PIN';

  @override
  String get setBlepin => 'Bluetooth-PIN';

  @override
  String get setBlepinHelp => 'Precies 6 cijfers, actief na een herstart';

  @override
  String get setVibev => 'Schokken voor diefstal';

  @override
  String get setVibevHelp =>
      '1 tot 10 schokken binnen 10 s gelden als diefstal';

  @override
  String get setEntry => 'Ingangsvertraging (s)';

  @override
  String get setEntryHelp => '0 tot 900 s voordat het alarm afgaat';

  @override
  String get setArmdel => 'Inschakelvertraging (min)';

  @override
  String get setArmdelHelp =>
      '0 tot 240 min zonder alarm nadat het contact uit gaat';

  @override
  String get setAsms => 'Meldinterval tijdens alarm (min)';

  @override
  String get setAsmsHelp => '1 tot 60 min zolang het alarm loopt';

  @override
  String get setAquiet => 'Alarm stopt na (min)';

  @override
  String get setAquietHelp => '1 tot 240 min zonder beweging';

  @override
  String get setCheck => 'SMS-controle (min)';

  @override
  String get setCheckHelp => '15 tot 720 min tijdens het parkeren';

  @override
  String get setCovretry => 'Nieuwe poging zonder bereik (h)';

  @override
  String get setCovretryHelp => '0 tot 168 h, 0 = alleen als de motor beweegt';

  @override
  String get setBattlo => 'Accu bijna leeg (V)';

  @override
  String get setBattloHelp => '9 tot 13 V';

  @override
  String get setBattcr => 'Accu kritiek (V)';

  @override
  String get setBattcrHelp => '9 tot 13 V, onder de drempel voor bijna leeg';

  @override
  String get setGauto => 'Poortafstandsbediening met contact';

  @override
  String get setGautoHelp =>
      'Activeert de poortafstandsbediening automatisch zolang het contact aan staat';

  @override
  String get errRequired => 'Verplicht';

  @override
  String get errLength => 'Verkeerde lengte';

  @override
  String get errDigits => 'Alleen cijfers';

  @override
  String get errExactDigits => 'Precies 6 cijfers';

  @override
  String get errPinDigits => '4 tot 8 cijfers of leeg';

  @override
  String get errRange => 'Buiten bereik';

  @override
  String get errNumber => 'Geen getal';

  @override
  String get errCritAboveLow => 'Moet onder de drempel voor bijna leeg liggen';

  @override
  String get infoTitle => 'Apparaatinformatie';

  @override
  String get infoSerial => 'Serienummer';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Build';

  @override
  String get infoHw => 'Hardware';

  @override
  String get infoCores => 'CPU-kernen';

  @override
  String get infoHeap => 'Vrije heap';

  @override
  String get infoSketch => 'Firmwaregrootte';

  @override
  String get infoFree => 'Vrije app-ruimte';

  @override
  String get infoWakes => 'Ontwaken timer / beweging / contact';

  @override
  String get infoNonet => 'Ontwaken zonder netwerk';

  @override
  String get infoSms => 'SMS in / uit';

  @override
  String get infoLastNet => 'Laatste netwerk';

  @override
  String get infoLastSms => 'Laatste SMS';

  @override
  String get infoUptime => 'Totale wektijd';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days d $hours u $minutes min';
  }

  @override
  String get never => 'nooit';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min geleden';
  }

  @override
  String get logClear => 'Wissen';

  @override
  String get logEmpty => 'Nog geen logregels';

  @override
  String get otaTitle => 'Firmware-update';

  @override
  String get otaHint =>
      'Gebruik de gewone applicatie-image GATE_vX.Y.Z.bin. De samengevoegde image voor een lege printplaat wordt geweigerd. Updates werken alleen via Bluetooth, houd de telefoon in de buurt.';

  @override
  String get otaPick => '.bin kiezen';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Update starten';

  @override
  String get otaAbort => 'Afbreken';

  @override
  String otaConfirm(String name) {
    return '$name naar GATE uploaden? Houd de telefoon in de buurt en het contact aan tot het klaar is.';
  }

  @override
  String get otaErrName =>
      'Dit lijkt een samengevoegde, bootloader- of partitie-image. Gebruik de gewone applicatie-image GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'Geen ESP32-applicatie-image (eerste byte is niet 0xE9).';

  @override
  String get otaErrEmpty => 'Het bestand is leeg.';

  @override
  String get otaErrTooLarge => 'Het bestand is te groot voor GATE.';

  @override
  String get otaStarting => 'Update voorbereiden…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent van $total kB · $speed kB/s · nog $eta';
  }

  @override
  String get otaVerifying => 'GATE controleert de image…';

  @override
  String get otaDone =>
      'Update klaar. GATE herstart nu, de app maakt opnieuw verbinding.';

  @override
  String otaFailed(String msg) {
    return 'Update mislukt: $msg. De oude firmware blijft werken.';
  }

  @override
  String get otaAborted => 'Update afgebroken. De oude firmware blijft werken.';

  @override
  String get otaRestartNote =>
      'GATE herstart na een geslaagde update, de verbinding valt een paar seconden weg. De poortafstandsbediening blijft tijdens de update werken.';

  @override
  String get tabLog => 'Log';

  @override
  String get logFilterAll => 'Alles';

  @override
  String get logFilterErrors => 'Fouten';

  @override
  String get logFilterWarnings => 'Waarschuwingen';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Beweging';

  @override
  String get logPause => 'Automatisch scrollen pauzeren';

  @override
  String get logResume => 'Automatisch scrollen hervatten';

  @override
  String logLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regels, live',
      one: '$count regel, live',
    );
    return '$_temp0';
  }

  @override
  String logPausedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Gepauzeerd, $count regels',
      one: 'Gepauzeerd, $count regel',
    );
    return '$_temp0';
  }

  @override
  String get logCopy => 'Alles kopiëren';

  @override
  String get logCopied => 'Log naar het klembord gekopieerd';

  @override
  String get logShare => 'Delen';

  @override
  String get logShareSubject => 'GATE-log';

  @override
  String get logNoMatch => 'Geen regels voor dit filter';

  @override
  String get appLanguage => 'App-taal';

  @override
  String get languageSystem => 'Systeemtaal';
}
