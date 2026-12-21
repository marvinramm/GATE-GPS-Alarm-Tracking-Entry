import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gate/ble/gate_ble.dart';
import 'package:gate/ble/models.dart';

import 'fakes.dart';

void main() {
  test('sendCommand waits for the matching RESPONSE', () async {
    final b = FakeGateBle(autoRespond: false);
    final f = b.sendCommand('GATE');
    await Future<void>.delayed(Duration.zero);
    expect(b.commands, ['GATE']);
    b.pushResponse(const GateResponse(cmd: 'SW2', ok: true, msg: 'other'));
    b.pushResponse(
      const GateResponse(cmd: 'GATE', ok: true, msg: 'door pulse sent'),
    );
    final r = await f;
    expect(r.msg, 'door pulse sent');
  });

  test('busy answer completes a command', () async {
    final b = FakeGateBle(autoRespond: false);
    final f = b.sendCommand('LOCATE');
    await Future<void>.delayed(Duration.zero);
    b.pushResponse(const GateResponse(cmd: '', ok: false, msg: 'busy'));
    expect((await f).isBusy, isTrue);
  });

  test('no answer times out', () async {
    final b = FakeGateBle(autoRespond: false);
    await expectLater(
      b.sendCommand('GATE', timeout: const Duration(milliseconds: 20)),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('commands are serialized', () async {
    final b = FakeGateBle(autoRespond: false);
    final f1 = b.sendCommand('GATE');
    final f2 = b.sendCommand('SW2');
    await Future<void>.delayed(Duration.zero);
    expect(b.commands, ['GATE']);
    b.pushResponse(const GateResponse(cmd: 'GATE', ok: true, msg: '1'));
    await f1;
    await Future<void>.delayed(Duration.zero);
    expect(b.commands, ['GATE', 'SW2']);
    b.pushResponse(const GateResponse(cmd: 'SW2', ok: true, msg: '2'));
    expect((await f2).msg, '2');
  });

  test('a failed command does not block the next one', () async {
    final b = FakeGateBle(autoRespond: false);
    final f1 = b.sendCommand('GATE', timeout: const Duration(milliseconds: 10));
    await expectLater(f1, throwsA(isA<TimeoutException>()));
    b.autoRespond = true;
    expect((await b.sendCommand('SW2')).ok, isTrue);
  });

  test('settings write waits for the SETTINGS response', () async {
    final b = FakeGateBle();
    final r = await b.writeSettings({'entry': 200});
    expect(r.msg, 'saved');
    expect(b.settingsWrites.single, {'entry': 200});
  });

  test('log keeps the last 500 lines and splits lines', () {
    final b = FakeGateBle();
    for (var i = 0; i < 600; i++) {
      b.pushLog('line $i\n');
    }
    expect(b.log.length, GateBle.maxLogLines);
    expect(b.log.first, 'line 100');
    expect(b.log.last, 'line 599');
    b.pushLog('a\nb\n\n');
    expect(b.log.last, 'b');
    b.clearLog();
    expect(b.log, isEmpty);
  });

  test('last status is kept', () {
    final b = FakeGateBle();
    expect(b.lastStatus, isNull);
    b.pushStatus(statusFrom(statusJson));
    expect(b.lastStatus!.speed, 42.4);
  });
}
