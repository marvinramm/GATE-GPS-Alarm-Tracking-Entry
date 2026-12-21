# GATE – GPS Alarm Tracking Entry

[![License: CC BY-NC-SA 4.0](https://img.shields.io/badge/License-CC%20BY--NC--SA%204.0-lightgrey.svg)](LICENSING.md)

**A small box for motorcycles that opens the garage door when you turn the key, tracks the bike over LTE and GNSS when someone moves it, and keeps an eye on the battery while drawing almost nothing in standby.**

![GATE enclosure for the Ninja 400](docs/images/enclosure.png)

GATE sits on the 12 V network of the bike. With the ignition on it presses the button of a built-in 868.3 MHz Hörmann compatible remote, so the underground garage opens on its own when you ride up. With the ignition off it sleeps. A shock sensor wakes it up, and if the movement continues it sends an alarm SMS with the GPS position and keeps reporting. Battery voltage is checked on every wake-up and reported before the bike won't start anymore.

Developed by **Marvin Ramm**, designed for the Kawasaki Ninja 400. This is the **first hardware revision**.

![GATE PCB](docs/images/pcb_iso.png)

## Features

- **Automatic garage door:** the board of a ZANPIERO 868.3 MHz remote (Hörmann compatible) sits on the PCB. Two solid state relays press its buttons, no mechanical relay, no reverse engineering of the radio protocol.
- **Theft tracking:** SMD shock switch as wake-up source, configurable sensitivity and entry delay, alarm SMS with Google Maps link, continuous tracking mode, `LOC` and `TRACK` by SMS.
- **Battery monitoring:** 12 V measurement over a high impedance divider, warnings at 11.8 V and 11.2 V by SMS, cranking dips are filtered out.
- **Low standby current:** ESP32 in deep sleep, modem completely off, roughly 0.3 mA while parked. Short wake-ups every 90 min for the SMS inbox, longer pauses without coverage.
- **Automotive input:** ideal diode reverse polarity protection (LM74700-Q1), 1500 W TVS diodes, 36 V capable 5 V power module, ESD protected inputs.
- **Switched output** for accessories like a wireless phone charger, plus a **loud buzzer** (80 dB) and a **temperature and humidity sensor** (both rev 1 only).
- **Web interface** over its own Wi-Fi access point with live data, settings and firmware update.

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
```

1. **Key on:** GATE wakes up through the ignition line, starts the Wi-Fi access point and presses the remote button every few seconds until the key goes off again. Each press is limited by a hardware timer, so the transmitter can never slip into its learning mode by accident.
2. **Key off:** after an arming delay of 15 minutes the board goes into deep sleep. The modem is switched off completely.
3. **Shock:** the vibration switch wakes the ESP32. It counts shocks for 10 seconds. A single bump goes back to sleep without powering up the modem. Real movement starts the entry delay (turning the key cancels it), then the alarm SMS with the position goes out and repeats until the bike has been still for 15 minutes.
4. **Housekeeping:** every 90 minutes a short wake-up reads the SMS inbox and measures the battery.

## Repository layout

```
firmware/GATE/        ESP32 firmware (Arduino IDE, no external libraries)
hardware/pcb/         schematic, ODB++ manufacturing data, BOM, pick & place
hardware/enclosure/   3D printable housing for the Kawasaki Ninja 400 (3MF)
hardware/README.md    circuit description, pin map and full BOM
docs/firmware.md      build, operating modes, SMS commands, web interface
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

Open `firmware/GATE/GATE.ino` in the Arduino IDE (board *ESP32 Dev Module*, PSRAM enabled, partition scheme with two app slots). Set your phone number, the SIM PIN and the Wi-Fi password at the top of the file and flash it. Later updates work over the web interface.

Details, all SMS commands and the settings are in [docs/firmware.md](docs/firmware.md).

## Installation

- `BAT` to the battery through an **inline fuse** close to the battery. The board has no fuse of its own.
- `IGN` to a line that carries 12 V only with the ignition on.
- Use a SIM that can receive SMS, check its PIN, and register the number of the board on your phone.
- Before mounting the remote board, copy the code of your original Hörmann remote to it (see the manual of the remote, or [docs/remote-learning.md](docs/remote-learning.md)).

## Roadmap

**Rev 2 hardware**

- [ ] Remove the temperature and humidity sensor (SHT31) and its pull-ups.
- [ ] Remove the buzzer (LS1) and its driver MOSFET (Q4).
- [ ] Switchable supply for the remote board: lower standby current and a power cycle for its factory reset.
- [ ] Read back the LED of the remote, so the firmware knows whether a learning sequence worked.
- [ ] Teach the remote from GATE: the board plays the button combinations that put the transmitter into its learning mode, the original remote is held next to it, done. Concept in [docs/remote-learning.md](docs/remote-learning.md).

**Software**

- [ ] **BLE app** to control GATE from the phone: open the garage, arm or disarm the alarm, battery and GNSS status, settings and remote learning without SMS or Wi-Fi.
- [ ] Remote learning commands over SMS and BLE.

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
