import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../ble/gate_ble.dart';
import '../ble/models.dart';
import '../ble/ota.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Picks a firmware file. Replaceable for tests.
typedef FirmwarePicker = Future<({String name, Uint8List bytes})?> Function();

Future<({String name, Uint8List bytes})?> pickFirmwareFile() async {
  final files = await FilePicker.pickFiles(type: FileType.any);
  if (files.isEmpty) return null;
  final f = files.first;
  return (name: f.name, bytes: await f.readAsBytes());
}

/// INFO, live LOG and the firmware update.
class DevicePage extends StatefulWidget {
  const DevicePage({
    super.key,
    required this.ble,
    required this.online,
    required this.active,
    this.picker = pickFirmwareFile,
  });

  final GateBle ble;
  final bool online;
  final bool active;
  final FirmwarePicker picker;

  @override
  State<DevicePage> createState() => _DevicePageState();
}

class _DevicePageState extends State<DevicePage> {
  GateInfo? _info;
  String? _infoError;
  bool _infoLoading = false;

  ({String name, Uint8List bytes})? _file;
  String? _fileError;
  OtaUpdater? _ota;
  OtaProgress? _progress;
  StreamSubscription<OtaProgress>? _otaSub;

  @override
  void initState() {
    super.initState();
    if (widget.online) unawaited(_loadInfo());
  }

  @override
  void didUpdateWidget(DevicePage old) {
    super.didUpdateWidget(old);
    if (widget.online &&
        ((widget.active && !old.active) || !old.online) &&
        !_infoLoading &&
        !(_progress?.running ?? false)) {
      unawaited(_loadInfo());
    }
  }

  @override
  void dispose() {
    _ota?.abort();
    _otaSub?.cancel();
    _ota?.dispose();
    super.dispose();
  }

  Future<void> _loadInfo() async {
    setState(() {
      _infoLoading = true;
      _infoError = null;
    });
    try {
      final i = await widget.ble.readInfo();
      if (mounted) setState(() => _info = i);
    } on GateBleException catch (e) {
      if (mounted) setState(() => _infoError = linkErrorText(context, e.error));
    } catch (e) {
      if (mounted) setState(() => _infoError = '$e');
    } finally {
      if (mounted) setState(() => _infoLoading = false);
    }
  }

  String _fileErrorText(AppLocalizations l, OtaFileError e) => switch (e) {
    OtaFileError.empty => l.otaErrEmpty,
    OtaFileError.mergedImage => l.otaErrName,
    OtaFileError.notAppImage => l.otaErrMagic,
    OtaFileError.tooLarge => l.otaErrTooLarge,
  };

  Future<void> _pick() async {
    final l = context.l;
    try {
      final f = await widget.picker();
      if (f == null || !mounted) return;
      final err = OtaUpdater.checkFile(f.name, f.bytes);
      setState(() {
        _progress = null;
        if (err != null) {
          _file = null;
          _fileError = _fileErrorText(l, err);
        } else {
          _file = f;
          _fileError = null;
        }
      });
    } catch (e) {
      if (mounted) setState(() => _fileError = '$e');
    }
  }

  Future<void> _startOta() async {
    final l = context.l;
    final f = _file;
    if (f == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: GateColors.card,
        title: Text(l.otaTitle),
        content: Text(l.otaConfirm(f.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            key: const Key('otaConfirm'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.otaStart),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final ota = OtaUpdater(widget.ble);
    _otaSub?.cancel();
    _ota?.dispose();
    _ota = ota;
    _otaSub = ota.progress.listen((p) {
      if (mounted) setState(() => _progress = p);
    });
    setState(() => _progress = const OtaProgress(OtaPhase.starting));
    final result = await ota.run(f.bytes);
    if (!mounted) return;
    setState(() => _progress = result);
    if (result.phase == OtaPhase.done) {
      showMessage(context, l.otaDone);
    } else if (result.phase == OtaPhase.failed) {
      showMessage(context, l.otaFailed(result.message ?? '?'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Row(
          children: [
            Expanded(child: SectionTitle(l.infoTitle)),
            IconButton(
              tooltip: l.reload,
              onPressed: widget.online && !_infoLoading ? _loadInfo : null,
              icon: const Icon(Icons.refresh, size: 20),
            ),
          ],
        ),
        _infoCard(l),
        SectionTitle(l.otaTitle),
        _otaCard(l),
        Row(
          children: [
            Expanded(child: SectionTitle(l.logTitle)),
            TextButton.icon(
              key: const Key('logClear'),
              onPressed: widget.ble.clearLog,
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: Text(l.logClear),
            ),
          ],
        ),
        SizedBox(height: 360, child: LogView(ble: widget.ble)),
      ],
    );
  }

  Widget _infoCard(AppLocalizations l) {
    final i = _info;
    if (i == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: _infoLoading
              ? const Center(child: CircularProgressIndicator())
              : Text(
                  _infoError ?? l.waitingForData,
                  style: TextStyle(
                    color: _infoError != null ? GateColors.bad : GateColors.dim,
                  ),
                ),
        ),
      );
    }
    String ago(int m) => m < 0 ? l.never : l.minutesAgo(m);
    final rows = <(String, String)>[
      (l.infoSerial, i.serial),
      (l.infoFw, i.fw),
      (l.infoBuild, i.build),
      (l.infoHw, i.hw),
      (l.infoCores, '${i.cores}'),
      (l.infoHeap, '${i.heapKb} kB'),
      (l.infoSketch, '${i.sketchKb} kB'),
      (l.infoFree, '${i.freeKb} kB'),
      (l.infoSht31, i.sht31 ? l.yes : l.no),
      (l.infoWakes, '${i.wkTimer} / ${i.wkMotion} / ${i.wkIgn}'),
      (l.infoNonet, '${i.nonet}'),
      (l.infoSms, '${i.smsIn} / ${i.smsOut}'),
      (l.infoLastNet, ago(i.lastNet)),
      (l.infoLastSms, ago(i.lastSms)),
      (
        l.infoUptime,
        l.uptimeValue(i.uptime ~/ 1440, (i.uptime % 1440) ~/ 60, i.uptime % 60),
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Column(
          children: [
            for (final (k, v) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        k,
                        style: const TextStyle(color: GateColors.dim),
                      ),
                    ),
                    Flexible(child: Text(v, textAlign: TextAlign.end)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _otaCard(AppLocalizations l) {
    final p = _progress;
    final running = p?.running ?? false;
    final f = _file;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.otaHint, style: const TextStyle(color: GateColors.dim)),
            const SizedBox(height: 6),
            Text(
              l.otaWifiHint,
              style: const TextStyle(color: GateColors.dim, fontSize: 12),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('otaPick'),
                  onPressed: running ? null : _pick,
                  icon: const Icon(Icons.file_open_outlined),
                  label: Text(l.otaPick),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    f == null
                        ? ''
                        : l.otaFile(
                            f.name,
                            (f.bytes.length / 1024).toStringAsFixed(0),
                          ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (_fileError != null) ...[
              const SizedBox(height: 8),
              Text(
                _fileError!,
                key: const Key('otaFileError'),
                style: const TextStyle(color: GateColors.bad),
              ),
            ],
            if (p != null) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: p.phase == OtaPhase.starting ? null : p.fraction,
                minHeight: 6,
                color: switch (p.phase) {
                  OtaPhase.failed || OtaPhase.aborted => GateColors.bad,
                  OtaPhase.done => GateColors.ok,
                  _ => GateColors.accent,
                },
                backgroundColor: GateColors.line,
              ),
              const SizedBox(height: 8),
              Text(_progressText(l, p), key: const Key('otaStatus')),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (running)
                  OutlinedButton(
                    key: const Key('otaAbort'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: GateColors.bad,
                    ),
                    onPressed: () => _ota?.abort(),
                    child: Text(l.otaAbort),
                  )
                else
                  FilledButton.icon(
                    key: const Key('otaStart'),
                    onPressed: f != null && widget.online ? _startOta : null,
                    icon: const Icon(Icons.system_update_alt),
                    label: Text(l.otaStart),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l.otaRestartNote,
              style: const TextStyle(color: GateColors.dim, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  String _progressText(AppLocalizations l, OtaProgress p) {
    switch (p.phase) {
      case OtaPhase.idle:
      case OtaPhase.starting:
        return l.otaStarting;
      case OtaPhase.sending:
        final eta = p.eta;
        final etaText = eta == null
            ? '--'
            : '${eta.inMinutes}:${(eta.inSeconds % 60).toString().padLeft(2, '0')}';
        return l.otaSending(
          (p.fraction * 100).toStringAsFixed(0),
          (p.sent / 1024).toStringAsFixed(0),
          (p.total / 1024).toStringAsFixed(0),
          (p.bytesPerSecond / 1024).toStringAsFixed(1),
          etaText,
        );
      case OtaPhase.verifying:
        return l.otaVerifying;
      case OtaPhase.done:
        return l.otaDone;
      case OtaPhase.failed:
        return l.otaFailed(p.message ?? '?');
      case OtaPhase.aborted:
        return l.otaAborted;
    }
  }
}

/// Scrolling monospace log, follows new lines while at the bottom.
class LogView extends StatefulWidget {
  const LogView({super.key, required this.ble});

  final GateBle ble;

  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  final _scroll = ScrollController();
  StreamSubscription<void>? _sub;
  bool _follow = true;

  @override
  void initState() {
    super.initState();
    _sub = widget.ble.logChanged.listen((_) {
      if (!mounted) return;
      setState(() {});
      if (_follow) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scroll.hasClients) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      }
    });
    _scroll.addListener(() {
      final p = _scroll.position;
      _follow = p.pixels >= p.maxScrollExtent - 24;
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.ble.log;
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF010409),
        border: Border.all(color: GateColors.line),
        borderRadius: BorderRadius.circular(10),
      ),
      child: lines.isEmpty
          ? Center(
              child: Text(
                context.l.logEmpty,
                style: const TextStyle(color: GateColors.dim),
              ),
            )
          : ListView.builder(
              key: const Key('logList'),
              controller: _scroll,
              padding: const EdgeInsets.all(8),
              itemCount: lines.length,
              itemBuilder: (context, i) => Text(
                lines[i],
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  height: 1.35,
                  color: GateColors.fg,
                ),
              ),
            ),
    );
  }
}
