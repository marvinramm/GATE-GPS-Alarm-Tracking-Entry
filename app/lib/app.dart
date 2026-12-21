import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

import 'ble/device_store.dart';
import 'ble/gate_ble.dart';
import 'l10n/app_localizations.dart';
import 'screens/main_shell.dart';
import 'screens/pairing_screen.dart';
import 'screens/scan_screen.dart';
import 'theme.dart';
import 'widgets/wake.dart';

class GateApp extends StatelessWidget {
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

  /// Fixed locale for tests, null follows the device.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GATE',
      debugShowCheckedModeBanner: false,
      theme: buildGateTheme(),
      darkTheme: buildGateTheme(),
      themeMode: ThemeMode.dark,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: RootPage(
        ble: ble,
        store: store,
        wake: wake,
        autoConnect: autoConnect,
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
