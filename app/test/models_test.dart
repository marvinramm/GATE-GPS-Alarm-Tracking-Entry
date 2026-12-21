import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gate/ble/models.dart';
import 'package:gate/ble/protocol.dart';
import 'package:gate/ble/settings.dart';

import 'fakes.dart';

void main() {
  group('STATUS', () {
    test('parses the documented example', () {
      final s = statusFrom(statusJson);
      expect(s.speed, 42.4);
      expect(s.fix, isTrue);
      expect(s.sats, 9);
      expect(s.lat, closeTo(48.137154, 1e-9));
      expect(s.temp, 21.3);
      expect(s.hum, 45.0);
      expect(s.rssi, -85);
      expect(s.gate, isTrue);
      expect(s.cov, 'ok');
      expect(s.coverageBad, isFalse);
      expect(s.up, 123);
      expect(s.fw, '3.0.0');
      expect(s.batteryLevel, BatteryLevel.ok);
    });

    test('null sensor values stay null (rev 2)', () {
      final s = statusFrom(
        statusJson
            .replaceFirst('"temp":21.3', '"temp":null')
            .replaceFirst('"hum":45.0', '"hum":null'),
      );
      expect(s.temp, isNull);
      expect(s.hum, isNull);
    });

    test('integers where doubles are expected', () {
      final s = statusFrom('{"speed":0,"batt":12,"lat":0,"lon":0}');
      expect(s.speed, 0.0);
      expect(s.batt, 12.0);
      expect(s.hasPosition, isFalse);
    });

    test('battery level by the thresholds', () {
      GateStatus b(double v) =>
          statusFrom('{"batt":$v,"battLow":11.8,"battCrit":11.2}');
      expect(b(12.0).batteryLevel, BatteryLevel.ok);
      expect(b(11.8).batteryLevel, BatteryLevel.ok);
      expect(b(11.5).batteryLevel, BatteryLevel.warn);
      expect(b(11.1).batteryLevel, BatteryLevel.bad);
    });

    test('tolerates NUL padding, rejects non objects', () {
      final bytes = [...utf8.encode('{"speed":5}'), 0, 0];
      expect(GateStatus.fromBytes(bytes).speed, 5);
      expect(
        () => GateStatus.fromBytes(utf8.encode('[1]')),
        throwsFormatException,
      );
      expect(
        () => GateStatus.fromBytes(utf8.encode('{')),
        throwsFormatException,
      );
    });
  });

  group('RESPONSE', () {
    test('parses and matches commands', () {
      final r = GateResponse.fromBytes(
        utf8.encode('{"cmd":"GATE","ok":true,"msg":"door pulse sent"}'),
      );
      expect(r.ok, isTrue);
      expect(r.msg, 'door pulse sent');
      expect(r.answers('GATE'), isTrue);
      expect(r.answers('gate'), isTrue);
      expect(r.answers('GATE AUTO'), isTrue);
      expect(r.answers('SW2'), isFalse);
      expect(r.answers('GATESTOP'), isFalse);
    });

    test('busy answer has no cmd and matches anything', () {
      final r = GateResponse.fromBytes(
        utf8.encode('{"ok":false,"msg":"busy"}'),
      );
      expect(r.isBusy, isTrue);
      expect(r.answers('LOCATE'), isTrue);
    });
  });

  group('INFO', () {
    test('parses the documented example', () {
      final i = GateInfo.fromBytes(utf8.encode(infoJson));
      expect(i.serial, 'A1B2C3D4E5F6');
      expect(i.heapKb, 142);
      expect(i.sht31, isTrue);
      expect(i.lastNet, 35);
      expect(i.lastSms, -1);
      expect(i.uptime, 5400);
    });

    test('missing last values mean never', () {
      final i = GateInfo.fromBytes(utf8.encode('{"serial":"X"}'));
      expect(i.lastNet, -1);
      expect(i.lastSms, -1);
    });
  });

  group('OTA messages', () {
    OtaMessage m(String s) => OtaMessage.fromBytes(utf8.encode(s));
    test('kinds', () {
      expect(m('{"ota":"ready","chunk":508}').kind, OtaKind.ready);
      expect(m('{"ota":"ready","chunk":508}').chunk, 508);
      expect(m('{"ota":"progress","bytes":65536}').bytes, 65536);
      expect(m('{"ota":"done"}').kind, OtaKind.done);
      expect(m('{"ota":"error","msg":"bad image"}').msg, 'bad image');
      expect(m('{"ota":"what"}').kind, OtaKind.unknown);
    });
  });

  group('protocol', () {
    test('serial from advertised name', () {
      expect(serialFromName('GATE_A1B2C3D4E5F6'), 'A1B2C3D4E5F6');
      expect(serialFromName('GATE_'), isNull);
      expect(serialFromName('Other'), isNull);
    });

    test('every documented command exists once', () {
      final texts = GateCommand.all.map((c) => c.text).toList();
      expect(texts.toSet().length, texts.length);
      expect(texts.length, 21);
      for (final c in ['BLE FORGET', 'SLEEP', 'REBOOT', 'FACTORY']) {
        expect(GateCommand.all.firstWhere((x) => x.text == c).danger, isTrue);
      }
      expect(
        GateCommand.locate.timeout,
        greaterThan(const Duration(seconds: 60)),
      );
    });
  });

  group('SETTINGS', () {
    late GateSettings s;
    setUp(() => s = GateSettings.fromBytes(utf8.encode(settingsJson)));

    test('form round trip has no changes', () {
      final form = s.toForm();
      expect(form['battlo'], '11.8');
      expect(form['gauto'], 'true');
      expect(GateSettings.validateForm(form), isEmpty);
      expect(s.changes(form), isEmpty);
    });

    test('only changed keys are written, typed', () {
      final form = s.toForm()
        ..['entry'] = '200'
        ..['battcr'] = '10,9'
        ..['wifiign'] = 'false'
        ..['ssid'] = ' Moto ';
      final c = s.changes(form);
      expect(c, {
        'entry': 200,
        'battcr': 10.9,
        'wifiign': false,
        'ssid': 'Moto',
      });
      expect(jsonDecode(utf8.decode(GateSettings.encode(c))), {
        'entry': 200,
        'battcr': 10.9,
        'wifiign': false,
        'ssid': 'Moto',
      });
    });

    test('blepin exactly 6 digits', () {
      final spec = specFor('blepin')!;
      expect(spec.validate('123456'), isNull);
      expect(spec.validate('12345'), SettingError.exactDigits);
      expect(spec.validate('1234567'), SettingError.exactDigits);
      expect(spec.validate('12a456'), SettingError.exactDigits);
    });

    test('wpass 8 to 63, ssid 1 to 32, SIM pin 4 to 8 or empty', () {
      expect(specFor('wpass')!.validate('1234567'), SettingError.length);
      expect(specFor('wpass')!.validate('12345678'), isNull);
      expect(specFor('wpass')!.validate('x' * 64), SettingError.length);
      expect(specFor('ssid')!.validate(''), SettingError.required);
      expect(specFor('ssid')!.validate('x' * 33), SettingError.length);
      expect(specFor('pin')!.validate(''), isNull);
      expect(specFor('pin')!.validate('123'), SettingError.pinDigits);
      expect(specFor('pin')!.validate('1234'), isNull);
    });

    test('numeric ranges', () {
      expect(specFor('vibev')!.validate('0'), SettingError.range);
      expect(specFor('vibev')!.validate('10'), isNull);
      expect(specFor('entry')!.validate('901'), SettingError.range);
      expect(specFor('check')!.validate('14'), SettingError.range);
      expect(specFor('covretry')!.validate('0'), isNull);
      expect(specFor('covretry')!.validate('169'), SettingError.range);
      expect(specFor('battlo')!.validate('13.1'), SettingError.range);
      expect(specFor('battlo')!.validate('abc'), SettingError.number);
    });

    test('critical must stay below low', () {
      final form = s.toForm()
        ..['battlo'] = '11.0'
        ..['battcr'] = '11.5';
      expect(
        GateSettings.validateForm(form)['battcr'],
        SettingError.critAboveLow,
      );
    });

    test('unknown device keys are ignored, missing keys not shown', () {
      final t = GateSettings({'admin': '+1', 'future': 1});
      expect(t.toForm().keys, ['admin']);
      expect(t.changes({'admin': '+1'}), isEmpty);
    });

    test('decimal with more digits is no change', () {
      final t = GateSettings({'battlo': 11.85});
      expect(t.changes(t.toForm()), isEmpty);
    });
  });
}
