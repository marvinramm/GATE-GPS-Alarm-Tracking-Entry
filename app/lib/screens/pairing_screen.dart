import 'package:material_ui/material_ui.dart';

import '../ble/gate_ble.dart';
import '../ble/protocol.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Shown while connecting and bonding. Android shows its own passkey dialog.
class PairingScreen extends StatelessWidget {
  const PairingScreen({super.key, required this.ble, required this.state});

  final GateBle ble;
  final LinkState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final name = state.name ?? state.deviceId ?? 'GATE';
    final pairing = state.phase == LinkPhase.pairing;
    return Scaffold(
      appBar: AppBar(title: Text(l.pairingTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 24),
          Text(
            pairing ? l.pairingWith(name) : l.connectingTo(name),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pin, color: GateColors.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.pairingHint(gateDefaultPin),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.pairingDialogNote,
                    style: const TextStyle(color: GateColors.dim),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: OutlinedButton(
              onPressed: () => ble.disconnect(),
              child: Text(l.cancel),
            ),
          ),
        ],
      ),
    );
  }
}
