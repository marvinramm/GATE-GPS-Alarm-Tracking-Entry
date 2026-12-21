import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../ble/gate_ble.dart';
import '../ble/models.dart';
import '../ble/protocol.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Buttons for every COMMAND of the protocol.
class ControlPage extends StatefulWidget {
  const ControlPage({super.key, required this.ble, required this.online});

  final GateBle ble;
  final bool online;

  @override
  State<ControlPage> createState() => _ControlPageState();
}

String commandLabel(AppLocalizations l, GateCommand c) => switch (c.text) {
  'GATE' => l.cmdGate,
  'SW2' => l.cmdSw2,
  'GATE AUTO' => l.cmdGateAuto,
  'GATE STOP' => l.cmdGateStop,
  'BUZZER' => l.cmdBuzzer,
  'GPS ON' => l.cmdGpsOn,
  'GPS OFF' => l.cmdGpsOff,
  'LOCATE' => l.cmdLocate,
  'ALARM ON' => l.cmdAlarmOn,
  'ALARM OFF' => l.cmdAlarmOff,
  'MODEM ON' => l.cmdModemOn,
  'BALANCE' => l.cmdBalance,
  'TESTSMS' => l.cmdTestSms,
  'WIFI ON' => l.cmdWifiOn,
  'WIFI OFF' => l.cmdWifiOff,
  'LOWBATT RESET' => l.cmdLowBattReset,
  'COVERAGE RESET' => l.cmdCoverageReset,
  'BLE FORGET' => l.cmdBleForget,
  'SLEEP' => l.cmdSleep,
  'REBOOT' => l.cmdReboot,
  'FACTORY' => l.cmdFactory,
  _ => c.text,
};

String? confirmText(AppLocalizations l, GateCommand c) => switch (c.text) {
  'BLE FORGET' => l.confirmBleForget,
  'SLEEP' => l.confirmSleep,
  'REBOOT' => l.confirmReboot,
  'FACTORY' => l.confirmFactory,
  _ => null,
};

class _ControlPageState extends State<ControlPage> {
  GateCommand? _running;
  GateResponse? _last;
  String? _error;

  Future<void> _run(GateCommand c) async {
    final l = context.l;
    if (c.danger) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: GateColors.card,
          title: Text(commandLabel(l, c)),
          content: Text(confirmText(l, c) ?? l.confirmGeneric),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              key: const Key('confirmOk'),
              style: FilledButton.styleFrom(backgroundColor: GateColors.bad),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.confirmOk),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _running = c;
      _error = null;
    });
    try {
      final r = await widget.ble.sendCommand(c.text);
      if (!mounted) return;
      setState(() => _last = r);
      final text = r.isBusy
          ? l.deviceBusy
          : '${r.cmd.isEmpty ? c.text : r.cmd}: ${r.msg}';
      showMessage(context, text, error: !r.ok);
    } on TimeoutException {
      if (!mounted) return;
      setState(() => _error = l.errNoAnswer(c.text));
      showMessage(context, _error!, error: true);
    } on GateBleException catch (e) {
      if (!mounted) return;
      setState(() => _error = '${c.text}: ${linkErrorText(context, e.error)}');
      showMessage(context, _error!, error: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '${c.text}: $e');
      showMessage(context, _error!, error: true);
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final enabled = widget.online && _running == null;
    Widget btn(GateCommand c) => _CommandButton(
      command: c,
      label: commandLabel(l, c),
      running: _running == c,
      onPressed: enabled ? () => _run(c) : null,
    );
    Widget row(List<GateCommand> cs) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          for (var i = 0; i < cs.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: btn(cs[i])),
          ],
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _StatusLine(
          running: _running,
          last: _last,
          error: _error,
          ble: widget.ble,
        ),
        SectionTitle(l.sectionDoor),
        row([GateCommand.gate, GateCommand.sw2]),
        row([GateCommand.gateAuto, GateCommand.gateStop]),
        SectionTitle(l.sectionAlarm),
        row([GateCommand.alarmOn, GateCommand.alarmOff]),
        row([GateCommand.buzzer]),
        SectionTitle(l.sectionGnss),
        row([GateCommand.gpsOn, GateCommand.gpsOff]),
        row([GateCommand.locate]),
        SectionTitle(l.sectionModem),
        row([GateCommand.modemOn, GateCommand.balance]),
        row([GateCommand.testSms]),
        Text(
          l.modemHint,
          style: const TextStyle(color: GateColors.dim, fontSize: 12),
        ),
        SectionTitle(l.sectionWifi),
        row([GateCommand.wifiOn, GateCommand.wifiOff]),
        SectionTitle(l.sectionMaintenance),
        row([GateCommand.lowBattReset, GateCommand.coverageReset]),
        SectionTitle(l.sectionDanger, color: GateColors.bad),
        row([GateCommand.bleForget, GateCommand.sleep]),
        row([GateCommand.reboot, GateCommand.factory]),
      ],
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.running,
    required this.last,
    required this.error,
    required this.ble,
  });

  final GateCommand? running;
  final GateResponse? last;
  final String? error;
  final GateBle ble;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return StreamBuilder<GateStatus>(
      stream: ble.status,
      initialData: ble.lastStatus,
      builder: (context, snap) {
        final busy = snap.data?.busy ?? false;
        Widget content;
        if (running != null) {
          content = Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(l.commandRunning(running!.text))),
            ],
          );
        } else if (error != null) {
          content = Text(error!, style: const TextStyle(color: GateColors.bad));
        } else if (last != null) {
          content = Text(
            '${last!.cmd}: ${last!.msg}',
            style: TextStyle(color: last!.ok ? GateColors.ok : GateColors.bad),
          );
        } else {
          content = Text(
            l.controlIdle,
            style: const TextStyle(color: GateColors.dim),
          );
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KeyedSubtree(key: const Key('controlStatus'), child: content),
                if (busy) ...[
                  const SizedBox(height: 6),
                  Text(
                    l.deviceBusy,
                    style: const TextStyle(
                      color: GateColors.accent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CommandButton extends StatelessWidget {
  const _CommandButton({
    required this.command,
    required this.label,
    required this.running,
    required this.onPressed,
  });

  final GateCommand command;
  final String label;
  final bool running;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = command.danger ? GateColors.bad : GateColors.accent;
    return OutlinedButton(
      key: Key('cmd_${command.text}'),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(
          color: onPressed == null
              ? GateColors.line
              : color.withValues(alpha: 0.6),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onPressed,
      child: Column(
        children: [
          if (running)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Text(label, textAlign: TextAlign.center),
          const SizedBox(height: 2),
          Text(
            command.text,
            style: const TextStyle(
              fontSize: 10,
              color: GateColors.dim,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}
