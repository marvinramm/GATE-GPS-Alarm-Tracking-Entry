// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'GATE';

  @override
  String get scanTitle => 'Trouver votre GATE';

  @override
  String get scanHint =>
      'GATE n\'est joignable que lorsqu\'il est réveillé : contact mis, alarme en cours ou bref réveil. En veille profonde, sa radio est coupée, mettez donc d\'abord le contact.';

  @override
  String get scanStart => 'Rechercher';

  @override
  String get scanStop => 'Arrêter la recherche';

  @override
  String get scanning => 'Recherche…';

  @override
  String get scanEmpty =>
      'Aucun GATE trouvé. Mettez le contact, restez à proximité et relancez la recherche.';

  @override
  String scanFilterNote(String prefix) {
    return 'Seuls les appareils nommés $prefix… avec le service GATE sont affichés.';
  }

  @override
  String get nearby => 'À proximité';

  @override
  String get lastDevice => 'Dernier appareil';

  @override
  String get connect => 'Connecter';

  @override
  String get forgetDevice => 'Oublier l\'appareil';

  @override
  String serialLabel(String serial) {
    return 'N° de série $serial';
  }

  @override
  String connectingTo(String name) {
    return 'Connexion à $name…';
  }

  @override
  String pairingWith(String name) {
    return 'Appairage avec $name…';
  }

  @override
  String get pairingTitle => 'Appairage';

  @override
  String pairingHint(String pin) {
    return 'Saisissez le PIN à 6 chiffres de votre GATE (par défaut $pin).';
  }

  @override
  String get pairingDialogNote =>
      'Android affiche maintenant sa fenêtre d\'appairage. Si elle n\'apparaît pas, regardez dans les notifications. L\'appairage ne se fait qu\'une fois, il survit aux redémarrages et à la veille profonde.';

  @override
  String get cancel => 'Annuler';

  @override
  String get errBluetoothOff =>
      'Le Bluetooth est désactivé. Activez-le et réessayez.';

  @override
  String get errUnsupported =>
      'Ce téléphone ne prend pas en charge le Bluetooth LE.';

  @override
  String get errPermission =>
      'Autorisation Bluetooth manquante. Autorisez « Appareils à proximité » (Android 11 et antérieur : position) pour GATE dans les paramètres Android.';

  @override
  String get errTimeout =>
      'GATE ne répond pas. Le contact est-il mis et le téléphone assez proche ?';

  @override
  String get errAuth =>
      'L\'appairage a échoué. Vérifiez le PIN et réessayez. Si les téléphones ont été supprimés sur GATE (BLE FORGET) ou si le PIN a changé, supprimez d\'abord GATE dans les paramètres Bluetooth de votre téléphone.';

  @override
  String get errNotGate =>
      'Cet appareil ne propose pas le service GATE (firmware 3 ou plus récent requis).';

  @override
  String get errFailed => 'La connexion a échoué.';

  @override
  String errNoAnswer(String cmd) {
    return 'Pas de réponse de GATE à $cmd.';
  }

  @override
  String get connectionLost => 'Connexion perdue, reconnexion…';

  @override
  String get disconnect => 'Déconnecter';

  @override
  String get keepScreenOn => 'Garder l\'écran allumé';

  @override
  String get screenStaysOn =>
      'L\'écran reste allumé tant que GATE est connecté';

  @override
  String get screenNormal => 'L\'écran s\'éteint normalement';

  @override
  String get tabHome => 'État';

  @override
  String get tabControl => 'Commandes';

  @override
  String get tabSettings => 'Réglages';

  @override
  String get tabDevice => 'Appareil';

  @override
  String get waitingForData => 'En attente de données…';

  @override
  String get on => 'ON';

  @override
  String get off => 'off';

  @override
  String get gpsFix => 'fix';

  @override
  String get gpsSearch => 'recherche';

  @override
  String get pillDoorAuto => 'PORTAIL en répétition';

  @override
  String get pillCoverageBad => 'Mauvaise couverture';

  @override
  String get pillLowBatt => 'Batterie faible';

  @override
  String pillOutbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count SMS en attente',
      one: '$count SMS en attente',
    );
    return '$_temp0';
  }

  @override
  String get pillBusy => 'occupé';

  @override
  String get cardSats => 'Satellites';

  @override
  String get cardBatt => 'Batterie';

  @override
  String get gpsSearching => 'Recherche de satellites';

  @override
  String get gnssOff => 'Le GNSS est désactivé';

  @override
  String get openInMaps => 'Ouvrir dans Maps';

  @override
  String statusFooter(String up, int boot, int vib, String fw) {
    return 'Éveillé $up · démarrages $boot · chocs $vib · firmware $fw';
  }

  @override
  String get statusPolling =>
      'Mises à jour en direct indisponibles, lecture toutes les 2 s';

  @override
  String get controlIdle => 'Appuyez sur un bouton pour envoyer une commande.';

  @override
  String commandRunning(String cmd) {
    return '$cmd en cours…';
  }

  @override
  String get deviceBusy => 'GATE traite encore une commande en file d\'attente';

  @override
  String get modemHint =>
      'Les commandes modem sont mises en file d\'attente et peuvent prendre jusqu\'à une minute.';

  @override
  String get sectionDoor => 'Télécommande de portail';

  @override
  String get sectionAlarm => 'Alarme';

  @override
  String get sectionGnss => 'GNSS';

  @override
  String get sectionModem => 'Modem';

  @override
  String get sectionMaintenance => 'Maintenance';

  @override
  String get sectionDanger => 'Zone de danger';

  @override
  String get cmdGate => 'Impulsion unique';

  @override
  String get cmdSw2 => 'Deuxième bouton';

  @override
  String get cmdGateAuto => 'Démarrer la répétition';

  @override
  String get cmdGateStop => 'Arrêter la répétition';

  @override
  String get cmdBuzzer => 'Buzzer (2 s)';

  @override
  String get cmdGpsOn => 'GNSS activé';

  @override
  String get cmdGpsOff => 'GNSS désactivé';

  @override
  String get cmdLocate => 'Localiser (jusqu\'à 30 s)';

  @override
  String get cmdAlarmOn => 'Armer l\'alarme';

  @override
  String get cmdAlarmOff => 'Désarmer l\'alarme';

  @override
  String get cmdModemOn => 'Modem activé';

  @override
  String get cmdBalance => 'Crédit prépayé';

  @override
  String get cmdTestSms => 'SMS de test';

  @override
  String get cmdLowBattReset => 'Réinitialiser batterie faible';

  @override
  String get cmdCoverageReset => 'Réinitialiser la couverture';

  @override
  String get cmdBleForget => 'Oublier tous les téléphones';

  @override
  String get cmdSleep => 'Veille profonde maintenant';

  @override
  String get cmdReboot => 'Redémarrer';

  @override
  String get cmdFactory => 'Réinitialisation d\'usine';

  @override
  String get confirmGeneric => 'Êtes-vous sûr ?';

  @override
  String get confirmOk => 'Exécuter';

  @override
  String get confirmBleForget =>
      'Tous les téléphones appairés sont supprimés sur GATE, celui-ci aussi. Chaque téléphone doit être appairé à nouveau, et vous devez supprimer GATE dans les paramètres Bluetooth de ce téléphone.';

  @override
  String get confirmSleep =>
      'GATE passe maintenant en veille profonde (le contact doit être coupé). Le Bluetooth reste désactivé jusqu\'à son réveil.';

  @override
  String get confirmReboot =>
      'GATE redémarre. L\'application se reconnecte ensuite.';

  @override
  String get confirmFactory =>
      'Tous les réglages sont effacés et GATE redémarre avec les valeurs par défaut, y compris le PIN Bluetooth par défaut.';

  @override
  String get reload => 'Recharger';

  @override
  String get save => 'Enregistrer';

  @override
  String get settingsInvalid => 'Veuillez corriger les champs signalés.';

  @override
  String get settingsNoChanges => 'Aucune modification.';

  @override
  String settingsResult(String msg) {
    return 'GATE : $msg';
  }

  @override
  String settingsLoadFailed(String error) {
    return 'Impossible de lire les réglages : $error';
  }

  @override
  String get blepinNote =>
      'Un nouveau PIN Bluetooth prend effet après un redémarrage de GATE. Supprimez ensuite GATE dans les paramètres Bluetooth de votre téléphone et appairez-le à nouveau.';

  @override
  String get blepinRestartNote =>
      'Le nouveau PIN Bluetooth est actif après un redémarrage.';

  @override
  String get groupPhone => 'Téléphone et SMS';

  @override
  String get groupAlarm => 'Alarme';

  @override
  String get groupParking => 'Stationnement';

  @override
  String get groupBattery => 'Batterie';

  @override
  String get groupDoor => 'Télécommande de portail';

  @override
  String get groupBle => 'Bluetooth';

  @override
  String get setAdmin => 'Numéro de téléphone admin';

  @override
  String get setAdminHelp =>
      'Peut envoyer des commandes SMS et reçoit tous les messages';

  @override
  String get setPin => 'PIN de la SIM';

  @override
  String get setPinHelp => '4 à 8 chiffres, vide sans PIN';

  @override
  String get setBlepin => 'PIN Bluetooth';

  @override
  String get setBlepinHelp =>
      'Exactement 6 chiffres, actif après un redémarrage';

  @override
  String get setVibev => 'Chocs pour un vol';

  @override
  String get setVibevHelp => '1 à 10 chocs en 10 s comptent comme un vol';

  @override
  String get setEntry => 'Délai d\'entrée (s)';

  @override
  String get setEntryHelp => '0 à 900 s avant le déclenchement de l\'alarme';

  @override
  String get setArmdel => 'Délai d\'armement (min)';

  @override
  String get setArmdelHelp =>
      '0 à 240 min sans alarme après la coupure du contact';

  @override
  String get setAsms => 'Intervalle des rapports d\'alarme (min)';

  @override
  String get setAsmsHelp => '1 à 60 min pendant l\'alarme';

  @override
  String get setAquiet => 'Fin de l\'alarme après (min)';

  @override
  String get setAquietHelp => '1 à 240 min sans mouvement';

  @override
  String get setCheck => 'Vérification des SMS (min)';

  @override
  String get setCheckHelp => '15 à 720 min en stationnement';

  @override
  String get setCovretry => 'Nouvel essai sans couverture (h)';

  @override
  String get setCovretryHelp => '0 à 168 h, 0 = uniquement quand la moto bouge';

  @override
  String get setBattlo => 'Batterie faible (V)';

  @override
  String get setBattloHelp => '9 à 13 V';

  @override
  String get setBattcr => 'Batterie critique (V)';

  @override
  String get setBattcrHelp => '9 à 13 V, sous le seuil de batterie faible';

  @override
  String get setGauto => 'Télécommande de portail avec le contact';

  @override
  String get setGautoHelp =>
      'Déclenche automatiquement la télécommande de portail tant que le contact est mis';

  @override
  String get errRequired => 'Obligatoire';

  @override
  String get errLength => 'Longueur incorrecte';

  @override
  String get errDigits => 'Chiffres uniquement';

  @override
  String get errExactDigits => 'Exactement 6 chiffres';

  @override
  String get errPinDigits => '4 à 8 chiffres ou vide';

  @override
  String get errRange => 'Hors limites';

  @override
  String get errNumber => 'Pas un nombre';

  @override
  String get errCritAboveLow =>
      'Doit être inférieur au seuil de batterie faible';

  @override
  String get infoTitle => 'Informations sur l\'appareil';

  @override
  String get infoSerial => 'N° de série';

  @override
  String get infoFw => 'Firmware';

  @override
  String get infoBuild => 'Build';

  @override
  String get infoHw => 'Matériel';

  @override
  String get infoCores => 'Cœurs CPU';

  @override
  String get infoHeap => 'Tas libre';

  @override
  String get infoSketch => 'Taille du firmware';

  @override
  String get infoFree => 'Espace application libre';

  @override
  String get infoWakes => 'Réveils minuterie / mouvement / contact';

  @override
  String get infoNonet => 'Réveils sans réseau';

  @override
  String get infoSms => 'SMS reçus / envoyés';

  @override
  String get infoLastNet => 'Dernier réseau';

  @override
  String get infoLastSms => 'Dernier SMS';

  @override
  String get infoUptime => 'Temps d\'éveil total';

  @override
  String uptimeValue(int days, int hours, int minutes) {
    return '$days j $hours h $minutes min';
  }

  @override
  String get never => 'jamais';

  @override
  String minutesAgo(int minutes) {
    return 'il y a $minutes min';
  }

  @override
  String get logClear => 'Effacer';

  @override
  String get logEmpty => 'Pas encore de lignes de journal';

  @override
  String get otaTitle => 'Mise à jour du firmware';

  @override
  String get otaHint =>
      'Utilisez l\'image d\'application simple GATE_vX.Y.Z.bin. L\'image fusionnée pour une carte vierge est refusée. Les mises à jour se font uniquement par Bluetooth, gardez le téléphone à proximité.';

  @override
  String get otaPick => 'Choisir un .bin';

  @override
  String otaFile(String name, String size) {
    return '$name ($size kB)';
  }

  @override
  String get otaStart => 'Lancer la mise à jour';

  @override
  String get otaAbort => 'Interrompre';

  @override
  String otaConfirm(String name) {
    return 'Envoyer $name à GATE ? Gardez le téléphone à proximité et le contact mis jusqu\'à la fin.';
  }

  @override
  String get otaErrName =>
      'Cela ressemble à une image fusionnée, de bootloader ou de partition. Utilisez l\'image d\'application simple GATE_vX.Y.Z.bin.';

  @override
  String get otaErrMagic =>
      'Ce n\'est pas une image d\'application ESP32 (le premier octet n\'est pas 0xE9).';

  @override
  String get otaErrEmpty => 'Le fichier est vide.';

  @override
  String get otaErrTooLarge => 'Le fichier est trop volumineux pour GATE.';

  @override
  String get otaStarting => 'Préparation de la mise à jour…';

  @override
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  ) {
    return '$percent % · $sent sur $total kB · $speed kB/s · reste $eta';
  }

  @override
  String get otaVerifying => 'GATE vérifie l\'image…';

  @override
  String get otaDone =>
      'Mise à jour terminée. GATE redémarre, l\'application se reconnecte.';

  @override
  String otaFailed(String msg) {
    return 'La mise à jour a échoué : $msg. L\'ancien firmware continue de fonctionner.';
  }

  @override
  String get otaAborted =>
      'Mise à jour interrompue. L\'ancien firmware continue de fonctionner.';

  @override
  String get otaRestartNote =>
      'GATE redémarre après une mise à jour réussie, la connexion est coupée quelques secondes. La télécommande de portail continue de fonctionner pendant la mise à jour.';

  @override
  String get tabLog => 'Journal';

  @override
  String get logFilterAll => 'Tout';

  @override
  String get logFilterErrors => 'Erreurs';

  @override
  String get logFilterWarnings => 'Avertissements';

  @override
  String get logFilterSms => 'SMS';

  @override
  String get logFilterGnss => 'GNSS';

  @override
  String get logFilterBle => 'BLE';

  @override
  String get logFilterMotion => 'Mouvement';

  @override
  String get logPause => 'Suspendre le défilement auto';

  @override
  String get logResume => 'Reprendre le défilement auto';

  @override
  String logLineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lignes, en direct',
      one: '$count ligne, en direct',
    );
    return '$_temp0';
  }

  @override
  String logPausedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'En pause, $count lignes',
      one: 'En pause, $count ligne',
    );
    return '$_temp0';
  }

  @override
  String get logCopy => 'Tout copier';

  @override
  String get logCopied => 'Journal copié dans le presse-papiers';

  @override
  String get logShare => 'Partager';

  @override
  String get logShareSubject => 'Journal GATE';

  @override
  String get logNoMatch => 'Aucune ligne pour ce filtre';

  @override
  String get appLanguage => 'Langue de l\'application';

  @override
  String get languageSystem => 'Langue du système';
}
