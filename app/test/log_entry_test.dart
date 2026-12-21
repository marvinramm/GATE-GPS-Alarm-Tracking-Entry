import 'package:flutter_test/flutter_test.dart';
import 'package:gate/ble/log_entry.dart';

void main() {
  test('parses every documented tag', () {
    final cases = {
      '00:00:03 INFO powering up the modem': LogLevel.info,
      '00:00:03  OK  BLE advertising as GATE_A1B2C3D4E5F6': LogLevel.ok,
      '00:01:00 WARN no network': LogLevel.warn,
      '00:01:00 ERR  PIN rejected': LogLevel.error,
      '00:01:00 SMS  SMS sent': LogLevel.sms,
      '00:01:00 GNSS fix after 16 s': LogLevel.gnss,
      '00:01:00 VIB  3 shocks in 10 s': LogLevel.motion,
      '00:01:00 BLE  client connected': LogLevel.ble,
    };
    cases.forEach((line, level) {
      final e = LogEntry.parse(line);
      expect(e.level, level, reason: line);
      expect(e.time, line.substring(0, 8));
      expect(e.raw, line);
    });
    final ok = LogEntry.parse('00:00:03  OK  BLE advertising as GATE_X');
    expect(ok.message, 'BLE advertising as GATE_X');
    expect(ok.tag, ' OK ');
    expect(
      LogEntry.parse('00:01:00 ERR  PIN rejected').message,
      'PIN rejected',
    );
    expect(
      LogEntry.parse('00:01:00 GNSS fix after 16 s').message,
      'fix after 16 s',
    );
  });

  test('lines without the format stay readable', () {
    final e = LogEntry.parse('garbage line');
    expect(e.level, LogLevel.other);
    expect(e.message, 'garbage line');
    expect(e.time, '');
    final u = LogEntry.parse('00:00:01 ABCD something');
    expect(u.level, LogLevel.other);
    expect(u.message, 'ABCD something');
    expect(LogEntry.parse('123:04:05 INFO long uptime').time, '123:04:05');
  });

  test('filters', () {
    const lines = [
      '00:00:01 INFO a',
      '00:00:02 ERR  b',
      '00:00:03 WARN c',
      '00:00:04 SMS  d',
      '00:00:05 GNSS e',
      '00:00:06 BLE  f',
      '00:00:07 VIB  g',
      '00:00:08  OK  h',
    ];
    List<String> m(LogFilter f) =>
        filterLog(lines, f).map((e) => e.message).toList();
    expect(m(LogFilter.all).length, 8);
    expect(m(LogFilter.errors), ['b']);
    expect(m(LogFilter.warnings), ['c']);
    expect(m(LogFilter.sms), ['d']);
    expect(m(LogFilter.gnss), ['e']);
    expect(m(LogFilter.ble), ['f']);
    expect(m(LogFilter.motion), ['g']);
  });
}
