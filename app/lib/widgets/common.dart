import 'package:material_ui/material_ui.dart';

import '../ble/gate_ble.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';

extension L10nX on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
}

/// Bordered pill like the web interface.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color});

  final String text;

  /// Null = dim (inactive).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? GateColors.dim;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        border: Border.all(color: color ?? GateColors.line),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: c, letterSpacing: 0.3),
      ),
    );
  }
}

/// Card with a small dim label and content.
class LabeledCard extends StatelessWidget {
  const LabeledCard({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: GateColors.dim, fontSize: 12),
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      ),
    );
  }
}

/// Section title in lists.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color ?? GateColors.dim,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Localized text for a link error.
String linkErrorText(BuildContext context, LinkError e) {
  final l = context.l;
  return switch (e) {
    LinkError.bluetoothOff => l.errBluetoothOff,
    LinkError.unsupported => l.errUnsupported,
    LinkError.permission => l.errPermission,
    LinkError.timeout => l.errTimeout,
    LinkError.auth => l.errAuth,
    LinkError.notGate => l.errNotGate,
    LinkError.failed => l.errFailed,
  };
}

/// Shows a message, replacing the current one.
void showMessage(BuildContext context, String text, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(
        text,
        style: TextStyle(color: error ? GateColors.bad : GateColors.fg),
      ),
    ),
  );
}
