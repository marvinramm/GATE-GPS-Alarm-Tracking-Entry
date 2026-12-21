# Hardware – GATE rev 1

Carrier board for the **LILYGO T-Call A7670 V1.0** (ESP32-WROVER-E + SIMCom A7670E with GNSS). The dev board plugs into the two pin header rows, everything the vehicle needs sits around it: automotive supply, reverse polarity protection, ignition and battery sensing, a shock sensor, a loud buzzer and the board of a 868.3 MHz garage door remote.

Designed in Autodesk Fusion Electronics. 2 layers, about 44 × 78 mm, all SMD parts on the top side.

| | |
|:---:|:---:|
| ![Top](../docs/images/pcb_top_3d.png) | ![Bottom](../docs/images/pcb_bottom_3d.png) |
| top | bottom |

## Files

| Path | Content |
|---|---|
| [`pcb/GATE_rev1_schematic.pdf`](pcb/GATE_rev1_schematic.pdf) | schematic |
| [`pcb/GATE_rev1_odb.zip`](pcb/GATE_rev1_odb.zip) | manufacturing data, ODB++ (copper, mask, paste, silk, drill, outline, netlist, components) |
| [`pcb/bom.csv`](pcb/bom.csv) | bill of materials |
| [`pcb/pick_and_place.csv`](pcb/pick_and_place.csv) | component positions in mm, all on the top side |
| [`enclosure/`](enclosure) | 3D printable housing for the Kawasaki Ninja 400 |

## Circuit blocks

**Automotive power input.** Three 2-pole terminal blocks: `BAT` (permanent 12 V from the battery), `IGN` (switched 12 V from the ignition lock) and `OUT`. `OUT` is wired in parallel to `IGN` and feeds accessories that should only run with the key on, for example a Quad Lock wireless charger. An inline fuse on the battery lead is mandatory, the board has none.

**Reverse polarity protection.** LM74700-Q1 ideal diode controller with the STS7NF60L N-MOSFET as pass element. Much less loss than a Schottky diode and no voltage drop worth mentioning. D1 (SMCJ20A) clamps load dump and other transients from the vehicle network.

**5 V supply.** LMZM23601V5 step-down module (4 to 36 V in, 5 V / 1 A out, inductor integrated). The A7670E draws current peaks during transmission, C8 (150 µF) buffers them. The dev board generates its own 3.3 V.

**Ignition sense.** 100k / 33k divider with clamp diode D2, RC filter and SRV05-4 ESD array into GPIO 32. Keep the internal pull-down of the ESP32 disabled, it would pull the level below the threshold (see firmware).

**Battery voltage.** 510k / 100k divider behind the reverse polarity protection into GPIO 35, filtered and ESD protected. The high impedance keeps the quiescent current of the divider at about 20 µA. Low battery warnings are sent by SMS.

**Vibration sensor.** S1 is a small SMD shock switch that closes briefly on movement. 100k pull-up to 3.3 V, so a shock pulls GPIO 33 low. It is the wake-up source for the theft alarm and costs no current while the bike is parked.

*Sensitivity of rev 1:* S1 is a rolling ball switch. The balls bridge the contacts for microseconds only, and only with a strong hit. In tests a light knock did not register, a hard hit gave one event. Two reasons add up: the switch itself needs a lot of acceleration, and contacts this short can slip through the level detection of the deep sleep wake-up. **Rework for rev 1:** solder a 100 nF capacitor (0603 or 0805) from GPIO 33 to GND, directly across S1. Every contact then discharges it and the 100k pull-up recharges it in about 10 ms, so even a microsecond contact becomes a clean 10 ms pulse that the wake-up and the interrupt cannot miss. This does not make the ball switch itself more sensitive.

**Temperature and humidity.** SHT31-DIS on I2C (GPIO 21 / 22, address 0x44). Not needed for the use case, unused since firmware 3.1 and removed in rev 2.

**Buzzer.** CMI-9705 magnetic buzzer with integrated driver (80 dB) at 5 V, switched by Q4 from GPIO 23. Removed in rev 2.

**868.3 MHz remote.** The board of a ZANPIERO Hörmann compatible remote ([Amazon B0CPSMX7QT](https://www.amazon.de/dp/B0CPSMX7QT)) is taken out of its housing and soldered onto the U1 pads. Its two push buttons are bridged by the outputs of two CPC1017N solid state relays. The ESP32 drives the relay LEDs through 330 Ω from 3.3 V, so GPIO 18 / 19 LOW presses button 1 / 2. Galvanically isolated, silent, no mechanical relay, and the remote electronics never have to be analysed.

## Pin map

| GPIO | Function | Active |
|---|---|---|
| 18 | remote button 1 (garage door) | LOW |
| 19 | remote button 2 | LOW |
| 21 / 22 | I2C SDA / SCL (SHT31) | |
| 23 | buzzer | HIGH |
| 32 | ignition sense | HIGH = ignition on |
| 33 | vibration sensor, wake-up source | LOW = shock |
| 35 | battery voltage, 510k / 100k divider | analog |
| 2 | not connected | |
| 4, 12, 13, 14, 25, 26, 27 | used by the T-Call (modem UART, PWRKEY, reset, DTR, RI, LED) | |

## Bill of materials

Machine readable version: [`pcb/bom.csv`](pcb/bom.csv). Main supplier is Mouser, TME works as second source. Passive values are taken from the schematic, choose any part with the listed voltage rating. Check the list against the schematic before ordering.

| Qty | Designators | Value / part | Manufacturer | Mouser | Description |
|---:|---|---|---|---|---|
| 1 | C1 | 10uF | generic |  | MLCC X5R, >= 10 V, supply of the remote board |
| 2 | C2, C3 | 10uF | generic |  | MLCC X7R, >= 25 V, regulator input |
| 2 | C4, C5 | 0.1uF | generic |  | MLCC X7R, >= 25 V |
| 1 | C6 | 1uF | generic |  | MLCC X7R, >= 16 V, VCAP of the ideal diode controller |
| 1 | C7 | 10uF | generic |  | MLCC X5R, >= 10 V, regulator output |
| 1 | C8 | UUD1C151MCL1GS | Nichicon | [647-UUD1C151MCL](https://www.mouser.de/ProductDetail/647-UUD1C151MCL) | Aluminium electrolytic 150 uF 16 V, 6.3 x 7.7 mm, automotive |
| 2 | C9, C10 | 0.1uF | generic |  | MLCC X7R, >= 16 V, divider filter |
| 2 | D1, D2 | SMCJ20A-TR | STMicroelectronics | [511-SMCJ20A-TR](https://www.mouser.de/ProductDetail/511-SMCJ20A-TR) | TVS diode 1500 W, 20 V standoff |
| 1 | IC1 | LMZM23601V5SILR | Texas Instruments | [595-LMZM23601V5SILR](https://www.mouser.de/ProductDetail/595-LMZM23601V5SILR) | Step-down power module 36 V in, 5 V / 1 A out |
| 1 | IC2 | LM74700QDBVRQ1 | Texas Instruments | [595-LM74700QDBVRQ1](https://www.mouser.de/ProductDetail/595-LM74700QDBVRQ1) | Ideal diode controller, reverse polarity protection, AEC-Q100 |
| 1 | IC3 | SHT31-DIS | Sensirion |  | Temperature and humidity sensor, I2C 0x44 (removed in rev 2) |
| 1 | IC4 | T-Call-A7670E V1.0 (with GNSS) | LILYGO |  | ESP32-WROVER-E + SIMCom A7670E LTE Cat-1 + GNSS, plugged in via pin headers |
| 1 | IC5 | SRV05-4MR6T1G | onsemi | [863-SRV05-4MR6T1G](https://www.mouser.de/ProductDetail/863-SRV05-4MR6T1G) | ESD protection for the ignition and battery sense inputs |
| 3 | J1, J2, J3 | 1711026 | Phoenix Contact | [651-1711026](https://www.mouser.de/ProductDetail/651-1711026) | PCB terminal block 2 pos, 24 A (BAT, IGN, OUT) |
| 1 | LS1 | CMI-9705-0580-SMT-TR | Same Sky | [490-CMI97050580SMTTR](https://www.mouser.de/ProductDetail/490-CMI97050580SMTTR) | Magnetic buzzer with driver, 5 V, 80 dB (removed in rev 2) |
| 2 | Q1, Q2 | CPC1017N | Littelfuse (IXYS) | [849-CPC1017N](https://www.mouser.de/ProductDetail/849-CPC1017N) | Solid state relay 60 V / 100 mA, presses the remote buttons |
| 1 | Q3 | STS7NF60L | STMicroelectronics | [511-STS7NF60L](https://www.mouser.de/ProductDetail/511-STS7NF60L) | N-MOSFET 60 V / 7.5 A, ideal diode pass element |
| 1 | Q4 | SI2302DDS-T1-GE3 | Vishay | [78-SI2302DDS-T1-GE3](https://www.mouser.de/ProductDetail/78-SI2302DDS-T1-GE3) | N-MOSFET 20 V, buzzer driver (removed in rev 2) |
| 2 | R1, R2 | 330 | generic |  | SSR LED current, 1 % |
| 1 | R3 | 1k | generic |  | MOSFET gate series resistor, 1 % |
| 3 | R4, R5, R11 | 100k | generic |  | Vibration pull-up, gate pull-down, battery divider low side, 1 % |
| 2 | R6, R7 | 10k | generic |  | I2C pull-ups, 1 % (not needed in rev 2 without IC3) |
| 1 | R8 | 100k | generic |  | Ignition divider high side, 1 % |
| 1 | R9 | 510k | generic |  | Battery divider high side, 1 % |
| 1 | R10 | 33k | generic |  | Ignition divider low side, 1 % |
| 2 | R12, R13 | 1k | generic |  | Series resistors into the ESD array, 1 % |
| 1 | S1 | HX0805-C2 | generic |  | SMD vibration / tilt switch, closes on shock |
| 1 | U1 | hz-hman-868blue-two-1p | ZANPIERO |  | Hörmann compatible 868.3 MHz rolling code transmitter, board removed from the housing (Amazon ASIN B0CPSMX7QT) |

Additionally needed: nano SIM with SMS (and data for later revisions), LTE and GNSS antennas for the T-Call, an inline fuse holder for the battery lead and wiring to the vehicle.

## Enclosure

![Enclosure](../docs/images/enclosure.png)

The housing in [`enclosure/`](enclosure) is made for the Kawasaki Ninja 400. Two parts, printed in PETG or ASA (PLA softens in the sun). The opening on the side gives access to the terminal blocks, the grid on the top lets the buzzer through.

| File | Part |
|---|---|
| `GATE_Ninja400_top.3mf` | lid with logo, buzzer grid and terminal opening |
| `GATE_Ninja400_bottom.3mf` | base |

## Standby current

Measured at 12 V on `BAT` with the ignition off, firmware 3.1 in deep sleep:

| Configuration | Current |
|---|---:|
| GATE board alone (T-Call removed) | 0.42 mA |
| GATE board with T-Call, deep sleep, modem powered down (`AT+CPOF`) | 2.3 mA |
| difference: the T-Call dev board | about 1.9 mA |

That is about 55 mAh per day or 1.7 Ah per month. A small motorcycle battery is noticeably drained after a few weeks of standing, so rev 2 has to get this down by an order of magnitude.

**Where it goes (estimated, not measured part by part):**

- **T-Call dev board, about 1.9 mA.** The ESP32 itself needs about 10 µA in deep sleep. The rest is the board around it: its own voltage regulation from 5 V, the USB serial converter, LEDs, and the A7670 which on the T-Call V1.0 has **no power switch**, it is only powered down by command and stays on the supply. None of this can be switched off by the firmware.
- **GATE board, 0.42 mA**, from the always-on parts:
  - LM74700 ideal diode controller, quiescent current in the order of 80 µA (datasheet typical).
  - LMZM23601 buck module without load.
  - The remote board, permanently on the 5 V rail.
  - Battery divider 510k / 100k: 12.6 V / 610 kΩ ≈ 21 µA.
  - The ignition divider draws nothing with the key off, the vibration pull-up only while the shock switch rests closed (3.3 V / 100 kΩ = 33 µA).

**Rev 2 measures:**

1. **No dev board.** ESP32 module (WROVER or ESP32-S3 with PSRAM) and the A7670E module directly on the GATE board. That removes the USB converter, LEDs and the second regulator from the standby path, USB only for flashing through a connector.
2. **Load switch for the modem supply.** The LTE module gets its supply only when it is needed (wake-up, alarm, ignition). Its rail is completely off while parked, including the leakage of the powered-down module. Bulk capacitor behind the switch with soft start, the A7670 pulls up to 2 A peaks.
3. **Switched battery divider.** High-side P-MOSFET (with a small N-MOSFET as driver) in front of the 510k / 100k divider, enabled by a GPIO only during the measurement. Saves the 21 µA. Alternative: much higher values (for example 2M / 390k) with a capacitor at the ADC pin for the sampling charge.
4. **Reverse polarity protection without quiescent current.** A P-MOSFET in the plus line (gate to ground through a resistor, Zener clamp gate to source) instead of the LM74700. Slightly higher loss than the ideal diode controller, which does not matter at GATE's current. Keep the TVS diode.
5. **Low-Iq buck.** A regulator chosen by its measured no-load input current at 12 V (low µA range), 3.3 V output directly for the ESP32. The modem gets its own rail behind the load switch (item 2).
6. **Switched supply for the remote board** (also needed for its factory reset, see [remote-learning.md](../docs/remote-learning.md)).
7. **Accelerometer instead of the ball switch.** A low power 3-axis accelerometer (for example LIS2DH12 or LIS3DH class, a few µA in low power mode) with its wake-on-motion interrupt on GPIO 33. Adjustable threshold and duration, reproducible sensitivity, independent of mounting orientation, and the firmware can read the actual movement to tell a bump from a bike being pushed away. Replaces S1 and its pull-up.
8. Remove SHT31 with its pull-ups and the buzzer with Q4.

Target for rev 2: well below 0.1 mA in standby with the board sleeping and the modem rail off.

## Known limitations of rev 1

- Standby current of 2.3 mA, mostly the dev board (see above).
- The ball type shock switch needs a hard hit and its very short contacts can be missed in deep sleep. Rework with a 100 nF capacitor, see [vibration sensor](#circuit-blocks). Rev 2 uses an accelerometer.
- The remote is permanently powered from the 5 V rail. It cannot be power cycled by the ESP32, which the factory reset of the remote needs, and its quiescent current adds to the standby budget.
- The remote LED is not read back, so the firmware cannot tell whether a learning sequence succeeded.
- The SHT31 and the buzzer have no real use and are dropped in rev 2.

See the [roadmap](../README.md#roadmap) for rev 2.
