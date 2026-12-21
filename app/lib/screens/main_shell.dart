import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ble/device_store.dart';
import '../ble/gate_ble.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/language.dart';
import '../widgets/wake.dart';
import 'control_page.dart';
import 'device_page.dart';
import 'home_page.dart';
import 'log_page.dart';
import 'scan_screen.dart';
import 'settings_page.dart';

/// Connected session: four tabs plus the reconnect banner.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.ble,
    required this.store,
    required this.wake,
  });

  final GateBle ble;
  final DeviceStore store;
  final ScreenWake wake;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _built = <int>{0};
  bool _keepOn = false;

  @override
  void initState() {
    super.initState();
    ScanScreen.resetAutoConnect();
    unawaited(_loadWake());
  }

  Future<void> _loadWake() async {
    final on = await widget.store.keepScreenOn();
    if (!mounted) return;
    setState(() => _keepOn = on);
    await widget.wake.set(on);
  }

  Future<void> _toggleWake() async {
    final on = !_keepOn;
    setState(() => _keepOn = on);
    await widget.wake.set(on);
    await widget.store.setKeepScreenOn(on);
    if (mounted) {
      showMessage(
        context,
        on ? context.l.screenStaysOn : context.l.screenNormal,
      );
    }
  }

  @override
  void dispose() {
    unawaited(widget.wake.set(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return StreamBuilder<LinkState>(
      stream: widget.ble.states,
      initialData: widget.ble.state,
      builder: (context, snap) {
        final s = snap.data ?? widget.ble.state;
        final online = s.isOnline;
        final pages = <Widget>[
          HomePage(ble: widget.ble),
          ControlPage(ble: widget.ble, online: online),
          LogPage(ble: widget.ble),
          SettingsPage(ble: widget.ble, online: online, active: _tab == 3),
          DevicePage(ble: widget.ble, online: online, active: _tab == 4),
        ];
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GATE',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                if (s.serial != null)
                  Text(
                    s.serial!,
                    style: const TextStyle(fontSize: 12, color: GateColors.dim),
                  ),
              ],
            ),
            actions: [
              const LanguageButton(),
              IconButton(
                key: const Key('wakeToggle'),
                tooltip: l.keepScreenOn,
                isSelected: _keepOn,
                icon: const Icon(Icons.wb_sunny_outlined),
                selectedIcon: const Icon(
                  Icons.wb_sunny,
                  color: GateColors.warn,
                ),
                onPressed: _toggleWake,
              ),
              IconButton(
                key: const Key('disconnectButton'),
                tooltip: l.disconnect,
                icon: const Icon(Icons.link_off),
                onPressed: () => widget.ble.disconnect(),
              ),
            ],
          ),
          body: Column(
            children: [
              if (s.phase == LinkPhase.reconnecting)
                Container(
                  key: const Key('reconnectBanner'),
                  width: double.infinity,
                  color: GateColors.warn.withValues(alpha: 0.15),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: GateColors.warn,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.connectionLost,
                          style: const TextStyle(color: GateColors.warn),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: [
                    for (var i = 0; i < pages.length; i++)
                      _built.contains(i) ? pages[i] : const SizedBox.shrink(),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() {
              _tab = i;
              _built.add(i);
            }),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.speed),
                label: l.tabHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.touch_app_outlined),
                label: l.tabControl,
              ),
              NavigationDestination(
                icon: const Icon(Icons.receipt_long_outlined),
                label: l.tabLog,
              ),
              NavigationDestination(
                icon: const Icon(Icons.tune),
                label: l.tabSettings,
              ),
              NavigationDestination(
                icon: const Icon(Icons.memory),
                label: l.tabDevice,
              ),
            ],
          ),
        );
      },
    );
  }
}
