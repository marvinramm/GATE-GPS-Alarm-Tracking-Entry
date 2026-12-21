import 'dart:convert';

import 'models.dart';

/// Kind of a SETTINGS value.
enum SettingType { text, password, digits, integer, decimal, boolean }

/// Validation errors, mapped to localized texts in the UI.
enum SettingError {
  required,
  length,
  digits,
  exactDigits,
  pinDigits,
  range,
  number,
  critAboveLow,
}

/// One key of the SETTINGS characteristic with its documented range.
class SettingSpec {
  const SettingSpec(
    this.key,
    this.type, {
    this.min,
    this.max,
    this.minLen,
    this.maxLen,
  });

  final String key;
  final SettingType type;
  final num? min;
  final num? max;
  final int? minLen;
  final int? maxLen;

  /// Validates the text of a form field. Returns null when valid.
  SettingError? validate(String input) {
    final v = input.trim();
    switch (key) {
      case 'pin':
        if (v.isEmpty) return null;
        if (!RegExp(r'^\d{4,8}$').hasMatch(v)) return SettingError.pinDigits;
        return null;
      case 'blepin':
        if (!RegExp(r'^\d{6}$').hasMatch(v)) return SettingError.exactDigits;
        return null;
    }
    switch (type) {
      case SettingType.text:
      case SettingType.password:
      case SettingType.digits:
        // Passwords keep leading/trailing spaces.
        final len = (type == SettingType.password ? input : v).length;
        if ((minLen ?? 0) > 0 && len == 0) return SettingError.required;
        if (minLen != null && len < minLen!) return SettingError.length;
        if (maxLen != null && len > maxLen!) return SettingError.length;
        return null;
      case SettingType.integer:
        final n = int.tryParse(v);
        if (n == null) return SettingError.number;
        if ((min != null && n < min!) || (max != null && n > max!)) {
          return SettingError.range;
        }
        return null;
      case SettingType.decimal:
        final n = double.tryParse(v.replaceAll(',', '.'));
        if (n == null) return SettingError.number;
        if ((min != null && n < min!) || (max != null && n > max!)) {
          return SettingError.range;
        }
        return null;
      case SettingType.boolean:
        return null;
    }
  }

  /// Converts the form text to the JSON value.
  Object parse(String input) {
    switch (type) {
      case SettingType.integer:
        return int.parse(input.trim());
      case SettingType.decimal:
        return double.parse(input.trim().replaceAll(',', '.'));
      case SettingType.boolean:
        return input == 'true';
      case SettingType.password:
        return input;
      case SettingType.text:
      case SettingType.digits:
        return input.trim();
    }
  }

  /// Converts a JSON value to the form text.
  String format(Object? value) {
    if (value == null) return '';
    if (type == SettingType.decimal && value is num) {
      final d = value.toDouble();
      // Keep every digit the device sent, so an untouched field is no change.
      return d == d.roundToDouble() ? d.toStringAsFixed(1) : d.toString();
    }
    return value.toString();
  }
}

/// All SETTINGS keys in display order.
const settingSpecs = <SettingSpec>[
  SettingSpec('admin', SettingType.text),
  SettingSpec('pin', SettingType.digits, maxLen: 8),
  SettingSpec('ssid', SettingType.text, minLen: 1, maxLen: 32),
  SettingSpec('wpass', SettingType.password, minLen: 8, maxLen: 63),
  SettingSpec('blepin', SettingType.digits, minLen: 6, maxLen: 6),
  SettingSpec('vibev', SettingType.integer, min: 1, max: 10),
  SettingSpec('entry', SettingType.integer, min: 0, max: 900),
  SettingSpec('armdel', SettingType.integer, min: 0, max: 240),
  SettingSpec('asms', SettingType.integer, min: 1, max: 60),
  SettingSpec('aquiet', SettingType.integer, min: 1, max: 240),
  SettingSpec('check', SettingType.integer, min: 15, max: 720),
  SettingSpec('covretry', SettingType.integer, min: 0, max: 168),
  SettingSpec('battlo', SettingType.decimal, min: 9, max: 13),
  SettingSpec('battcr', SettingType.decimal, min: 9, max: 13),
  SettingSpec('gauto', SettingType.boolean),
  SettingSpec('wifiign', SettingType.boolean),
];

SettingSpec? specFor(String key) {
  for (final s in settingSpecs) {
    if (s.key == key) return s;
  }
  return null;
}

/// Settings as read from the device.
class GateSettings {
  const GateSettings(this.raw);

  factory GateSettings.fromBytes(List<int> b) =>
      GateSettings(decodeJsonObject(b));

  final Map<String, dynamic> raw;

  Object? operator [](String key) => raw[key];

  /// Known keys the device reported, in display order.
  List<SettingSpec> get specs => [
    for (final s in settingSpecs)
      if (raw.containsKey(s.key)) s,
  ];

  /// Form texts for every known key the device reported.
  Map<String, String> toForm() => {
    for (final s in specs) s.key: s.format(raw[s.key]),
  };

  /// Validates the whole form, including the cross check of the battery
  /// thresholds. Returns errors per key.
  static Map<String, SettingError> validateForm(Map<String, String> form) {
    final errors = <String, SettingError>{};
    for (final s in settingSpecs) {
      final text = form[s.key];
      if (text == null) continue;
      final e = s.validate(text);
      if (e != null) errors[s.key] = e;
    }
    if (form.containsKey('battlo') &&
        form.containsKey('battcr') &&
        !errors.containsKey('battlo') &&
        !errors.containsKey('battcr')) {
      final lo = double.parse(form['battlo']!.trim().replaceAll(',', '.'));
      final cr = double.parse(form['battcr']!.trim().replaceAll(',', '.'));
      if (cr >= lo) errors['battcr'] = SettingError.critAboveLow;
    }
    return errors;
  }

  /// Only the keys whose value differs from the device, ready to write.
  Map<String, Object> changes(Map<String, String> form) {
    final out = <String, Object>{};
    for (final s in settingSpecs) {
      final text = form[s.key];
      if (text == null) continue;
      final value = s.parse(text);
      final old = raw[s.key];
      final same = switch (value) {
        final double d => old is num && (old.toDouble() - d).abs() < 0.0001,
        final int i => old is num && old.toInt() == i,
        _ => old == value,
      };
      if (!same) out[s.key] = value;
    }
    return out;
  }

  static List<int> encode(Map<String, Object> changes) =>
      utf8.encode(jsonEncode(changes));
}
