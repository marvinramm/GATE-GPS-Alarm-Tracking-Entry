import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the last connected GATE and small UI preferences.
class DeviceStore {
  static const _kId = 'lastDeviceId';
  static const _kName = 'lastDeviceName';
  static const _kAwake = 'keepScreenOn';
  static const _kLang = 'appLanguage';

  Future<SharedPreferences> get _p => SharedPreferences.getInstance();

  Future<void> save(String id, String name) async {
    final p = await _p;
    await p.setString(_kId, id);
    await p.setString(_kName, name);
  }

  Future<({String id, String name})?> last() async {
    final p = await _p;
    final id = p.getString(_kId);
    if (id == null || id.isEmpty) return null;
    return (id: id, name: p.getString(_kName) ?? '');
  }

  Future<void> forget() async {
    final p = await _p;
    await p.remove(_kId);
    await p.remove(_kName);
  }

  /// Keep the screen on while connected. Default on.
  Future<bool> keepScreenOn() async => (await _p).getBool(_kAwake) ?? true;

  Future<void> setKeepScreenOn(bool on) async =>
      (await _p).setBool(_kAwake, on);

  /// App language code ('fr', 'de', ...), null follows the system.
  Future<String?> language() async {
    final v = (await _p).getString(_kLang);
    return v == null || v.isEmpty ? null : v;
  }

  Future<void> setLanguage(String? code) async {
    final p = await _p;
    if (code == null) {
      await p.remove(_kLang);
    } else {
      await p.setString(_kLang, code);
    }
  }
}
