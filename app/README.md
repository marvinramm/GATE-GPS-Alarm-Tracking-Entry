# GATE app

Android app for the GATE motorcycle tracker. It talks to the ESP32 over Bluetooth LE using the protocol in [`docs/ble-protocol.md`](../docs/ble-protocol.md) (firmware 3.1 or newer). BLE is the only local connection to GATE, there is no Wi-Fi or web interface.

## Features

- **Scan and connect**: lists devices named `GATE_<serial>` that advertise the GATE service, with serial and signal. Remembers the last device and reconnects on start or as soon as it shows up. GATE is only reachable while awake (ignition on, alarm running or a short wake-up).
- **Pairing**: requests MTU 517 and bonds right after connecting. Android asks for the 6 digit passkey (default `123456`). Clear message when pairing fails or the bond was deleted on GATE.
- **Status**: pills for ignition, network (dBm), GPS (fix / search / off), alarm, door repeat, bad coverage, low battery latch, SMS outbox and busy. Large speed in km/h, satellites, battery coloured by the device thresholds, coordinates with HDOP and *Open in Maps*. Live via STATUS notifications, polling every 2 s as fallback. Keep screen on toggle.
- **Control**: every command of the protocol (door pulse, second button, repeat start/stop, buzzer, GNSS on/off, locate, arm/disarm, modem on, prepaid credit, test SMS, low battery reset, coverage reset, forget phones, sleep, restart, factory reset). Dangerous commands need a confirmation. Shows the RESPONSE message and the busy state.
- **Settings**: form for all SETTINGS keys with the documented ranges, reads on open and writes only changed keys.
- **Log**: live log of GATE in its own tab (last 500 lines), filter chips (all, errors, warnings, SMS, GNSS, BLE, motion), colours by severity, auto scroll with pause, copy, share and clear.
- **Device**: INFO values and the firmware update over BLE with progress, speed and remaining time.
- English, German, French, Spanish, Italian, Dutch and Polish. Follows the phone language by default, the translate icon in the app bar picks another one (stored on the phone, works without a connected GATE).

## Notes

- Commands that need the modem only answer when they are done, the app waits up to 75 s for them (10 s for the others).
- The firmware update uses chunks of `min(chunk, MTU - 3)` bytes, written with response, and stops on any `{"ota":"error"}` notification.
- Android 11 and older need the location permission and location services switched on for scanning.

## Build

Requirements: Flutter 3.50 (Dart 3.14), Android SDK, JDK 17 or newer.

```sh
cd app
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

Demo mode with sample data and no Bluetooth (used for the screenshots in `docs/images/app/`):

```sh
flutter run -t lib/main_demo.dart
flutter build apk --debug -t lib/main_demo.dart
```

### Release signing

`android/app/build.gradle.kts` reads `android/key.properties` if it exists:

```properties
storePassword=...
keyPassword=...
keyAlias=gate
storeFile=/absolute/path/to/gate-release.jks
```

Never commit this file or the keystore (both are in `.gitignore`). Without it the release build is signed with the debug key.

### App icon

The launcher icons are generated from `assets/icon_1024.png`, `assets/icon_foreground.png` and `assets/icon_background.png` (rendered from [`docs/logo.svg`](../docs/logo.svg)):

```sh
dart run flutter_launcher_icons
```

## Code map

| Path | Content |
|---|---|
| `lib/ble/protocol.dart` | UUIDs, name prefix, command table |
| `lib/ble/models.dart` | STATUS, RESPONSE, INFO and OTA message parsing |
| `lib/ble/settings.dart` | SETTINGS keys, ranges, validation, change set |
| `lib/ble/gate_ble.dart` | `GateBle` service interface, command/response matching, log buffer |
| `lib/ble/fbp_gate_ble.dart` | `GateBle` on flutter_blue_plus: scan, connect, bond, subscribe, reconnect |
| `lib/ble/ota.dart` | Firmware update state machine over an `OtaTransport` |
| `lib/ble/device_store.dart` | Last device and preferences |
| `lib/screens/` | Scan, pairing, status, control, settings, device pages |
| `test/` | Unit tests and widget tests with `FakeGateBle` |

## License

CC BY-NC-SA 4.0, see [`LICENSING.md`](../LICENSING.md). © Marvin Ramm
