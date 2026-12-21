<p align="center">
  <img src="docs/icon.png" width="128" alt="GATE icon">
</p>

# GATE – GPS Alarm Tracking Entry

[![License: CC BY-NC-SA 4.0](https://img.shields.io/badge/License-CC%20BY--NC--SA%204.0-lightgrey.svg)](LICENSING.md)

**A small box for motorcycles that opens the garage door when you turn the key, tracks the bike over LTE and GNSS when someone moves it, and keeps an eye on the battery while it is parked.**

![GATE enclosure for the Ninja 400](docs/images/enclosure.png)

GATE sits on the 12 V network of the bike. With the ignition on it presses the button of a built-in 868.3 MHz Hörmann compatible remote, so the underground garage opens on its own when you ride up. With the ignition off it sleeps. A shock sensor wakes it up, and if the movement continues it sends an alarm SMS with the GPS position and keeps reporting. Battery voltage is checked on every wake-up and reported before the bike won't start anymore.

Developed by **Marvin Ramm**, designed for the Kawasaki Ninja 400. This is the **first hardware revision**.

![GATE PCB](docs/images/pcb_iso.png)

## Features

- **Automatic garage door:** the board of a ZANPIERO 868.3 MHz remote (Hörmann compatible) sits on the PCB. Two solid state relays press its buttons, no mechanical relay, no reverse engineering of the radio protocol.
- **Theft tracking:** SMD shock switch as wake-up source, configurable sensitivity and entry delay, alarm SMS with Google Maps link, continuous tracking mode, `LOC` and `TRACK` by SMS.
- **Battery monitoring:** 12 V measurement over a high impedance divider. Below 11.8 V GATE sends **one** SMS and then stops all timer wake-ups, it only wakes on motion or the ignition until the battery is charged again.
- **Standby:** ESP32 in deep sleep, modem powered down. Rev 1 draws 2.3 mA at 12 V while parked (most of it the T-Call dev board), rev 2 targets well below 0.1 mA, see [standby current](hardware/README.md#standby-current). Short wake-ups every 90 min for the SMS inbox.
- **Garage aware:** GATE detects a parking spot without coverage by itself (when the key goes off or after failed attempts) and then leaves the modem off. Messages wait in an outbox until the bike is back in coverage. The theft alarm always tries to report.
- **Automotive input:** ideal diode reverse polarity protection (LM74700-Q1), 1500 W TVS diodes, 36 V capable 5 V power module, ESD protected inputs.
- **Switched output** for accessories like a wireless phone charger, plus a **loud buzzer** (80 dB, rev 1 only). Rev 1 also carries a temperature and humidity sensor, the firmware no longer uses it.
- **Android app over BLE:** advertises as `GATE_<chip serial>`, paired with a 6 digit PIN. Live data, door and alarm control, settings, live log and firmware update, see [app/](app).
- **Firmware updates** over BLE from the app, no cable needed. The door remote keeps working during an update, it runs on its own CPU core.

## How it works

```mermaid
flowchart LR
    BAT[12 V battery] --> RP[Reverse polarity<br/>LM74700 + MOSFET] --> REG[5 V module<br/>LMZM23601]
    IGN[12 V ignition] --> OUT[OUT terminal<br/>accessories]
    REG --> TC
    subgraph TC[LILYGO T-Call A7670]
        ESP[ESP32-WROVER-E] --- MOD[A7670E<br/>LTE + GNSS]
    end
    IGN -. divider .-> ESP
    RP -. divider .-> ESP
    VIB[Shock switch] -. wake-up .-> ESP
    ESP --> SSR[2 × CPC1017N] --> RC[868.3 MHz remote] -.-> DOOR((Garage door))
    ESP --> BZ[Buzzer]
    MOD -. SMS .-> PHONE((Phone))
    ESP -. BLE .-> APP((App))
```

1. **Key on:** GATE wakes up through the ignition line, starts BLE and presses the remote button every few seconds until the key goes off again. Each press is limited by a hardware timer, so the transmitter can never slip into its learning mode by accident.
2. **Key off:** after an arming delay of 15 minutes the board goes into deep sleep. The modem is switched off completely.
3. **Shock:** the vibration switch wakes the ESP32. It counts shocks for 10 seconds. A single bump goes back to sleep without powering up the modem. Real movement starts the entry delay (turning the key cancels it), then the alarm SMS with the position goes out and repeats until the bike has been still for 15 minutes.
4. **Housekeeping:** every 90 minutes a short wake-up reads the SMS inbox and measures the battery. Not with a low battery, and only every 12 h where there is no coverage.

## Repository layout

```
firmware/GATE/        ESP32 firmware (Arduino, ESP32 core 4.0, no external libraries)
firmware/build.sh     builds the release images with arduino-cli
app/                  Android app (Flutter), BLE control and firmware update
hardware/pcb/         schematic, ODB++ manufacturing data, BOM, pick & place
hardware/enclosure/   3D printable housing for the Kawasaki Ninja 400 (3MF)
hardware/README.md    circuit description, pin map and full BOM
docs/installation.md  flashing, app install, first setup, wiring, troubleshooting
docs/firmware.md      operation: modes, battery, coverage, app, SMS commands, settings
docs/ble-protocol.md  BLE GATT service used by the app
docs/remote-learning.md  planned: programming the remote from GATE itself
docs/images/          renders
```

## Hardware

| | | |
|:---:|:---:|:---:|
| ![Top](docs/images/pcb_top_3d.png) | ![Bottom](docs/images/pcb_bottom_3d.png) | ![Layout](docs/images/pcb_top_2d.png) |
| top | bottom | layout |

Carrier board for the **LILYGO T-Call A7670 V1.0** (ESP32 + SIMCom A7670E with GNSS), 2 layers, about 44 × 78 mm. Three terminal blocks: `BAT` (permanent 12 V), `IGN` (switched 12 V) and `OUT` (ignition passed through for accessories).

Circuit description, pin map and the **bill of materials** are in [hardware/README.md](hardware/README.md).

The **enclosure** is made for the Kawasaki Ninja 400 and mainly meant for motorcycles. It can be adapted for any vehicle with a 12 V battery.

## Firmware

Every [release](../../releases) contains `GATE_vX.Y.Z_full.bin` for an empty board (`esptool.py --chip esp32 write_flash 0x0 ...`) and `GATE_vX.Y.Z.bin` for updates from the app. Coming from firmware 2.x, flash the full image over USB once, the partition table changed.

To build it yourself: Arduino IDE with the ESP32 core 4.0, board *ESP32 Dev Module*, PSRAM enabled, partition scheme *Custom*, or `firmware/build.sh`. Defaults (phone number, PINs) are in `firmware/GATE/config.h`, see [firmware/README.md](firmware/README.md).

Operation, the low battery and coverage logic, SMS commands and settings: [docs/firmware.md](docs/firmware.md).

## App

![GATE app: status, control, settings, device](docs/images/app_screens.png)

The Android app (`GATE-app-vX.Y.Z.apk` in the release) finds GATE over BLE while it is awake, pairs with the PIN and shows live data, control, settings, the live log, device information and the firmware update over BLE. Source and build instructions in [app/](app), more screenshots in [docs/images/app/](docs/images/app). Languages: English, German, French, Spanish, Italian, Dutch and Polish, following the phone or chosen in the app.

## Installation

Step by step guide: **[docs/installation.md](docs/installation.md)**

1. Flash `GATE_vX.Y.Z_full.bin` once over USB, directly in the browser with the [Espressif web flasher](https://espressif.github.io/esptool-js/) (Chrome or Edge, address `0x0`) or with esptool.
2. Install `GATE-app-vX.Y.Z.apk` on the phone and pair with the PIN `123456`.
3. Set the admin number, SIM PIN and a new BLE PIN in the app.
4. Wire `BAT` to the battery through an **inline fuse**, `IGN` to a line that is live with the ignition on.
5. Later updates: `GATE_vX.Y.Z.bin` from the app, no cable needed.

## Roadmap

**Rev 2 hardware**

- [ ] **Standby current** from 2.3 mA to well below 0.1 mA: ESP32 and A7670E modules directly on the board instead of the dev board, load switch for the modem supply, switched battery divider, P-MOSFET reverse polarity protection instead of the LM74700, low-Iq regulator. Details in [hardware/README.md](hardware/README.md#standby-current).
- [ ] Remove the temperature and humidity sensor (SHT31) and its pull-ups.
- [ ] Remove the buzzer (LS1) and its driver MOSFET (Q4).
- [ ] **Better motion detection:** the ball type shock switch of rev 1 only reacts to hard hits, and its contacts last microseconds, short enough to be missed while the ESP32 sleeps. Rev 2 uses a low power **accelerometer** (LIS2DH12 / LIS3DH class) with wake-on-motion interrupt: adjustable threshold, independent of the mounting orientation, and the firmware can tell a bump from the bike being moved. Until then, a 100 nF capacitor from GPIO 33 to GND stretches every contact to about 10 ms so none is lost, see [hardware/README.md](hardware/README.md#circuit-blocks).
- [ ] Switchable supply for the remote board: lower standby current and a power cycle for its factory reset.
- [ ] Read back the LED of the remote, so the firmware knows whether a learning sequence worked.
- [ ] Teach the remote from GATE: the board plays the button combinations that put the transmitter into its learning mode, the original remote is held next to it, done. Concept in [docs/remote-learning.md](docs/remote-learning.md).

**Software**

- [x] **BLE app** to control GATE from the phone: door, alarm, battery and GNSS status, settings, firmware update.
- [ ] Remote learning commands over SMS and BLE (needs rev 2).
- [ ] iOS build of the app.

## ⚠️ Disclaimer

GATE is connected directly to the vehicle electrical system. A wiring fault can drain or damage the battery or cause a fire, so always fuse the battery lead. The theft alarm is a hobby project and no replacement for insurance or a certified alarm system. Only use the garage door function with a door you are entitled to open. The design comes without any warranty.

## License

GATE is licensed under [CC BY-NC-SA 4.0](LICENSE). This covers the firmware, the hardware design files, the enclosure, the documentation and the images.

| | |
|---|---|
| ✅ Private, educational and research use | free |
| ✅ Building, modifying and sharing it for noncommercial purposes | free, with **attribution**: credit Marvin Ramm and link to this repository. Adaptations must use the same license |
| ❌ **Commercial use** (selling devices, boards or kits, use in a product) | not permitted without a written agreement. Contact marvin@ramm-eng.de |

Details and the exact attribution text are in [LICENSING.md](LICENSING.md).

Copyright © 2026 Marvin Ramm
