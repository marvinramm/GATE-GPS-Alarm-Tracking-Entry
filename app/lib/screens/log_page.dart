import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../ble/gate_ble.dart';
import '../ble/log_entry.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Shares text. Replaceable for tests.
typedef TextSharer = Future<void> Function(String text, String subject);

Future<void> shareText(String text, String subject) async {
  await SharePlus.instance.share(ShareParams(text: text, subject: subject));
}

Color logLevelColor(LogLevel l) => switch (l) {
  LogLevel.error => GateColors.bad,
  LogLevel.warn => GateColors.warn,
  LogLevel.ok => GateColors.ok,
  LogLevel.info || LogLevel.other => GateColors.dim,
  _ => GateColors.accent,
};

String logFilterLabel(AppLocalizations l, LogFilter f) => switch (f) {
  LogFilter.all => l.logFilterAll,
  LogFilter.errors => l.logFilterErrors,
  LogFilter.warnings => l.logFilterWarnings,
  LogFilter.sms => l.logFilterSms,
  LogFilter.gnss => l.logFilterGnss,
  LogFilter.ble => l.logFilterBle,
  LogFilter.motion => l.logFilterMotion,
};

/// Live LOG of GATE: filter, auto scroll with pause, copy, share, clear.
class LogPage extends StatefulWidget {
  const LogPage({super.key, required this.ble, this.share = shareText});

  final GateBle ble;
  final TextSharer share;

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  final _scroll = ScrollController();
  StreamSubscription<void>? _sub;
  LogFilter _filter = LogFilter.all;
  bool _paused = false;

  /// Lines shown while paused, so the list does not move.
  List<String>? _frozen;

  @override
  void initState() {
    super.initState();
    _sub = widget.ble.logChanged.listen((_) {
      if (!mounted || _paused) return;
      setState(() {});
      _scrollToEnd();
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  List<String> get _lines => _frozen ?? widget.ble.log;

  void _togglePause() {
    setState(() {
      _paused = !_paused;
      _frozen = _paused ? widget.ble.log : null;
    });
    if (!_paused) _scrollToEnd();
  }

  String _visibleText() =>
      filterLog(_lines, _filter).map((e) => e.raw).join('\n');

  Future<void> _copy() async {
    final l = context.l;
    await Clipboard.setData(ClipboardData(text: _visibleText()));
    if (mounted) showMessage(context, l.logCopied);
  }

  Future<void> _share() async {
    final text = _visibleText();
    if (text.isEmpty) return;
    try {
      await widget.share(text, context.l.logShareSubject);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    }
  }

  void _clear() {
    widget.ble.clearLog();
    setState(() {
      if (_paused) _frozen = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final entries = filterLog(_lines, _filter);
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: SingleChildScrollView(
            key: const Key('logFilters'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                for (final f in LogFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('logFilter_${f.name}'),
                      label: Text(logFilterLabel(l, f)),
                      selected: _filter == f,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setState(() => _filter = f);
                        _scrollToEnd();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              IconButton(
                key: const Key('logPause'),
                tooltip: _paused ? l.logResume : l.logPause,
                icon: Icon(
                  _paused ? Icons.play_arrow : Icons.pause,
                  color: _paused ? GateColors.warn : null,
                ),
                onPressed: _togglePause,
              ),
              Expanded(
                child: Text(
                  _paused
                      ? l.logPausedCount(entries.length)
                      : l.logLineCount(entries.length),
                  style: TextStyle(
                    color: _paused ? GateColors.warn : GateColors.dim,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                key: const Key('logCopy'),
                tooltip: l.logCopy,
                icon: const Icon(Icons.copy_all_outlined),
                onPressed: entries.isEmpty ? null : _copy,
              ),
              IconButton(
                key: const Key('logShare'),
                tooltip: l.logShare,
                icon: const Icon(Icons.share_outlined),
                onPressed: entries.isEmpty ? null : _share,
              ),
              IconButton(
                key: const Key('logClear'),
                tooltip: l.logClear,
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: _clear,
              ),
            ],
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            decoration: BoxDecoration(
              color: const Color(0xFF010409),
              border: Border.all(color: GateColors.line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: entries.isEmpty
                ? Center(
                    child: Text(
                      _filter == LogFilter.all ? l.logEmpty : l.logNoMatch,
                      style: const TextStyle(color: GateColors.dim),
                    ),
                  )
                : SelectionArea(
                    child: ListView.builder(
                      key: const Key('logList'),
                      controller: _scroll,
                      padding: const EdgeInsets.all(8),
                      itemCount: entries.length,
                      itemBuilder: (context, i) => _LogLine(entries[i]),
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _LogLine extends StatelessWidget {
  const _LogLine(this.e);

  final LogEntry e;

  static const _mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 11.5,
    height: 1.4,
    color: GateColors.fg,
  );

  @override
  Widget build(BuildContext context) {
    final c = logLevelColor(e.level);
    return Text.rich(
      TextSpan(
        style: _mono,
        children: [
          if (e.time.isNotEmpty)
            TextSpan(
              text: '${e.time} ',
              style: const TextStyle(color: GateColors.dim),
            ),
          if (e.level != LogLevel.other)
            TextSpan(
              text: '${e.tag} ',
              style: TextStyle(color: c, fontWeight: FontWeight.w700),
            ),
          TextSpan(
            text: e.message,
            style: TextStyle(
              color: switch (e.level) {
                LogLevel.error => GateColors.bad,
                LogLevel.warn => GateColors.warn,
                _ => GateColors.fg,
              },
            ),
          ),
        ],
      ),
    );
  }
}
