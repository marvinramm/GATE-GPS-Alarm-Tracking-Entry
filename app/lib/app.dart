import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'ble/device_store.dart';
import 'ble/gate_ble.dart';
import 'l10n/app_localizations.dart';
import 'screens/main_shell.dart';
import 'screens/pairing_screen.dart';
import 'screens/scan_screen.dart';
import 'theme.dart';
import 'widgets/language.dart';
import 'widgets/wake.dart';

class GateApp extends StatefulWidget {
  const GateApp({
    super.key,
    required this.ble,
    required this.store,
    this.wake = const ScreenWake(),
    this.autoConnect = true,
    this.locale,
  });

  final GateBle ble;
  final DeviceStore store;
  final ScreenWake wake;

  /// Reconnect to the last device on start.
  final bool autoConnect;

  /// Fixed locale for tests, null follows the device. A language picked in
  /// the app wins over it.
  final Locale? locale;

  @override
  State<GateApp> createState() => _GateAppState();
}

class _GateAppState extends State<GateApp> {
  late final LanguageController _language = LanguageController(widget.store);

  @override
  void initState() {
    super.initState();
    unawaited(_language.load());
  }

  @override
  void dispose() {
    _language.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LanguageScope(
      controller: _language,
      child: ValueListenableBuilder<String?>(
        valueListenable: _language,
        builder: (context, code, _) => MaterialApp(
          title: 'GATE',
          debugShowCheckedModeBanner: false,
          theme: buildGateTheme(),
          darkTheme: buildGateTheme(),
          themeMode: ThemeMode.dark,
          locale: code != null ? Locale(code) : widget.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: RootPage(
            ble: widget.ble,
            store: widget.store,
            wake: widget.wake,
            autoConnect: widget.autoConnect,
          ),
        ),
      ),
    );
  }
}

/// Switches between scan, pairing and the connected pages.
class RootPage extends StatefulWidget {
  const RootPage({
    super.key,
    required this.ble,
    required this.store,
    required this.wake,
    required this.autoConnect,
  });

  final GateBle ble;
  final DeviceStore store;
  final ScreenWake wake;
  final bool autoConnect;

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  /// Scan page only starts scanning after the start-up reconnect is done.
  bool _startupDone = false;

  @override
  void initState() {
    super.initState();
    unawaited(_startup());
  }

  Future<void> _startup() async {
    if (widget.autoConnect) {
      final last = await widget.store.last();
      if (last != null && mounted) {
        try {
          await widget.ble.connect(
            last.id,
            name: last.name.isEmpty ? null : last.name,
          );
        } catch (_) {
          // The scan page shows the error and keeps looking for it.
        }
      }
    }
    if (mounted) setState(() => _startupDone = true);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LinkState>(
      stream: widget.ble.states,
      initialData: widget.ble.state,
      builder: (context, snap) {
        final s = snap.data ?? LinkState.idle;
        if (s.hasSession) {
          return MainShell(
            ble: widget.ble,
            store: widget.store,
            wake: widget.wake,
          );
        }
        if (s.phase == LinkPhase.connecting || s.phase == LinkPhase.pairing) {
          return PairingScreen(ble: widget.ble, state: s);
        }
        if (!_startupDone) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return ScanScreen(ble: widget.ble, store: widget.store, state: s);
      },
    );
  }
}
