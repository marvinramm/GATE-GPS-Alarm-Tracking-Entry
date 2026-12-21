/// One firmware log line: `HH:MM:SS TAG message` (docs/ble-protocol.md).
library;

enum LogLevel { info, ok, warn, error, sms, gnss, motion, ble, other }

/// Filter chips of the log tab.
enum LogFilter { all, errors, warnings, sms, gnss, ble, motion }

class LogEntry {
  const LogEntry({
    required this.raw,
    required this.time,
    required this.level,
    required this.message,
  });

  /// `HH:MM:SS TAG message`, the tag is four characters wide (` OK `, `ERR `).
  static final _re = RegExp(r'^(\d{2,}:\d{2}:\d{2}) (.{4}) ?(.*)$');

  factory LogEntry.parse(String line) {
    final m = _re.firstMatch(line);
    if (m == null) {
      return LogEntry(
        raw: line,
        time: '',
        level: LogLevel.other,
        message: line,
      );
    }
    final tag = m.group(2)!.trim().toUpperCase();
    final level = switch (tag) {
      'INFO' => LogLevel.info,
      'OK' => LogLevel.ok,
      'WARN' => LogLevel.warn,
      'ERR' || 'ERROR' => LogLevel.error,
      'SMS' => LogLevel.sms,
      'GNSS' || 'GPS' => LogLevel.gnss,
      'VIB' => LogLevel.motion,
      'BLE' => LogLevel.ble,
      _ => LogLevel.other,
    };
    if (level == LogLevel.other) {
      return LogEntry(
        raw: line,
        time: m.group(1)!,
        level: level,
        message: '${m.group(2)} ${m.group(3)}'.trim(),
      );
    }
    return LogEntry(
      raw: line,
      time: m.group(1)!,
      level: level,
      message: m.group(3)!,
    );
  }

  final String raw;
  final String time;
  final LogLevel level;
  final String message;

  /// Tag as shown, four characters.
  String get tag => switch (level) {
    LogLevel.info => 'INFO',
    LogLevel.ok => ' OK ',
    LogLevel.warn => 'WARN',
    LogLevel.error => 'ERR ',
    LogLevel.sms => 'SMS ',
    LogLevel.gnss => 'GNSS',
    LogLevel.motion => 'VIB ',
    LogLevel.ble => 'BLE ',
    LogLevel.other => '    ',
  };

  bool matches(LogFilter f) => switch (f) {
    LogFilter.all => true,
    LogFilter.errors => level == LogLevel.error,
    LogFilter.warnings => level == LogLevel.warn,
    LogFilter.sms => level == LogLevel.sms,
    LogFilter.gnss => level == LogLevel.gnss,
    LogFilter.ble => level == LogLevel.ble,
    LogFilter.motion => level == LogLevel.motion,
  };
}

List<LogEntry> filterLog(Iterable<String> lines, LogFilter f) =>
    lines.map(LogEntry.parse).where((e) => e.matches(f)).toList();
