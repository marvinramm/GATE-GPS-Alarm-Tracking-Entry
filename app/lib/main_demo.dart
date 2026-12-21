import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'ble/device_store.dart';
import 'demo/demo_gate_ble.dart';

/// Demo build with sample data and no Bluetooth:
/// `flutter run -t lib/main_demo.dart`.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(GateApp(ble: DemoGateBle(), store: DeviceStore(), autoConnect: false));
}
