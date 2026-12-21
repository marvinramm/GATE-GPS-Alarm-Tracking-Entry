import 'package:flutter_test/flutter_test.dart';
import 'package:gate/ble/gate_ble.dart';
import 'package:gate/demo/demo_gate_ble.dart';

void main() {
  test('demo device scans, connects and answers commands', () async {
    final b = DemoGateBle();
    final hits = b.scanResults.first;
    await b.startScan(timeout: const Duration(seconds: 2));
    expect((await hits).single.name, 'GATE_A1B2C3D4E5F6');
    await b.connect(DemoGateBle.deviceId, name: DemoGateBle.deviceName);
    expect(b.state.phase, LinkPhase.connected);
    expect(b.lastStatus!.sats, 11);
    expect(b.lastStatus!.lat, DemoGateBle.lat);
    expect(b.log.length, greaterThanOrEqualTo(25));
    expect(b.lastStatus!.fw, '3.1.0');
    final r = await b.sendCommand('ALARM ON');
    expect(r.ok, isTrue);
    expect(b.lastStatus!.alarm, isTrue);
    final s = await b.writeSettings({'entry': 200});
    expect(s.msg, 'saved');
    expect((await b.readSettings())['entry'], 200);
    expect((await b.readInfo()).serial, 'A1B2C3D4E5F6');
    await b.disconnect();
    b.dispose();
  });
}
