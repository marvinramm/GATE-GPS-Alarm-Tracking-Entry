import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on. A class so widget tests can swap it.
class ScreenWake {
  const ScreenWake();

  Future<void> set(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // No plugin (tests) or not supported.
    }
  }
}
