// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Trova il tuo GATE';

  @override
  String get scanHint =>
      'GATE è raggiungibile solo quando è sveglio: quadro acceso, allarme in corso o un breve risveglio. In sonno profondo la radio è spenta, quindi accendi prima il quadro.';

  @override
  String get scanStart => 'Cerca';

  @override
  String get scanStop => 'Interrompi ricerca';

  @override
  String get scanning => 'Ricerca in corso…';

  @override
  String get scanEmpty =>
      'Nessun GATE trovato. Accendi il quadro, resta vicino e cerca di nuovo.';

  @override
  String scanFilterNote(String prefix) {
    return 'Vengono mostrati solo i dispositivi chiamati $prefix… con il servizio GATE.';
  }

  @override
  String get nearby => 'Nelle vicinanze';

  @override
  String get lastDevice => 'Ultimo dispositivo';

  @override
  String get connect => 'Connetti';

  @override
  String get forgetDevice => 'Dimentica dispositivo';

  @override
  String serialLabel(String serial) {
    return 'N. di serie $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Connessione a $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Associazione con $name…';
  }

  @override
  String get pairingTitle => 'Associazione';

  @override
  String pairingHint(String pin) {
    return 'Inserisci il PIN a 6 cifre del tuo GATE (predefinito $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android mostra ora la finestra di associazione. Se non la vedi, controlla le notifiche. L\'associazione si fa una sola volta e resta valida dopo riavvii e sonno profondo.';

  @override
  String get cancel => 'Annulla';

  @override
  String get errBluetoothOff =>
      'Il Bluetooth è disattivato. Attivalo e riprova.';

  @override
  String get errUnsupported => 'Questo telefono non supporta il Bluetooth LE.';

  @override
  String get errPermission =>
      'Manca l\'autorizzazione Bluetooth. Consenti \"Dispositivi nelle vicinanze\" (Android 11 e precedenti: posizione) per GATE nelle impostazioni di Android.';

  @override
  String get errTimeout =>
      'GATE non risponde. Il quadro è acceso e il telefono abbastanza vicino?';

  @override
  String get errAuth =>
      'Associazione non riuscita. Controlla il PIN e riprova. Se i telefoni sono stati cancellati su GATE (BLE FORGET) o il PIN è cambiato, rimuovi prima GATE nelle impostazioni Bluetooth del telefono.';

  @override
  String get errNotGate =>
      'Questo dispositivo non offre il servizio GATE (serve il firmware 3 o successivo).';

  @override
  String get errFailed => 'Connessione non riuscita.';

  @override
  String errNoAnswer(String cmd) {
    return 'Nessuna risposta da GATE a $cmd.';
  }

  @override
  String get connectionLost => 'Connessione persa, riconnessione…';

  @override
  String get disconnect => 'Disconnetti';

  @override
  String get keepScreenOn => 'Mantieni lo schermo acceso';

  @override
  String get screenStaysOn => 'Lo schermo resta acceso finché GATE è connesso';

  @override
  String get screenNormal => 'Lo schermo si spegne come al solito';

  @override
  String get tabHome => 'Stato';

  @override
  String get tabControl => 'Comandi';

  @override
  String get tabSettings => 'Impostazioni';

  @override
  String get tabDevice => 'Dispositivo';

  @override
  String get waitingForData => 'In attesa di dati…';

  @override
  String get on => 'ON';

  @override
  String get off => 'off';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'ricerca';

  @override
  String get pillDoorAuto => 'CANCELLO in ripetizione';

  @override
  String get pillCoverageBad => 'Copertura scarsa';

  @override
  String get pillLowBatt => 'Batteria scarica';

  @override
  String pillOutbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SMS in attesa',
      one: '$count SMS in attesa',
    );
    return '$_temp0';
  }

  @override
  String get pillBusy => 'occupato';

  @override
  String get cardSats => 'Satelliti';

  @override
  String get cardBatt => 'Batteria';

  @override
  String get gpsSearching => 'Ricerca satelliti';

  @override
  String get gnssOff => 'Il GNSS è spento';

  @override
  String get openInMaps => 'Apri in Maps';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Sveglio $up · avvii $boot · urti $vib · firmware $fw';
  }

  @override
  String get statusPolling =>
      'Aggiornamenti dal vivo non disponibili, lettura ogni 2 s';

  @override
  String get controlIdle => 'Tocca un pulsante per inviare un comando.';

  @override
  String commandRunning(String cmd) {
    return '$cmd in corso…';
  }

  @override
  String get deviceBusy => 'GATE è ancora occupato con un comando in coda';

  @override
  String get modemHint =>
      'I comandi del modem vengono messi in coda e possono richiedere fino a un minuto.';

  @override
  String get sectionDoor => 'Telecomando cancello';

  @override
  String get sectionAlarm => 'Allarme';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Manutenzione';

  @override
  String get sectionDanger => 'Zona pericolosa';

  @override
  String get cmdGate => 'Impulso singolo';

  @override
  String get cmdSw2 => 'Secondo pulsante';

  @override
  String get cmdGateAuto => 'Avvia ripetizione';

  @override
  String get cmdGateStop => 'Ferma ripetizione';

  @override
  String get cmdBuzzer => 'Cicalino (2 s)';

  @override
  String get cmdGpsOn => 'GNSS acceso';

  @override
  String get cmdGpsOff => 'GNSS spento';

  @override
  String get cmdLocate => 'Localizza (fino a 30 s)';

  @override
  String get cmdAlarmOn => 'Inserisci allarme';

  @override
  String get cmdAlarmOff => 'Disinserisci allarme';

  @override
  String get cmdModemOn => 'Modem acceso';

  @override
  String get cmdBalance => 'Credito residuo';

  @override
  String get cmdTestSms => 'SMS di prova';

  @override
  String get cmdLowBattReset => 'Azzera batteria scarica';

  @override
  String get cmdCoverageReset => 'Azzera copertura';

  @override
  String get cmdBleForget => 'Dimentica tutti i telefoni';

  @override
  String get cmdSleep => 'Sonno profondo ora';

  @override
  String get cmdReboot => 'Riavvia';

  @override
  String get cmdFactory => 'Ripristino di fabbrica';

  @override
  String get confirmGeneric => 'Sei sicuro?';

  @override
  String get confirmOk => 'Esegui';

  @override
  String get confirmBleForget =>
      'Tutti i telefoni associati vengono cancellati su GATE, anche questo. Ogni telefono dovrà associarsi di nuovo e dovrai rimuovere GATE nelle impostazioni Bluetooth di questo telefono.';

  @override
  String get confirmSleep =>
      'GATE entra ora in sonno profondo (il quadro deve essere spento). Il Bluetooth resta spento finché non si risveglia.';

  @override
  String get confirmReboot =>
      'GATE si riavvia. L\'app si riconnette subito dopo.';

  @override
  String get confirmFactory =>
      'Tutte le impostazioni vengono cancellate e GATE si riavvia con i valori predefiniti, compreso il PIN Bluetooth predefinito.';

  @override
  String get reload => 'Ricarica';

  @override
  String get save => 'Salva';

  @override
  String get settingsInvalid => 'Correggi i campi evidenziati.';

  @override
  String get settingsNoChanges => 'Nessuna modifica.';

  @override
  String settingsResult(String msg) {
    return 'GATE: $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Impossibile leggere le impostazioni: $error';
  }

  @override
  String get blepinNote =>
      'Un nuovo PIN Bluetooth diventa attivo dopo un riavvio di GATE. Poi rimuovi GATE nelle impostazioni Bluetooth del telefono e associalo di nuovo.';

  @override
  String get blepinRestartNote =>
      'Il nuovo PIN Bluetooth è attivo dopo un riavvio.';

  @override
  String get groupPhone => 'Telefono e SMS';

  @override
  String get groupAlarm => 'Allarme';

  @override
  String get groupParking => 'Parcheggio';

  @override
  String get groupBattery => 'Batteria';

  @override
  String get groupDoor => 'Telecomando cancello';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Numero di telefono admin';

  @override
  String get setAdminHelp =>
      'Può inviare comandi SMS e riceve tutti i messaggi';

  @override
  String get setPin => 'PIN della SIM';

  @override
  String get setPinHelp => 'Da 4 a 8 cifre, vuoto senza PIN';

  @override
  String get setBlepin => 'PIN Bluetooth';

  @override
  String get setBlepinHelp => 'Esattamente 6 cifre, attivo dopo un riavvio';

  @override
  String get setVibev => 'Urti per furto';

  @override
  String get setVibevHelp => 'Da 1 a 10 urti entro 10 s contano come furto';

  @override
  String get setEntry => 'Ritardo di ingresso (s)';

  @override
  String get setEntryHelp => 'Da 0 a 900 s prima che scatti l\'allarme';

  @override
  String get setArmdel => 'Ritardo di inserimento (min)';

  @override
  String get setArmdelHelp =>
      'Da 0 a 240 min senza allarme dopo lo spegnimento del quadro';

  @override
  String get setAsms => 'Intervallo avvisi di allarme (min)';

  @override
  String get setAsmsHelp => 'Da 1 a 60 min mentre l\'allarme è attivo';

  @override
  String get setAquiet => 'L\'allarme termina dopo (min)';

  @override
  String get setAquietHelp => 'Da 1 a 240 min senza movimento';

  @override
  String get setCheck => 'Controllo SMS (min)';

  @override
  String get setCheckHelp => 'Da 15 a 720 min durante il parcheggio';

  @override
  String get setCovretry => 'Nuovo tentativo senza copertura (h)';

  @override
  String get setCovretryHelp =>
      'Da 0 a 168 h, 0 = solo quando la moto si muove';

  @override
  String get setBattlo => 'Batteria scarica (V)';

  @override
  String get setBattloHelp => 'Da 9 a 13 V';

  @override
  String get setBattcr => 'Batteria critica (V)';

  @override
  String get setBattcrHelp =>
      'Da 9 a 13 V, sotto la soglia di batteria scarica';

  @override
  String get setGauto => 'Telecomando cancello con il quadro';

  @override
  String get setGautoHelp =>
      'Attiva automaticamente il telecomando del cancello mentre il quadro è acceso';

  @override
  String get errRequired => 'Obbligatorio';

  @override
  String get errLength => 'Lunghezza errata';

  @override
  String get errDigits => 'Solo cifre';

  @override
  String get errExactDigits => 'Esattamente 6 cifre';

  @override
  String get errPinDigits => 'Da 4 a 8 cifre o vuoto';

  @override
  String get errRange => 'Fuori intervallo';

  @override
  String get errNumber => 'Non è un numero';

  @override
  String get errCritAboveLow =>
      'Deve essere sotto la soglia di batteria scarica';

  @override
  String get infoTitle => 'Informazioni sul dispositivo';

  @override
  String get infoSerial => 'N. di serie';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Build';

  @override
  String get infoHw => 'Hardware';

  @override
  String get infoCores => 'Core CPU';

  @override
  String get infoHeap => 'Heap libero';

  @override
  String get infoSketch => 'Dimensione firmware';

  @override
  String get infoFree => 'Spazio libero per l\'app';

  @override
  String get infoWakes => 'Risvegli timer / movimento / quadro';

  @override
  String get infoNonet => 'Risvegli senza rete';

  @override
  String get infoSms => 'SMS ricevuti / inviati';

  @override
  String get infoLastNet => 'Ultima rete';

  @override
  String get infoLastSms => 'Ultimo SMS';

  @override
  String get infoUptime => 'Tempo di veglia totale';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days g $hours h $minutes min';
  }

  @override
  String get never => 'mai';

  @override
  String minutesAgo(int minutes) {
    return '$minutes min fa';
  }

  @override
  String get logClear => 'Cancella';

  @override
  String get logEmpty => 'Ancora nessuna riga di log';

  @override
  String get otaTitle => 'Aggiornamento firmware';

  @override
  String get otaHint =>
      'Usa l\'immagine applicativa semplice GATE_vX.Y.Z.bin. L\'immagine unificata per una scheda vuota viene rifiutata. Gli aggiornamenti funzionano solo via Bluetooth, tieni il telefono vicino.';

  @override
  String get otaPick => 'Scegli .bin';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Avvia aggiornamento';

  @override
  String get otaAbort => 'Interrompi';

  @override
  String otaConfirm(String name) {
    return 'Caricare $name su GATE? Tieni il telefono vicino e il quadro acceso fino al termine.';
  }

  @override
  String get otaErrName =>
      'Sembra un\'immagine unificata, di bootloader o di partizione. Usa l\'immagine applicativa semplice GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'Non è un\'immagine applicativa ESP32 (il primo byte non è 0xE9).';

  @override
  String get otaErrEmpty => 'Il file è vuoto.';

  @override
  String get otaErrTooLarge => 'Il file è troppo grande per GATE.';

  @override
  String get otaStarting => 'Preparazione dell\'aggiornamento…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent di $total kB · $speed kB/s · mancano $eta';
  }

  @override
  String get otaVerifying => 'GATE verifica l\'immagine…';

  @override
  String get otaDone =>
      'Aggiornamento completato. GATE si riavvia ora, l\'app si riconnette.';

  @override
  String otaFailed(String msg) {
    return 'Aggiornamento non riuscito: $msg. Il firmware precedente continua a funzionare.';
  }

  @override
  String get otaAborted =>
      'Aggiornamento interrotto. Il firmware precedente continua a funzionare.';

  @override
  String get otaRestartNote =>
      'GATE si riavvia dopo un aggiornamento riuscito, la connessione cade per qualche secondo. Il telecomando del cancello continua a funzionare durante l\'aggiornamento.';

  @override
  String get tabLog => 'Log';

  @override
  String get logFilterAll => 'Tutto';

  @override
  String get logFilterErrors => 'Errori';

  @override
  String get logFilterWarnings => 'Avvisi';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Movimento';

  @override
  String get logPause => 'Sospendi scorrimento automatico';

  @override
  String get logResume => 'Riprendi scorrimento automatico';

  @override
  String logLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count righe, dal vivo',
      one: '$count riga, dal vivo',
    );
    return '$_temp0';
  }

  @override
  String logPausedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In pausa, $count righe',
      one: 'In pausa, $count riga',
    );
    return '$_temp0';
  }

  @override
  String get logCopy => 'Copia tutto';

  @override
  String get logCopied => 'Log copiato negli appunti';

  @override
  String get logShare => 'Condividi';

  @override
  String get logShareSubject => 'Log di GATE';

  @override
  String get logNoMatch => 'Nessuna riga per questo filtro';

  @override
  String get appLanguage => 'Lingua dell\'app';

  @override
  String get languageSystem => 'Lingua di sistema';
}
