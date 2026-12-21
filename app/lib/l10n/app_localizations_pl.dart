// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Polish (`pl`).
class AppLocalizationsPl extends AppLocalizations {
  AppLocalizationsPl([String locale = 'pl']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Znajdź swój GATE';

  @override
  String get scanHint =>
      'GATE jest osiągalny tylko wtedy, gdy nie śpi: zapłon włączony, trwa alarm lub krótkie wybudzenie. W głębokim uśpieniu radio jest wyłączone, więc najpierw włącz zapłon.';

  @override
  String get scanStart => 'Szukaj';

  @override
  String get scanStop => 'Zatrzymaj wyszukiwanie';

  @override
  String get scanning => 'Wyszukiwanie…';

  @override
  String get scanEmpty =>
      'Nie znaleziono GATE. Włącz zapłon, zostań w pobliżu i wyszukaj ponownie.';

  @override
  String scanFilterNote(String prefix) {
    return 'Wyświetlane są tylko urządzenia o nazwie $prefix… z usługą GATE.';
  }

  @override
  String get nearby => 'W pobliżu';

  @override
  String get lastDevice => 'Ostatnie urządzenie';

  @override
  String get connect => 'Połącz';

  @override
  String get forgetDevice => 'Zapomnij urządzenie';

  @override
  String serialLabel(String serial) {
    return 'Nr seryjny $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Łączenie z $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Parowanie z $name…';
  }

  @override
  String get pairingTitle => 'Parowanie';

  @override
  String pairingHint(String pin) {
    return 'Wpisz 6-cyfrowy PIN swojego GATE (domyślnie $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android wyświetla teraz okno parowania. Jeśli go nie widzisz, sprawdź powiadomienia. Parowanie wykonuje się tylko raz, przetrwa ponowne uruchomienia i głębokie uśpienie.';

  @override
  String get cancel => 'Anuluj';

  @override
  String get errBluetoothOff =>
      'Bluetooth jest wyłączony. Włącz go i spróbuj ponownie.';

  @override
  String get errUnsupported => 'Ten telefon nie obsługuje Bluetooth LE.';

  @override
  String get errPermission =>
      'Brak uprawnienia Bluetooth. Zezwól aplikacji GATE na „Urządzenia w pobliżu” (Android 11 i starsze: lokalizacja) w ustawieniach Androida.';

  @override
  String get errTimeout =>
      'GATE nie odpowiada. Czy zapłon jest włączony, a telefon wystarczająco blisko?';

  @override
  String get errAuth =>
      'Parowanie nie powiodło się. Sprawdź PIN i spróbuj ponownie. Jeśli telefony zostały usunięte w GATE (BLE FORGET) lub PIN się zmienił, najpierw usuń GATE w ustawieniach Bluetooth telefonu.';

  @override
  String get errNotGate =>
      'To urządzenie nie oferuje usługi GATE (wymagany firmware 3 lub nowszy).';

  @override
  String get errFailed => 'Połączenie nie powiodło się.';

  @override
  String errNoAnswer(String cmd) {
    return 'Brak odpowiedzi GATE na $cmd.';
  }

  @override
  String get connectionLost => 'Utracono połączenie, ponowne łączenie…';

  @override
  String get disconnect => 'Rozłącz';

  @override
  String get keepScreenOn => 'Nie wygaszaj ekranu';

  @override
  String get screenStaysOn =>
      'Ekran pozostaje włączony, dopóki GATE jest połączony';

  @override
  String get screenNormal => 'Ekran wygasza się jak zwykle';

  @override
  String get tabHome => 'Stan';

  @override
  String get tabControl => 'Sterowanie';

  @override
  String get tabSettings => 'Ustawienia';

  @override
  String get tabDevice => 'Urządzenie';

  @override
  String get waitingForData => 'Oczekiwanie na dane…';

  @override
  String get on => 'WŁ';

  @override
  String get off => 'wył';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'szukanie';

  @override
  String get pillDoorAuto => 'BRAMA powtarza';

  @override
  String get pillCoverageBad => 'Słaby zasięg';

  @override
  String get pillLowBatt => 'Niski stan akumulatora';

  @override
  String pillOutbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SMS czeka',
      many: '$count SMS czeka',
      few: '$count SMS czekają',
      one: '$count SMS czeka',
    );
    return '$_temp0';
  }

  @override
  String get pillBusy => 'zajęty';

  @override
  String get cardSats => 'Satelity';

  @override
  String get cardBatt => 'Akumulator';

  @override
  String get gpsSearching => 'Szukanie satelitów';

  @override
  String get gnssOff => 'GNSS jest wyłączony';

  @override
  String get openInMaps => 'Otwórz w Mapach';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Aktywny $up · rozruchy $boot · wstrząsy $vib · firmware $fw';
  }

  @override
  String get statusPolling => 'Aktualizacje na żywo niedostępne, odczyt co 2 s';

  @override
  String get controlIdle => 'Dotknij przycisku, aby wysłać polecenie.';

  @override
  String commandRunning(String cmd) {
    return '$cmd w toku…';
  }

  @override
  String get deviceBusy => 'GATE wciąż wykonuje polecenie z kolejki';

  @override
  String get modemHint =>
      'Polecenia modemu trafiają do kolejki i mogą trwać do minuty.';

  @override
  String get sectionDoor => 'Pilot bramy';

  @override
  String get sectionAlarm => 'Alarm';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Konserwacja';

  @override
  String get sectionDanger => 'Strefa zagrożenia';

  @override
  String get cmdGate => 'Pojedynczy impuls';

  @override
  String get cmdSw2 => 'Drugi przycisk';

  @override
  String get cmdGateAuto => 'Rozpocznij powtarzanie';

  @override
  String get cmdGateStop => 'Zatrzymaj powtarzanie';

  @override
  String get cmdBuzzer => 'Brzęczyk (2 s)';

  @override
  String get cmdGpsOn => 'GNSS wł.';

  @override
  String get cmdGpsOff => 'GNSS wył.';

  @override
  String get cmdLocate => 'Zlokalizuj (do 30 s)';

  @override
  String get cmdAlarmOn => 'Uzbrój alarm';

  @override
  String get cmdAlarmOff => 'Rozbrój alarm';

  @override
  String get cmdModemOn => 'Modem wł.';

  @override
  String get cmdBalance => 'Stan konta prepaid';

  @override
  String get cmdTestSms => 'Testowy SMS';

  @override
  String get cmdLowBattReset => 'Resetuj niski stan akumulatora';

  @override
  String get cmdCoverageReset => 'Resetuj zasięg';

  @override
  String get cmdBleForget => 'Zapomnij wszystkie telefony';

  @override
  String get cmdSleep => 'Głębokie uśpienie teraz';

  @override
  String get cmdReboot => 'Uruchom ponownie';

  @override
  String get cmdFactory => 'Przywróć ustawienia fabryczne';

  @override
  String get confirmGeneric => 'Czy na pewno?';

  @override
  String get confirmOk => 'Wykonaj';

  @override
  String get confirmBleForget =>
      'Wszystkie sparowane telefony zostaną usunięte w GATE, także ten. Każdy telefon musi sparować się ponownie, a w ustawieniach Bluetooth tego telefonu musisz usunąć GATE.';

  @override
  String get confirmSleep =>
      'GATE przechodzi teraz w głębokie uśpienie (zapłon musi być wyłączony). Bluetooth pozostaje wyłączony do czasu wybudzenia.';

  @override
  String get confirmReboot =>
      'GATE uruchomi się ponownie. Aplikacja połączy się potem ponownie.';

  @override
  String get confirmFactory =>
      'Wszystkie ustawienia zostaną usunięte, a GATE uruchomi się ponownie z wartościami domyślnymi, w tym z domyślnym PIN-em Bluetooth.';

  @override
  String get reload => 'Odśwież';

  @override
  String get save => 'Zapisz';

  @override
  String get settingsInvalid => 'Popraw zaznaczone pola.';

  @override
  String get settingsNoChanges => 'Brak zmian.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Nie udało się odczytać ustawień: $error';
  }

  @override
  String get blepinNote =>
      'Nowy PIN Bluetooth zacznie obowiązywać po ponownym uruchomieniu GATE. Następnie usuń GATE w ustawieniach Bluetooth telefonu i sparuj go ponownie.';

  @override
  String get blepinRestartNote =>
      'Nowy PIN Bluetooth będzie aktywny po ponownym uruchomieniu.';

  @override
  String get groupPhone => 'Telefon i SMS';

  @override
  String get groupAlarm => 'Alarm';

  @override
  String get groupParking => 'Parkowanie';

  @override
  String get groupBattery => 'Akumulator';

  @override
  String get groupDoor => 'Pilot bramy';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Numer telefonu administratora';

  @override
  String get setAdminHelp =>
      'Może wysyłać polecenia SMS i otrzymuje wszystkie wiadomości';

  @override
  String get setPin => 'PIN karty SIM';

  @override
  String get setPinHelp => 'Od 4 do 8 cyfr, puste bez PIN-u';

  @override
  String get setBlepin => 'PIN Bluetooth';

  @override
  String get setBlepinHelp =>
      'Dokładnie 6 cyfr, aktywny po ponownym uruchomieniu';

  @override
  String get setVibev => 'Wstrząsy oznaczające kradzież';

  @override
  String get setVibevHelp =>
      'Od 1 do 10 wstrząsów w ciągu 10 s oznacza kradzież';

  @override
  String get setEntry => 'Opóźnienie wejściowe (s)';

  @override
  String get setEntryHelp => 'Od 0 do 900 s przed włączeniem alarmu';

  @override
  String get setArmdel => 'Opóźnienie uzbrojenia (min)';

  @override
  String get setArmdelHelp =>
      'Od 0 do 240 min bez alarmu po wyłączeniu zapłonu';

  @override
  String get setAsms => 'Interwał raportów alarmu (min)';

  @override
  String get setAsmsHelp => 'Od 1 do 60 min podczas alarmu';

  @override
  String get setAquiet => 'Alarm kończy się po (min)';

  @override
  String get setAquietHelp => 'Od 1 do 240 min bez ruchu';

  @override
  String get setCheck => 'Sprawdzanie SMS (min)';

  @override
  String get setCheckHelp => 'Od 15 do 720 min podczas postoju';

  @override
  String get setCovretry => 'Ponowna próba bez zasięgu (h)';

  @override
  String get setCovretryHelp =>
      'Od 0 do 168 h, 0 = tylko gdy motocykl się porusza';

  @override
  String get setBattlo => 'Niski stan akumulatora (V)';

  @override
  String get setBattloHelp => 'Od 9 do 13 V';

  @override
  String get setBattcr => 'Krytyczny stan akumulatora (V)';

  @override
  String get setBattcrHelp => 'Od 9 do 13 V, poniżej progu niskiego stanu';

  @override
  String get setGauto => 'Pilot bramy z zapłonem';

  @override
  String get setGautoHelp =>
      'Automatycznie uruchamia pilot bramy przy włączonym zapłonie';

  @override
  String get errRequired => 'Wymagane';

  @override
  String get errLength => 'Nieprawidłowa długość';

  @override
  String get errDigits => 'Tylko cyfry';

  @override
  String get errExactDigits => 'Dokładnie 6 cyfr';

  @override
  String get errPinDigits => 'Od 4 do 8 cyfr lub puste';

  @override
  String get errRange => 'Poza zakresem';

  @override
  String get errNumber => 'To nie jest liczba';

  @override
  String get errCritAboveLow =>
      'Musi być poniżej progu niskiego stanu akumulatora';

  @override
  String get infoTitle => 'Informacje o urządzeniu';

  @override
  String get infoSerial => 'Nr seryjny';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Kompilacja';

  @override
  String get infoHw => 'Sprzęt';

  @override
  String get infoCores => 'Rdzenie CPU';

  @override
  String get infoHeap => 'Wolna sterta';

  @override
  String get infoSketch => 'Rozmiar firmware';

  @override
  String get infoFree => 'Wolne miejsce na aplikację';

  @override
  String get infoWakes => 'Wybudzenia timer / ruch / zapłon';

  @override
  String get infoNonet => 'Wybudzenia bez sieci';

  @override
  String get infoSms => 'SMS odebrane / wysłane';

  @override
  String get infoLastNet => 'Ostatnia sieć';

  @override
  String get infoLastSms => 'Ostatni SMS';

  @override
  String get infoUptime => 'Łączny czas aktywności';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days d $hours h $minutes min';
  }

  @override
  String get never => 'nigdy';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min temu';
  }

  @override
  String get logClear => 'Wyczyść';

  @override
  String get logEmpty => 'Brak wierszy dziennika';

  @override
  String get otaTitle => 'Aktualizacja firmware';

  @override
  String get otaHint =>
      'Użyj zwykłego obrazu aplikacji GATE_vX.Y.Z.bin. Scalony obraz dla pustej płytki zostanie odrzucony. Aktualizacje działają tylko przez Bluetooth, trzymaj telefon w pobliżu.';

  @override
  String get otaPick => 'Wybierz .bin';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Rozpocznij aktualizację';

  @override
  String get otaAbort => 'Przerwij';

  @override
  String otaConfirm(String name) {
    return 'Wgrać $name do GATE? Trzymaj telefon w pobliżu i nie wyłączaj zapłonu do końca.';
  }

  @override
  String get otaErrName =>
      'To wygląda na obraz scalony, bootloadera lub partycji. Użyj zwykłego obrazu aplikacji GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'To nie jest obraz aplikacji ESP32 (pierwszy bajt nie jest 0xE9).';

  @override
  String get otaErrEmpty => 'Plik jest pusty.';

  @override
  String get otaErrTooLarge => 'Plik jest za duży dla GATE.';

  @override
  String get otaStarting => 'Przygotowanie aktualizacji…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent z $total kB · $speed kB/s · pozostało $eta';
  }

  @override
  String get otaVerifying => 'GATE weryfikuje obraz…';

  @override
  String get otaDone =>
      'Aktualizacja zakończona. GATE uruchamia się ponownie, aplikacja połączy się ponownie.';

  @override
  String otaFailed(String msg) {
    return 'Aktualizacja nie powiodła się: $msg. Dotychczasowy firmware działa dalej.';
  }

  @override
  String get otaAborted =>
      'Aktualizacja przerwana. Dotychczasowy firmware działa dalej.';

  @override
  String get otaRestartNote =>
      'Po udanej aktualizacji GATE uruchamia się ponownie, połączenie zostaje przerwane na kilka sekund. Pilot bramy działa w trakcie aktualizacji.';

  @override
  String get tabLog => 'Dziennik';

  @override
  String get logFilterAll => 'Wszystko';

  @override
  String get logFilterErrors => 'Błędy';

  @override
  String get logFilterWarnings => 'Ostrzeżenia';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Ruch';

  @override
  String get logPause => 'Wstrzymaj autoprzewijanie';

  @override
  String get logResume => 'Wznów autoprzewijanie';

  @override
  String logLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count wiersza, na żywo',
      many: '$count wierszy, na żywo',
      few: '$count wiersze, na żywo',
      one: '$count wiersz, na żywo',
    );
    return '$_temp0';
  }

  @override
  String logPausedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Wstrzymano, $count wiersza',
      many: 'Wstrzymano, $count wierszy',
      few: 'Wstrzymano, $count wiersze',
      one: 'Wstrzymano, $count wiersz',
    );
    return '$_temp0';
  }

  @override
  String get logCopy => 'Kopiuj wszystko';

  @override
  String get logCopied => 'Dziennik skopiowany do schowka';

  @override
  String get logShare => 'Udostępnij';

  @override
  String get logShareSubject => 'Dziennik GATE';

  @override
  String get logNoMatch => 'Brak wierszy dla tego filtra';

  @override
  String get appLanguage => 'Język aplikacji';

  @override
  String get languageSystem => 'Język systemu';
}
