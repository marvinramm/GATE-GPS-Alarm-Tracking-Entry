import 'package:flutter_test/flutter_test.dart';
import 'package:gate/app.dart';
import 'package:gate/ble/device_store.dart';
import 'package:gate/ble/gate_ble.dart';
import 'package:gate/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:gate/screens/device_page.dart';
import 'package:gate/screens/log_page.dart';
import 'package:gate/screens/scan_screen.dart';
import 'package:gate/theme.dart';
import 'package:gate/widgets/wake.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

class FakeWake extends ScreenWake {
  bool? on;
  @override
  Future<void> set(bool on) async => this.on = on;
}

Future<FakeGateBle> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefs = const {},
  Locale locale = const Locale('en'),
  FakeGateBle? ble,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  ScanScreen.resetAutoConnect();
  final b = ble ?? FakeGateBle();
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    GateApp(ble: b, store: DeviceStore(), wake: FakeWake(), locale: locale),
  );
  await tester.pumpAndSettle();
  return b;
}

Future<void> connectViaScan(WidgetTester tester, FakeGateBle b) async {
  b.scan.add([
    const ScanHit(id: 'AA:BB', name: 'GATE_A1B2C3D4E5F6', rssi: -60),
  ]);
  await tester.pumpAndSettle();
  await tester.tap(find.text('GATE_A1B2C3D4E5F6'));
  await tester.pumpAndSettle();
  b.pushStatus(statusFrom(statusJson));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('scan lists GATE devices, connect shows live status', (
    tester,
  ) async {
    final b = await pumpApp(tester);
    expect(find.text('Find your GATE'), findsOneWidget);
    expect(
      find.textContaining('only reachable while it is awake'),
      findsOneWidget,
    );
    expect(b.scans, 1);
    await connectViaScan(tester, b);
    expect(b.connects, ['AA:BB']);
    expect(find.text('A1B2C3D4E5F6'), findsOneWidget);
    expect(find.byKey(const Key('speed')), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('IGN ON'), findsOneWidget);
    expect(find.text('NET -85 dBm'), findsOneWidget);
    expect(find.text('GPS fix'), findsOneWidget);
    expect(find.text('ALARM off'), findsOneWidget);
    expect(find.textContaining('12.61', findRichText: true), findsOneWidget);
    expect(find.textContaining('48.13715, 11.57612  HDOP 0.9'), findsOneWidget);
  });

  testWidgets('home shows warning pills, no climate cards', (tester) async {
    final b = await pumpApp(tester);
    await connectViaScan(tester, b);
    b.pushStatus(
      statusFrom(
        statusJson
            .replaceFirst('"cov":"ok"', '"cov":"bad"')
            .replaceFirst('"lowBatt":false', '"lowBatt":true')
            .replaceFirst('"outbox":0', '"outbox":2')
            .replaceFirst('"fix":true', '"fix":false')
            .replaceFirst('"batt":12.61', '"batt":11.5'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Temperature'), findsNothing);
    expect(find.text('Humidity'), findsNothing);
    expect(find.textContaining('Wi-Fi'), findsNothing);
    expect(find.text('Coverage bad'), findsOneWidget);
    expect(find.text('Low battery'), findsOneWidget);
    expect(find.text('2 SMS waiting'), findsOneWidget);
    expect(find.text('Searching for satellites'), findsOneWidget);
    final batt = tester.widget<RichText>(
      find
          .descendant(
            of: find.byKey(const Key('battCard')),
            matching: find.byType(RichText),
          )
          .last,
    );
    Color? valueColor;
    batt.text.visitChildren((span) {
      if (span is TextSpan && span.text == '11.50') {
        valueColor = span.style?.color;
      }
      return true;
    });
    expect(valueColor, GateColors.warn);
    final maps = tester.widget<OutlinedButton>(
      find.byKey(const Key('mapsButton')),
    );
    expect(maps.onPressed, isNull);
  });

  testWidgets('control sends commands, danger ones need confirmation', (
    tester,
  ) async {
    final b = await pumpApp(tester);
    await connectViaScan(tester, b);
    await tester.tap(find.text('Control'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('cmd_GATE')));
    await tester.pumpAndSettle();
    expect(b.commands, ['GATE']);
    expect(find.text('GATE: done GATE'), findsWidgets);

    final reboot = find.byKey(const Key('cmd_REBOOT'));
    await tester.scrollUntilVisible(
      reboot,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The last row can sit right above the navigation bar.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(reboot);
    await tester.pumpAndSettle();
    expect(
      find.text('GATE restarts. The app reconnects afterwards.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(b.commands, ['GATE']);

    await tester.tap(reboot);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmOk')));
    await tester.pumpAndSettle();
    expect(b.commands, ['GATE', 'REBOOT']);
  });

  testWidgets('settings validate and write only changed keys', (tester) async {
    final b = await pumpApp(tester);
    await connectViaScan(tester, b);
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Admin phone number'), findsOneWidget);

    final pin = find.byKey(const Key('set_blepin'));
    await tester.scrollUntilVisible(
      pin,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(pin, '12345');
    await tester.tap(find.byKey(const Key('settingsSave')));
    await tester.pumpAndSettle();
    expect(find.text('Exactly 6 digits'), findsOneWidget);
    expect(b.settingsWrites, isEmpty);
    // Let the floating snack bar go, it covers the save button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.enterText(pin, '654321');
    await tester.tap(find.byKey(const Key('settingsSave')));
    await tester.pumpAndSettle();
    expect(b.settingsWrites, [
      {'blepin': '654321'},
    ]);
    expect(find.textContaining('active after a restart'), findsWidgets);
  });

  testWidgets('lost link shows the reconnect banner', (tester) async {
    final b = await pumpApp(tester);
    await connectViaScan(tester, b);
    b.dropLink();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Connection lost, reconnecting…'), findsOneWidget);
    expect(find.byKey(const Key('speed')), findsOneWidget);
  });

  testWidgets('reconnects to the last device on start', (tester) async {
    final b = await pumpApp(
      tester,
      prefs: {'lastDeviceId': 'CC:DD', 'lastDeviceName': 'GATE_FFEEDDCCBBAA'},
    );
    expect(b.connects, ['CC:DD']);
    expect(find.text('FFEEDDCCBBAA'), findsOneWidget);
  });

  testWidgets('failed pairing shows the auth message', (tester) async {
    final b = FakeGateBle()..connectError = LinkError.auth;
    await pumpApp(tester, ble: b);
    b.scan.add([
      const ScanHit(id: 'AA:BB', name: 'GATE_A1B2C3D4E5F6', rssi: -60),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('GATE_A1B2C3D4E5F6'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Pairing failed. Check the PIN'),
      findsOneWidget,
    );
  });

  testWidgets('language picker switches to French and persists', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Find your GATE'), findsOneWidget);
    await tester.tap(find.byKey(const Key('languageButton')));
    await tester.pumpAndSettle();
    expect(find.text('System default'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('Polski'), findsOneWidget);
    await tester.tap(find.byKey(const Key('language_fr')));
    await tester.pumpAndSettle();
    expect(find.text('Trouver votre GATE'), findsOneWidget);
    final p = await SharedPreferences.getInstance();
    expect(p.getString('appLanguage'), 'fr');

    await tester.tap(find.byKey(const Key('languageButton')));
    await tester.pumpAndSettle();
    expect(find.text('Langue du système'), findsOneWidget);
    await tester.tap(find.byKey(const Key('language_system')));
    await tester.pumpAndSettle();
    expect(find.text('Find your GATE'), findsOneWidget);
    expect(p.getString('appLanguage'), isNull);
  });

  testWidgets('stored language applies on start and in the session', (
    tester,
  ) async {
    final b = await pumpApp(tester, prefs: {'appLanguage': 'pl'});
    expect(find.text('Znajdź swój GATE'), findsOneWidget);
    await connectViaScan(tester, b);
    expect(find.text('Sterowanie'), findsOneWidget);
    expect(find.byKey(const Key('languageButton')), findsOneWidget);
  });

  testWidgets('German locale', (tester) async {
    final b = await pumpApp(tester, locale: const Locale('de'));
    expect(find.text('GATE suchen'), findsOneWidget);
    await connectViaScan(tester, b);
    expect(find.text('Steuerung'), findsOneWidget);
    expect(find.text('ZÜNDUNG'), findsNothing);
    expect(find.text('IGN AN'), findsOneWidget);
  });

  testWidgets('device page: info and OTA file checks', (tester) async {
    final b = FakeGateBle();
    await b.connect('AA:BB', name: 'GATE_A1B2C3D4E5F6');
    ({String name, Uint8List bytes})? next;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildGateTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: DevicePage(
            ble: b,
            online: true,
            active: true,
            picker: () async => next,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A1B2C3D4E5F6'), findsOneWidget);
    expect(find.text('never'), findsOneWidget); // lastSms -1

    next = (
      name: 'GATE_v3.0.0_merged.bin',
      bytes: Uint8List.fromList([0xE9, 1]),
    );
    await tester.ensureVisible(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('otaFileError')), findsOneWidget);

    next = (name: 'GATE_v3.0.0.bin', bytes: Uint8List.fromList([0x00, 1]));
    await tester.ensureVisible(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    expect(find.textContaining('0xE9'), findsOneWidget);

    final img = Uint8List(3000)..[0] = 0xE9;
    next = (name: 'GATE_v3.0.0.bin', bytes: img);
    await tester.ensureVisible(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('otaPick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('otaFileError')), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('otaStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('otaStart')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('otaConfirm')));
    await tester.pumpAndSettle();
    expect(b.otaControl, ['BEGIN 3000', 'END']);
    expect(b.otaChunkSizes, [508, 508, 508, 508, 508, 460]);
    expect(find.textContaining('Update done'), findsWidgets);
    expect(find.byKey(const Key('logList')), findsNothing);
    expect(find.textContaining('192.168'), findsNothing);
  });

  testWidgets('log tab: colours, filters, pause, copy, share, clear', (
    tester,
  ) async {
    final b = await pumpApp(tester);
    await connectViaScan(tester, b);
    for (final l in sampleLog) {
      b.pushLog(l);
    }
    String? clip;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clip = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.tap(find.text('Log'));
    await tester.pumpAndSettle();
    expect(find.text('7 lines, live'), findsOneWidget);
    Finder line(String t) => find.textContaining(t, findRichText: true);
    expect(line('modem does not answer'), findsOneWidget);

    // Error tag is red.
    final rich = tester.widget<RichText>(line('modem does not answer').last);
    Color? tagColor;
    rich.text.visitChildren((sp) {
      if (sp is TextSpan && sp.text == 'ERR  ') tagColor = sp.style?.color;
      return true;
    });
    expect(tagColor, GateColors.bad);

    await tapChip(tester, 'errors');
    await tester.pumpAndSettle();
    expect(find.text('1 lines, live'), findsOneWidget);
    expect(line('registered'), findsNothing);
    await tapChip(tester, 'sms');
    await tester.pumpAndSettle();
    expect(line('SMS sent'), findsOneWidget);
    await tapChip(tester, 'motion');
    await tester.pumpAndSettle();
    expect(line('3 shocks'), findsOneWidget);
    await tapChip(tester, 'all');
    await tester.pumpAndSettle();

    // Paused: new lines do not show up until resumed.
    await tester.tap(find.byKey(const Key('logPause')));
    await tester.pumpAndSettle();
    b.pushLog('00:05:00 INFO late line');
    await tester.pumpAndSettle();
    expect(line('late line'), findsNothing);
    expect(find.text('Paused, 7 lines'), findsOneWidget);
    await tester.tap(find.byKey(const Key('logPause')));
    await tester.pumpAndSettle();
    expect(line('late line'), findsOneWidget);

    await tester.tap(find.byKey(const Key('logCopy')));
    await tester.pumpAndSettle();
    expect(clip, contains('00:00:05 ERR  modem does not answer'));
    expect(clip!.split('\n').length, 8);

    await tester.tap(find.byKey(const Key('logClear')));
    await tester.pumpAndSettle();
    expect(b.log, isEmpty);
    expect(find.text('No log lines yet'), findsOneWidget);
  });

  testWidgets('log page shares the filtered text', (tester) async {
    final b = FakeGateBle();
    for (final l in sampleLog) {
      b.pushLog(l);
    }
    String? text;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildGateTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: LogPage(ble: b, share: (t, s) async => text = t),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapChip(tester, 'warnings');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('logShare')));
    await tester.pumpAndSettle();
    expect(text, '00:00:07 WARN no network');
  });
}

Future<void> tapChip(WidgetTester tester, String name) async {
  final chip = find.byKey(Key('logFilter_$name'));
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

const sampleLog = [
  '00:00:01  OK  ignition came on',
  '00:00:02 BLE  advertising as GATE_A1B2C3D4E5F6',
  '00:00:05 ERR  modem does not answer',
  '00:00:07 WARN no network',
  '00:00:13  OK  registered, CSQ 17',
  '00:00:20 SMS  SMS sent',
  '00:00:41 VIB  3 shocks in 10 s',
];
