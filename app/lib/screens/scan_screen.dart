import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ble/device_store.dart';
import '../ble/gate_ble.dart';
import '../ble/protocol.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/language.dart';

/// Lists GATE devices nearby and connects. Reconnects to the last device as
/// soon as it shows up in the scan.
class ScanScreen extends StatefulWidget {
  const ScanScreen({
    super.key,
    required this.ble,
    required this.store,
    required this.state,
  });

  final GateBle ble;
  final DeviceStore store;

  /// Link state, carries the error of the last attempt.
  final LinkState state;

  /// Automatic connects since the last successful connection. Limits the
  /// retries when GATE is visible but does not accept the connection.
  static int autoAttempts = 0;
  static const maxAutoAttempts = 3;

  static void resetAutoConnect() => autoAttempts = 0;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  ({String id, String name})? _last;
  LinkError? _scanError;
  String? _scanDetail;
  bool _autoTried = false;
  StreamSubscription<List<ScanHit>>? _sub;

  @override
  void initState() {
    super.initState();
    // No automatic retry after a failed pairing (the user has to act) and
    // only a few after other errors, otherwise the app would loop.
    _autoTried =
        widget.state.error == LinkError.auth ||
        ScanScreen.autoAttempts >= ScanScreen.maxAutoAttempts;
    _sub = widget.ble.scanResults.listen(_onHits);
    unawaited(_init());
  }

  Future<void> _init() async {
    final last = await widget.store.last();
    if (!mounted) return;
    setState(() => _last = last);
    await _scan();
  }

  void _onHits(List<ScanHit> hits) {
    final last = _last;
    if (_autoTried || last == null) return;
    final hit = hits.where((h) => h.id == last.id).firstOrNull;
    if (hit != null) {
      _autoTried = true;
      ScanScreen.autoAttempts++;
      unawaited(_connect(hit.id, hit.name));
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    unawaited(widget.ble.stopScan().catchError((_) {}));
    super.dispose();
  }

  Future<void> _scan() async {
    setState(() {
      _scanError = null;
      _scanDetail = null;
    });
    try {
      await widget.ble.startScan();
    } on GateBleException catch (e) {
      if (mounted) {
        setState(() {
          _scanError = e.error;
          _scanDetail = e.detail;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _scanError = LinkError.failed;
          _scanDetail = '$e';
        });
      }
    }
  }

  Future<void> _connect(String id, String name) async {
    try {
      await widget.ble.connect(id, name: name.isEmpty ? null : name);
    } catch (_) {
      // RootPage rebuilds this screen with the error.
    }
  }

  Future<void> _forget() async {
    await widget.store.forget();
    if (mounted) setState(() => _last = null);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final err = _scanError ?? widget.state.error;
    final detail = _scanError != null ? _scanDetail : widget.state.detail;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.scanTitle),
        actions: [
          StreamBuilder<bool>(
            stream: widget.ble.isScanning,
            initialData: false,
            builder: (context, snap) => snap.data == true
                ? IconButton(
                    tooltip: l.scanStop,
                    icon: const Icon(Icons.stop),
                    onPressed: () => widget.ble.stopScan(),
                  )
                : IconButton(
                    key: const Key('scanButton'),
                    tooltip: l.scanStart,
                    icon: const Icon(Icons.refresh),
                    onPressed: _scan,
                  ),
          ),
          const LanguageButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: GateColors.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l.scanHint)),
                ],
              ),
            ),
          ),
          if (err != null) ...[
            const SizedBox(height: 12),
            _ErrorCard(text: linkErrorText(context, err), detail: detail),
          ],
          if (_last != null) ...[
            SectionTitle(l.lastDevice),
            Card(
              child: ListTile(
                leading: const Icon(Icons.history, color: GateColors.dim),
                title: Text(_last!.name.isEmpty ? _last!.id : _last!.name),
                subtitle: Text(_last!.id),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l.forgetDevice,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: _forget,
                    ),
                    FilledButton(
                      onPressed: () => _connect(_last!.id, _last!.name),
                      child: Text(l.connect),
                    ),
                  ],
                ),
              ),
            ),
          ],
          SectionTitle(l.nearby),
          StreamBuilder<List<ScanHit>>(
            stream: widget.ble.scanResults,
            initialData: const [],
            builder: (context, snap) {
              final hits = snap.data ?? const [];
              if (hits.isEmpty) {
                return StreamBuilder<bool>(
                  stream: widget.ble.isScanning,
                  initialData: false,
                  builder: (context, s) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Column(
                      children: [
                        if (s.data == true) ...[
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(
                            l.scanning,
                            style: const TextStyle(color: GateColors.dim),
                          ),
                        ] else ...[
                          Text(
                            l.scanEmpty,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: GateColors.dim),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed: _scan,
                            icon: const Icon(Icons.bluetooth_searching),
                            label: Text(l.scanStart),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final h in hits)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          key: Key('hit_${h.id}'),
                          leading: _RssiIcon(rssi: h.rssi),
                          title: Text(h.name),
                          subtitle: Text(
                            '${l.serialLabel(h.serial)} · ${h.rssi} dBm',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _connect(h.id, h.name),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            l.scanFilterNote(gateNamePrefix),
            style: const TextStyle(color: GateColors.dim, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _RssiIcon extends StatelessWidget {
  const _RssiIcon({required this.rssi});

  final int rssi;

  @override
  Widget build(BuildContext context) {
    final color = rssi >= -70
        ? GateColors.ok
        : (rssi >= -85 ? GateColors.warn : GateColors.bad);
    return Icon(Icons.bluetooth, color: color);
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.text, this.detail});

  final String text;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: GateColors.bad),
        borderRadius: BorderRadius.circular(12),
        color: GateColors.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: const TextStyle(color: GateColors.bad)),
          if (detail != null && detail!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              detail!,
              style: const TextStyle(color: GateColors.dim, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
