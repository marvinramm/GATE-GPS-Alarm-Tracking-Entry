import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_nl.dart';
import 'app_localizations_pl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('nl'),
    Locale('pl'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'GATE'**
  String get appTitle;

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Find your GATE'**
  String get scanTitle;

  /// No description provided for @scanHint.
  ///
  /// In en, this message translates to:
  /// **'GATE is only reachable while it is awake: ignition on, alarm running or a short wake-up. In deep sleep its radio is off, so switch the ignition on first.'**
  String get scanHint;

  /// No description provided for @scanStart.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanStart;

  /// No description provided for @scanStop.
  ///
  /// In en, this message translates to:
  /// **'Stop scanning'**
  String get scanStop;

  /// No description provided for @scanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get scanning;

  /// No description provided for @scanEmpty.
  ///
  /// In en, this message translates to:
  /// **'No GATE found. Switch the ignition on, stay close and scan again.'**
  String get scanEmpty;

  /// No description provided for @scanFilterNote.
  ///
  /// In en, this message translates to:
  /// **'Only devices named {prefix}… with the GATE service are listed.'**
  String scanFilterNote(String prefix);

  /// No description provided for @nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearby;

  /// No description provided for @lastDevice.
  ///
  /// In en, this message translates to:
  /// **'Last device'**
  String get lastDevice;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @forgetDevice.
  ///
  /// In en, this message translates to:
  /// **'Forget device'**
  String get forgetDevice;

  /// No description provided for @serialLabel.
  ///
  /// In en, this message translates to:
  /// **'Serial {serial}'**
  String serialLabel(String serial);

  /// No description provided for @connectingTo.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {name}…'**
  String connectingTo(String name);

  /// No description provided for @pairingWith.
  ///
  /// In en, this message translates to:
  /// **'Pairing with {name}…'**
  String pairingWith(String name);

  /// No description provided for @pairingTitle.
  ///
  /// In en, this message translates to:
  /// **'Pairing'**
  String get pairingTitle;

  /// No description provided for @pairingHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6 digit PIN of your GATE (default {pin}).'**
  String pairingHint(String pin);

  /// No description provided for @pairingDialogNote.
  ///
  /// In en, this message translates to:
  /// **'Android shows its pairing dialog now. If you do not see it, check the notifications. You only pair once, the bond survives restarts and deep sleep.'**
  String get pairingDialogNote;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @errBluetoothOff.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth is off. Switch it on and try again.'**
  String get errBluetoothOff;

  /// No description provided for @errUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This phone does not support Bluetooth LE.'**
  String get errUnsupported;

  /// No description provided for @errPermission.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth permission missing. Allow \"Nearby devices\" (Android 11 and older: location) for GATE in the Android settings.'**
  String get errPermission;

  /// No description provided for @errTimeout.
  ///
  /// In en, this message translates to:
  /// **'GATE did not answer. Is the ignition on and the phone close enough?'**
  String get errTimeout;

  /// No description provided for @errAuth.
  ///
  /// In en, this message translates to:
  /// **'Pairing failed. Check the PIN and try again. If the phones were deleted on GATE (BLE FORGET) or the PIN changed, remove GATE in the Bluetooth settings of your phone first.'**
  String get errAuth;

  /// No description provided for @errNotGate.
  ///
  /// In en, this message translates to:
  /// **'This device does not offer the GATE service (firmware 3 or newer needed).'**
  String get errNotGate;

  /// No description provided for @errFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed.'**
  String get errFailed;

  /// No description provided for @errNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer from GATE to {cmd}.'**
  String errNoAnswer(String cmd);

  /// No description provided for @connectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost, reconnecting…'**
  String get connectionLost;

  /// No description provided for @disconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep screen on'**
  String get keepScreenOn;

  /// No description provided for @screenStaysOn.
  ///
  /// In en, this message translates to:
  /// **'Screen stays on while GATE is connected'**
  String get screenStaysOn;

  /// No description provided for @screenNormal.
  ///
  /// In en, this message translates to:
  /// **'Screen turns off as usual'**
  String get screenNormal;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get tabHome;

  /// No description provided for @tabControl.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get tabControl;

  /// No description provided for @tabSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get tabSettings;

  /// No description provided for @tabDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get tabDevice;

  /// No description provided for @waitingForData.
  ///
  /// In en, this message translates to:
  /// **'Waiting for data…'**
  String get waitingForData;

  /// No description provided for @on.
  ///
  /// In en, this message translates to:
  /// **'ON'**
  String get on;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'off'**
  String get off;

  /// No description provided for @gpsFix.
  ///
  /// In en, this message translates to:
  /// **'fix'**
  String get gpsFix;

  /// No description provided for @gpsSearch.
  ///
  /// In en, this message translates to:
  /// **'search'**
  String get gpsSearch;

  /// No description provided for @pillDoorAuto.
  ///
  /// In en, this message translates to:
  /// **'DOOR repeating'**
  String get pillDoorAuto;

  /// No description provided for @pillCoverageBad.
  ///
  /// In en, this message translates to:
  /// **'Coverage bad'**
  String get pillCoverageBad;

  /// No description provided for @pillLowBatt.
  ///
  /// In en, this message translates to:
  /// **'Low battery'**
  String get pillLowBatt;

  /// No description provided for @pillOutbox.
  ///
  /// In en, this message translates to:
  /// **'{count} SMS waiting'**
  String pillOutbox(int count);

  /// No description provided for @pillBusy.
  ///
  /// In en, this message translates to:
  /// **'busy'**
  String get pillBusy;

  /// No description provided for @cardSats.
  ///
  /// In en, this message translates to:
  /// **'Satellites'**
  String get cardSats;

  /// No description provided for @cardBatt.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get cardBatt;

  /// No description provided for @gpsSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching for satellites'**
  String get gpsSearching;

  /// No description provided for @gnssOff.
  ///
  /// In en, this message translates to:
  /// **'GNSS is off'**
  String get gnssOff;

  /// No description provided for @openInMaps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get openInMaps;

  /// No description provided for @statusFooter.
  ///
  /// In en, this message translates to:
  /// **'Awake {up} · boot {boot} · shocks {vib} · firmware {fw}'**
  String statusFooter(String up, int boot, int vib, String fw);

  /// No description provided for @statusPolling.
  ///
  /// In en, this message translates to:
  /// **'Live updates unavailable, reading every 2 s'**
  String get statusPolling;

  /// No description provided for @controlIdle.
  ///
  /// In en, this message translates to:
  /// **'Tap a button to send a command.'**
  String get controlIdle;

  /// No description provided for @commandRunning.
  ///
  /// In en, this message translates to:
  /// **'{cmd} running…'**
  String commandRunning(String cmd);

  /// No description provided for @deviceBusy.
  ///
  /// In en, this message translates to:
  /// **'GATE is still busy with a queued command'**
  String get deviceBusy;

  /// No description provided for @modemHint.
  ///
  /// In en, this message translates to:
  /// **'Modem commands are queued and can take up to a minute.'**
  String get modemHint;

  /// No description provided for @sectionDoor.
  ///
  /// In en, this message translates to:
  /// **'Door remote'**
  String get sectionDoor;

  /// No description provided for @sectionAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get sectionAlarm;

  /// No description provided for @sectionGnss.
  ///
  /// In en, this message translates to:
  /// **'GNSS'**
  String get sectionGnss;

  /// No description provided for @sectionModem.
  ///
  /// In en, this message translates to:
  /// **'Modem'**
  String get sectionModem;

  /// No description provided for @sectionMaintenance.
  ///
  /// In en, this message translates to:
  /// **'Maintenance'**
  String get sectionMaintenance;

  /// No description provided for @sectionDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger zone'**
  String get sectionDanger;

  /// No description provided for @cmdGate.
  ///
  /// In en, this message translates to:
  /// **'Single pulse'**
  String get cmdGate;

  /// No description provided for @cmdSw2.
  ///
  /// In en, this message translates to:
  /// **'Second button'**
  String get cmdSw2;

  /// No description provided for @cmdGateAuto.
  ///
  /// In en, this message translates to:
  /// **'Start repeating'**
  String get cmdGateAuto;

  /// No description provided for @cmdGateStop.
  ///
  /// In en, this message translates to:
  /// **'Stop repeating'**
  String get cmdGateStop;

  /// No description provided for @cmdBuzzer.
  ///
  /// In en, this message translates to:
  /// **'Buzzer (2 s)'**
  String get cmdBuzzer;

  /// No description provided for @cmdGpsOn.
  ///
  /// In en, this message translates to:
  /// **'GNSS on'**
  String get cmdGpsOn;

  /// No description provided for @cmdGpsOff.
  ///
  /// In en, this message translates to:
  /// **'GNSS off'**
  String get cmdGpsOff;

  /// No description provided for @cmdLocate.
  ///
  /// In en, this message translates to:
  /// **'Locate (up to 30 s)'**
  String get cmdLocate;

  /// No description provided for @cmdAlarmOn.
  ///
  /// In en, this message translates to:
  /// **'Arm alarm'**
  String get cmdAlarmOn;

  /// No description provided for @cmdAlarmOff.
  ///
  /// In en, this message translates to:
  /// **'Disarm alarm'**
  String get cmdAlarmOff;

  /// No description provided for @cmdModemOn.
  ///
  /// In en, this message translates to:
  /// **'Modem on'**
  String get cmdModemOn;

  /// No description provided for @cmdBalance.
  ///
  /// In en, this message translates to:
  /// **'Prepaid credit'**
  String get cmdBalance;

  /// No description provided for @cmdTestSms.
  ///
  /// In en, this message translates to:
  /// **'Test SMS'**
  String get cmdTestSms;

  /// No description provided for @cmdLowBattReset.
  ///
  /// In en, this message translates to:
  /// **'Reset low battery'**
  String get cmdLowBattReset;

  /// No description provided for @cmdCoverageReset.
  ///
  /// In en, this message translates to:
  /// **'Reset coverage'**
  String get cmdCoverageReset;

  /// No description provided for @cmdBleForget.
  ///
  /// In en, this message translates to:
  /// **'Forget all phones'**
  String get cmdBleForget;

  /// No description provided for @cmdSleep.
  ///
  /// In en, this message translates to:
  /// **'Deep sleep now'**
  String get cmdSleep;

  /// No description provided for @cmdReboot.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get cmdReboot;

  /// No description provided for @cmdFactory.
  ///
  /// In en, this message translates to:
  /// **'Factory reset'**
  String get cmdFactory;

  /// No description provided for @confirmGeneric.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get confirmGeneric;

  /// No description provided for @confirmOk.
  ///
  /// In en, this message translates to:
  /// **'Do it'**
  String get confirmOk;

  /// No description provided for @confirmBleForget.
  ///
  /// In en, this message translates to:
  /// **'All paired phones are deleted on GATE, this one too. Every phone has to pair again, and you have to remove GATE in the Bluetooth settings of this phone.'**
  String get confirmBleForget;

  /// No description provided for @confirmSleep.
  ///
  /// In en, this message translates to:
  /// **'GATE goes to deep sleep now (the ignition must be off). Bluetooth stays off until it wakes up.'**
  String get confirmSleep;

  /// No description provided for @confirmReboot.
  ///
  /// In en, this message translates to:
  /// **'GATE restarts. The app reconnects afterwards.'**
  String get confirmReboot;

  /// No description provided for @confirmFactory.
  ///
  /// In en, this message translates to:
  /// **'All settings are cleared and GATE restarts with the defaults, including the default Bluetooth PIN.'**
  String get confirmFactory;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @settingsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please fix the marked fields.'**
  String get settingsInvalid;

  /// No description provided for @settingsNoChanges.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed.'**
  String get settingsNoChanges;

  /// No description provided for @settingsResult.
  ///
  /// In en, this message translates to:
  /// **'GATE: {msg}'**
  String settingsResult(String msg);

  /// No description provided for @settingsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the settings: {error}'**
  String settingsLoadFailed(String error);

  /// No description provided for @blepinNote.
  ///
  /// In en, this message translates to:
  /// **'A new Bluetooth PIN takes effect after a restart of GATE. Then remove GATE in the Bluetooth settings of your phone and pair again.'**
  String get blepinNote;

  /// No description provided for @blepinRestartNote.
  ///
  /// In en, this message translates to:
  /// **'The new Bluetooth PIN is active after a restart.'**
  String get blepinRestartNote;

  /// No description provided for @groupPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone and SMS'**
  String get groupPhone;

  /// No description provided for @groupAlarm.
  ///
  /// In en, this message translates to:
  /// **'Alarm'**
  String get groupAlarm;

  /// No description provided for @groupParking.
  ///
  /// In en, this message translates to:
  /// **'Parking'**
  String get groupParking;

  /// No description provided for @groupBattery.
  ///
  /// In en, this message translates to:
  /// **'Battery'**
  String get groupBattery;

  /// No description provided for @groupDoor.
  ///
  /// In en, this message translates to:
  /// **'Door remote'**
  String get groupDoor;

  /// No description provided for @groupBle.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth'**
  String get groupBle;

  /// No description provided for @setAdmin.
  ///
  /// In en, this message translates to:
  /// **'Admin phone number'**
  String get setAdmin;

  /// No description provided for @setAdminHelp.
  ///
  /// In en, this message translates to:
  /// **'May send SMS commands and receives all messages'**
  String get setAdminHelp;

  /// No description provided for @setPin.
  ///
  /// In en, this message translates to:
  /// **'SIM PIN'**
  String get setPin;

  /// No description provided for @setPinHelp.
  ///
  /// In en, this message translates to:
  /// **'4 to 8 digits, empty without PIN'**
  String get setPinHelp;

  /// No description provided for @setBlepin.
  ///
  /// In en, this message translates to:
  /// **'Bluetooth PIN'**
  String get setBlepin;

  /// No description provided for @setBlepinHelp.
  ///
  /// In en, this message translates to:
  /// **'Exactly 6 digits, active after a restart'**
  String get setBlepinHelp;

  /// No description provided for @setVibev.
  ///
  /// In en, this message translates to:
  /// **'Shocks for theft'**
  String get setVibev;

  /// No description provided for @setVibevHelp.
  ///
  /// In en, this message translates to:
  /// **'1 to 10 shocks inside 10 s count as theft'**
  String get setVibevHelp;

  /// No description provided for @setEntry.
  ///
  /// In en, this message translates to:
  /// **'Entry delay (s)'**
  String get setEntry;

  /// No description provided for @setEntryHelp.
  ///
  /// In en, this message translates to:
  /// **'0 to 900 s before the alarm goes off'**
  String get setEntryHelp;

  /// No description provided for @setArmdel.
  ///
  /// In en, this message translates to:
  /// **'Arming delay (min)'**
  String get setArmdel;

  /// No description provided for @setArmdelHelp.
  ///
  /// In en, this message translates to:
  /// **'0 to 240 min without alarm after the ignition goes off'**
  String get setArmdelHelp;

  /// No description provided for @setAsms.
  ///
  /// In en, this message translates to:
  /// **'Alarm report interval (min)'**
  String get setAsms;

  /// No description provided for @setAsmsHelp.
  ///
  /// In en, this message translates to:
  /// **'1 to 60 min while the alarm runs'**
  String get setAsmsHelp;

  /// No description provided for @setAquiet.
  ///
  /// In en, this message translates to:
  /// **'Alarm clears after (min)'**
  String get setAquiet;

  /// No description provided for @setAquietHelp.
  ///
  /// In en, this message translates to:
  /// **'1 to 240 min without motion'**
  String get setAquietHelp;

  /// No description provided for @setCheck.
  ///
  /// In en, this message translates to:
  /// **'Inbox check (min)'**
  String get setCheck;

  /// No description provided for @setCheckHelp.
  ///
  /// In en, this message translates to:
  /// **'15 to 720 min while parked'**
  String get setCheckHelp;

  /// No description provided for @setCovretry.
  ///
  /// In en, this message translates to:
  /// **'Retry with bad coverage (h)'**
  String get setCovretry;

  /// No description provided for @setCovretryHelp.
  ///
  /// In en, this message translates to:
  /// **'0 to 168 h, 0 = only when the bike moves'**
  String get setCovretryHelp;

  /// No description provided for @setBattlo.
  ///
  /// In en, this message translates to:
  /// **'Low battery (V)'**
  String get setBattlo;

  /// No description provided for @setBattloHelp.
  ///
  /// In en, this message translates to:
  /// **'9 to 13 V'**
  String get setBattloHelp;

  /// No description provided for @setBattcr.
  ///
  /// In en, this message translates to:
  /// **'Critical battery (V)'**
  String get setBattcr;

  /// No description provided for @setBattcrHelp.
  ///
  /// In en, this message translates to:
  /// **'9 to 13 V, below the low threshold'**
  String get setBattcrHelp;

  /// No description provided for @setGauto.
  ///
  /// In en, this message translates to:
  /// **'Door remote with ignition'**
  String get setGauto;

  /// No description provided for @setGautoHelp.
  ///
  /// In en, this message translates to:
  /// **'Fire the door remote automatically while the ignition is on'**
  String get setGautoHelp;

  /// No description provided for @errRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get errRequired;

  /// No description provided for @errLength.
  ///
  /// In en, this message translates to:
  /// **'Wrong length'**
  String get errLength;

  /// No description provided for @errDigits.
  ///
  /// In en, this message translates to:
  /// **'Digits only'**
  String get errDigits;

  /// No description provided for @errExactDigits.
  ///
  /// In en, this message translates to:
  /// **'Exactly 6 digits'**
  String get errExactDigits;

  /// No description provided for @errPinDigits.
  ///
  /// In en, this message translates to:
  /// **'4 to 8 digits or empty'**
  String get errPinDigits;

  /// No description provided for @errRange.
  ///
  /// In en, this message translates to:
  /// **'Out of range'**
  String get errRange;

  /// No description provided for @errNumber.
  ///
  /// In en, this message translates to:
  /// **'Not a number'**
  String get errNumber;

  /// No description provided for @errCritAboveLow.
  ///
  /// In en, this message translates to:
  /// **'Must be below the low battery threshold'**
  String get errCritAboveLow;

  /// No description provided for @infoTitle.
  ///
  /// In en, this message translates to:
  /// **'Device information'**
  String get infoTitle;

  /// No description provided for @infoSerial.
  ///
  /// In en, this message translates to:
  /// **'Serial'**
  String get infoSerial;

  /// No description provided for @infoFw.
  ///
  /// In en, this message translates to:
  /// **'Firmware'**
  String get infoFw;

  /// No description provided for @infoBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get infoBuild;

  /// No description provided for @infoHw.
  ///
  /// In en, this message translates to:
  /// **'Hardware'**
  String get infoHw;

  /// No description provided for @infoCores.
  ///
  /// In en, this message translates to:
  /// **'CPU cores'**
  String get infoCores;

  /// No description provided for @infoHeap.
  ///
  /// In en, this message translates to:
  /// **'Free heap'**
  String get infoHeap;

  /// No description provided for @infoSketch.
  ///
  /// In en, this message translates to:
  /// **'Firmware size'**
  String get infoSketch;

  /// No description provided for @infoFree.
  ///
  /// In en, this message translates to:
  /// **'Free app space'**
  String get infoFree;

  /// No description provided for @infoWakes.
  ///
  /// In en, this message translates to:
  /// **'Wake-ups timer / motion / ignition'**
  String get infoWakes;

  /// No description provided for @infoNonet.
  ///
  /// In en, this message translates to:
  /// **'Wake-ups without network'**
  String get infoNonet;

  /// No description provided for @infoSms.
  ///
  /// In en, this message translates to:
  /// **'SMS in / out'**
  String get infoSms;

  /// No description provided for @infoLastNet.
  ///
  /// In en, this message translates to:
  /// **'Last network'**
  String get infoLastNet;

  /// No description provided for @infoLastSms.
  ///
  /// In en, this message translates to:
  /// **'Last SMS'**
  String get infoLastSms;

  /// No description provided for @infoUptime.
  ///
  /// In en, this message translates to:
  /// **'Total awake time'**
  String get infoUptime;

  /// No description provided for @uptimeValue.
  ///
  /// In en, this message translates to:
  /// **'{days} d {hours} h {minutes} min'**
  String uptimeValue(int days, int hours, int minutes);

  /// No description provided for @never.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get never;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min ago'**
  String minutesAgo(int minutes);

  /// No description provided for @logClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get logClear;

  /// No description provided for @logEmpty.
  ///
  /// In en, this message translates to:
  /// **'No log lines yet'**
  String get logEmpty;

  /// No description provided for @otaTitle.
  ///
  /// In en, this message translates to:
  /// **'Firmware update'**
  String get otaTitle;

  /// No description provided for @otaHint.
  ///
  /// In en, this message translates to:
  /// **'Use the plain application image GATE_vX.Y.Z.bin. The merged image for an empty board is rejected. Updates work over Bluetooth only, keep the phone close.'**
  String get otaHint;

  /// No description provided for @otaPick.
  ///
  /// In en, this message translates to:
  /// **'Choose .bin'**
  String get otaPick;

  /// No description provided for @otaFile.
  ///
  /// In en, this message translates to:
  /// **'{name} ({size} kB)'**
  String otaFile(String name, String size);

  /// No description provided for @otaStart.
  ///
  /// In en, this message translates to:
  /// **'Start update'**
  String get otaStart;

  /// No description provided for @otaAbort.
  ///
  /// In en, this message translates to:
  /// **'Abort'**
  String get otaAbort;

  /// No description provided for @otaConfirm.
  ///
  /// In en, this message translates to:
  /// **'Upload {name} to GATE? Keep the phone close and the ignition on until it is done.'**
  String otaConfirm(String name);

  /// No description provided for @otaErrName.
  ///
  /// In en, this message translates to:
  /// **'This looks like a merged, bootloader or partition image. Use the plain application image GATE_vX.Y.Z.bin.'**
  String get otaErrName;

  /// No description provided for @otaErrMagic.
  ///
  /// In en, this message translates to:
  /// **'Not an ESP32 application image (first byte is not 0xE9).'**
  String get otaErrMagic;

  /// No description provided for @otaErrEmpty.
  ///
  /// In en, this message translates to:
  /// **'The file is empty.'**
  String get otaErrEmpty;

  /// No description provided for @otaErrTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The file is too large for GATE.'**
  String get otaErrTooLarge;

  /// No description provided for @otaStarting.
  ///
  /// In en, this message translates to:
  /// **'Preparing the update…'**
  String get otaStarting;

  /// No description provided for @otaSending.
  ///
  /// In en, this message translates to:
  /// **'{percent} % · {sent} of {total} kB · {speed} kB/s · {eta} left'**
  String otaSending(
    String percent,
    String sent,
    String total,
    String speed,
    String eta,
  );

  /// No description provided for @otaVerifying.
  ///
  /// In en, this message translates to:
  /// **'GATE verifies the image…'**
  String get otaVerifying;

  /// No description provided for @otaDone.
  ///
  /// In en, this message translates to:
  /// **'Update done. GATE restarts now, the app reconnects.'**
  String get otaDone;

  /// No description provided for @otaFailed.
  ///
  /// In en, this message translates to:
  /// **'Update failed: {msg}. The old firmware keeps running.'**
  String otaFailed(String msg);

  /// No description provided for @otaAborted.
  ///
  /// In en, this message translates to:
  /// **'Update aborted. The old firmware keeps running.'**
  String get otaAborted;

  /// No description provided for @otaRestartNote.
  ///
  /// In en, this message translates to:
  /// **'GATE restarts after a successful update, the connection drops for a few seconds. The door remote keeps working during the update.'**
  String get otaRestartNote;

  /// No description provided for @tabLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get tabLog;

  /// No description provided for @logFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get logFilterAll;

  /// No description provided for @logFilterErrors.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get logFilterErrors;

  /// No description provided for @logFilterWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get logFilterWarnings;

  /// No description provided for @logFilterSms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get logFilterSms;

  /// No description provided for @logFilterGnss.
  ///
  /// In en, this message translates to:
  /// **'GNSS'**
  String get logFilterGnss;

  /// No description provided for @logFilterBle.
  ///
  /// In en, this message translates to:
  /// **'BLE'**
  String get logFilterBle;

  /// No description provided for @logFilterMotion.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get logFilterMotion;

  /// No description provided for @logPause.
  ///
  /// In en, this message translates to:
  /// **'Pause auto scroll'**
  String get logPause;

  /// No description provided for @logResume.
  ///
  /// In en, this message translates to:
  /// **'Resume auto scroll'**
  String get logResume;

  /// No description provided for @logLineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} lines, live'**
  String logLineCount(int count);

  /// No description provided for @logPausedCount.
  ///
  /// In en, this message translates to:
  /// **'Paused, {count} lines'**
  String logPausedCount(int count);

  /// No description provided for @logCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy all'**
  String get logCopy;

  /// No description provided for @logCopied.
  ///
  /// In en, this message translates to:
  /// **'Log copied to the clipboard'**
  String get logCopied;

  /// No description provided for @logShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get logShare;

  /// No description provided for @logShareSubject.
  ///
  /// In en, this message translates to:
  /// **'GATE log'**
  String get logShareSubject;

  /// No description provided for @logNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No lines for this filter'**
  String get logNoMatch;

  /// Title of the language picker, app local setting
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get languageSystem;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'nl',
    'pl',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'nl':
      return AppLocalizationsNl();
    case 'pl':
      return AppLocalizationsPl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
