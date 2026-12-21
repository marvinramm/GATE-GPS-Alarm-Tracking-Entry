import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the last connected GATE and small UI preferences.
class DeviceStore {
  static const _kId = 'lastDeviceId';
  static const _kName = 'lastDeviceName';
  static const _kAwake = 'keepScreenOn';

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

  /// Keep the screen on while the home page is visible. Default on, like the
  /// web interface.
  Future<bool> keepScreenOn() async => (await _p).getBool(_kAwake) ?? true;

  Future<void> setKeepScreenOn(bool on) async =>
      (await _p).setBool(_kAwake, on);
}
