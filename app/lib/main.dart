import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'ble/device_store.dart';
import 'ble/fbp_gate_ble.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = DeviceStore();
  runApp(
    GateApp(
      ble: FbpGateBle(store: store),
      store: store,
    ),
  );
}
