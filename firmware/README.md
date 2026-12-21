# Firmware

ESP32 firmware for GATE, Arduino framework, no libraries outside the ESP32 core.

## Build

Arduino IDE 2 or `arduino-cli` with the **ESP32 core 4.0.x** (Espressif board package). The BLE part uses the new BLE API of core 4, older cores do not compile it.

| Setting | Value |
|---|---|
| Board | ESP32 Dev Module |
| PSRAM | Enabled |
| Flash size | 4 MB |
| Partition scheme | Custom (the `partitions.csv` next to `GATE.ino` is picked up automatically) |

Command line, writes both release images to `firmware/build/`:

```bash
cd firmware
./build.sh
```

Set your defaults in [`GATE/config.h`](GATE/config.h) before the first flash: `DEF_ADMIN_NUMBER`, `DEF_SIM_PIN` and `DEF_BLE_PIN`. Everything can be changed later in the app. The prebuilt images in the releases contain only placeholders.

## Flash

| Image | Use |
|---|---|
| `GATE_vX.Y.Z_full.bin` | empty board, or the first time you go from 2.x to 3.x: `esptool.py --chip esp32 write_flash 0x0 GATE_vX.Y.Z_full.bin` |
| `GATE_vX.Y.Z.bin` | every later update: in the app (Device, over BLE) or with esptool at `0x10000` |

**Going from 2.x to 3.x needs USB once.** Version 3 uses a new partition table with two 1.94 MB app slots, because BLE does not fit into the old 1.25 MB slots. A partition table cannot be changed over the air.

## Releases

Releases are built by GitHub Actions ([`.github/workflows/release.yml`](../.github/workflows/release.yml)): bump `FW_VERSION` in `GATE/config.h` (and the app version in `app/pubspec.yaml` if the app changed), add the sections to `CHANGELOG.md`, then push a tag `vX.Y.Z` equal to `FW_VERSION`. The workflow compiles the firmware with core 4.0.0, tests and builds the signed app, and publishes both images, the APK, checksums and the changelog sections as a release. Every push to `main` runs the [CI](../.github/workflows/ci.yml) (firmware compile, app analyze and tests).

## Structure

| File | Content |
|---|---|
| `GATE.ino` | setup, wake-up routines, main loop |
| `config.h` | defaults, pins, all limits |
| `state.*` | values that survive deep sleep (RTC memory) and shared runtime state |
| `io.*` | ignition and shock inputs, buzzer, door remote task |
| `sensors.*` | battery voltage |
| `modem.*` | A7670E: AT layer, registration, SMS, outbox, USSD, GNSS, coverage |
| `power.*` | deep sleep, wake sources, low battery latch |
| `commands.*` | one command set for SMS and app, status JSON |
| `radio.*` | BLE GATT server, background task |
| `ota.*` | firmware update over BLE |
| `settings.*` | settings in flash, flat JSON reader |
| `log.*` | serial console and the log ring buffer for the app |

### Cores and timing

The Arduino loop runs on core 1 and owns the modem. The door remote has its own task on core 1 with priority 10, far above the loop. BLE and the battery sampling run on core 0. A remote press therefore always lasts 1 s with at least 3 s pause, no matter what BLE does. A hardware timer releases the button after 1.2 s at the latest as a second safety net, so the transmitter can never enter its learning mode by accident.

Flash writes (settings, firmware update) pause both cores for a few milliseconds. A press can get that much longer, never more than the 1.2 s limit.

The BLE protocol is described in [docs/ble-protocol.md](../docs/ble-protocol.md), the behaviour in [docs/firmware.md](../docs/firmware.md).
