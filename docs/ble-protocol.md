# BLE protocol

GATE firmware 3.x exposes one GATT service. Since 3.1.0 BLE is the only way to reach GATE locally (no Wi-Fi, no web interface). The Android app in [`app/`](../app) and any other client use it the same way. All text is UTF-8, all structured values are JSON.

## Advertising

- Name: `GATE_<serial>`, where `<serial>` is the 12 hex digit chip serial from the eFuse MAC, for example `GATE_A1B2C3D4E5F6`.
- The service UUID below is included in the advertising packet, so scanners can filter on it.
- GATE only advertises while it is awake: ignition on, alarm running, or a short wake-up. In deep sleep there is no radio at all.

## Security

Every characteristic needs an **authenticated, bonded link** (LE Secure Connections, MITM protection). GATE has display only IO capability with a static 6 digit passkey:

- default `DEF_BLE_PIN` in `firmware/GATE/config.h` (123456 in the public code, change it before flashing)
- changeable in the settings (`blepin`), takes effect after a restart
- `BLE FORGET` deletes all bonds, every phone has to pair again

The app calls `createBond()` right after connecting. Android then shows its pairing dialog and the user enters the passkey. Bonds survive restarts and deep sleep.

## UUIDs

Base: `4741544x-0000-4c2b-9f1d-6a7e5a3b00xx` (`47415445` is "GATE" in ASCII).

| Name | UUID | Properties | Content |
|---|---|---|---|
| Service | `47415445-0000-4c2b-9f1d-6a7e5a3b0001` | | |
| STATUS | `47415445-0000-4c2b-9f1d-6a7e5a3b0002` | read, notify | live data, JSON, notified once per second while subscribed |
| COMMAND | `47415445-0000-4c2b-9f1d-6a7e5a3b0003` | write | command text, see below |
| RESPONSE | `47415445-0000-4c2b-9f1d-6a7e5a3b0004` | read, notify | result of COMMAND and SETTINGS writes, JSON |
| SETTINGS | `47415445-0000-4c2b-9f1d-6a7e5a3b0005` | read, write | settings, JSON |
| INFO | `47415445-0000-4c2b-9f1d-6a7e5a3b0006` | read | device information, JSON |
| LOG | `47415445-0000-4c2b-9f1d-6a7e5a3b0007` | read, notify | one log line per notification, plain text |
| OTA_CONTROL | `47415445-0000-4c2b-9f1d-6a7e5a3b0008` | read, write, notify | firmware update control, text in, JSON out |
| OTA_DATA | `47415445-0000-4c2b-9f1d-6a7e5a3b0009` | write | firmware image chunks, raw bytes |

The client should request an MTU of 517 right after connecting. GATE accepts it, which allows 512 byte values. All JSON documents stay below 512 bytes.

RESPONSE, LOG and OTA_CONTROL can also be read, the value has no meaning, use the notifications. Firmware 3.0.0 lacked these three characteristics because of a library bug; fixed in 3.0.1.

## STATUS

```json
{"speed":0.0,"fix":false,"gnss":false,"sats":0,"lat":0.0,"lon":0.0,"hdop":0.0,
 "batt":12.61,"battLow":11.8,"battCrit":11.2,
 "ign":true,"net":true,"rssi":-85,"alarm":false,"gate":true,"busy":false,
 "cov":"ok","lowBatt":false,"outbox":0,"up":123,"boot":17,"vib":3,"fw":"3.1.0"}
```

| Key | Meaning |
|---|---|
| `speed` | km/h from GNSS |
| `fix` | current GNSS fix (not a stored one) |
| `gnss` | GNSS receiver powered |
| `sats`, `lat`, `lon`, `hdop` | GNSS data, `lat`/`lon` are 0 without any fix |
| `batt`, `battLow`, `battCrit` | battery voltage and the two thresholds in V |
| `ign` | ignition on |
| `net`, `rssi` | registered in the mobile network, signal in dBm (0 = unknown) |
| `alarm` | theft alarm running |
| `gate` | door remote firing automatically |
| `busy` | a queued command is still running |
| `cov` | coverage at the parking spot: `ok`, `bad` (no tries until the bike moves) |
| `lowBatt` | low battery latched: one SMS was sent, timer wake-ups are off |
| `outbox` | SMS waiting for coverage |
| `up`, `boot`, `vib`, `fw` | seconds awake, boot counter, shock events since boot, firmware version |

## COMMAND and RESPONSE

Write the command as text, case insensitive. The result arrives as a RESPONSE notification:

```json
{"cmd":"GATE","ok":true,"msg":"door pulse sent"}
```

Commands that need the modem (GNSS, SMS, balance) are queued and can take up to a minute. `busy` in STATUS is true meanwhile. Only one queued command at a time, a second one is answered with `{"ok":false,"msg":"busy"}`.

| Command | Action |
|---|---|
| `GATE` | one press of remote button 1 |
| `SW2` | one press of remote button 2 |
| `GATE AUTO` / `GATE STOP` | start / stop the repeating door pulses |
| `BUZZER` | 2 s beep |
| `GPS ON` / `GPS OFF` | GNSS receiver |
| `LOCATE` | wait up to 30 s for a fix |
| `ALARM ON` / `ALARM OFF` | arm / clear the theft alarm |
| `MODEM ON` | power up the modem and register |
| `BALANCE` | prepaid credit over USSD |
| `TESTSMS` | send a status SMS to the admin number |
| `LOWBATT RESET` | clear the low battery latch |
| `COVERAGE RESET` | forget the bad coverage state |
| `BLE FORGET` | delete all bonded phones |
| `SLEEP` | deep sleep now (ignition must be off) |
| `REBOOT` | restart |
| `FACTORY` | clear all settings and restart |

## SETTINGS

Read returns all settings. Write a JSON object with the keys to change, missing keys stay as they are. The result arrives on RESPONSE as `{"cmd":"SETTINGS","ok":true,"msg":"saved"}`.

```json
{"admin":"+49...","pin":"","blepin":"123456",
 "vibev":3,"entry":180,"armdel":15,"asms":5,"aquiet":15,"check":90,"covretry":12,
 "battlo":11.8,"battcr":11.2,"gauto":true}
```

| Key | Range | Meaning |
|---|---|---|
| `admin` | text | phone number that may send SMS commands and receives all messages |
| `pin` | 4 to 8 digits or empty | SIM PIN |
| `blepin` | exactly 6 digits | BLE passkey, active after restart |
| `vibev` | 1 to 10 | shocks inside 10 s that count as theft |
| `entry` | 0 to 900 s | entry delay before the alarm goes off |
| `armdel` | 0 to 240 min | no alarm this long after the ignition goes off |
| `asms` | 1 to 60 min | report interval while the alarm runs |
| `aquiet` | 1 to 240 min | alarm clears after this long without motion |
| `check` | 15 to 720 min | inbox check interval while parked |
| `covretry` | 0 to 168 h | with bad coverage, try again after this long (0 = only when the bike moves) |
| `battlo`, `battcr` | 9 to 13 V | low and critical battery threshold |
| `gauto` | bool | fire the door remote automatically with the ignition on |

## INFO

```json
{"serial":"A1B2C3D4E5F6","fw":"3.1.0","build":"Dec 21 2026 18:00:00","hw":"rev 1",
 "cores":2,"heap":142,"sketch":1650,"free":1920,
 "wkTimer":12,"wkMotion":3,"wkIgn":20,"nonet":2,"smsIn":4,"smsOut":7,
 "lastNet":35,"lastSms":120,"uptime":5400}
```

`heap`, `sketch`, `free` in kB. `lastNet`, `lastSms` in minutes ago, -1 if never. `uptime` in minutes since the first power-up.

## LOG

After subscribing, GATE sends the last 30 lines, then every new line as it is written. Lines are cut at the negotiated MTU.

Line format: `HH:MM:SS TAG message`, time since boot, the tag is four characters wide: `INFO`, ` OK `, `WARN`, `ERR `, `SMS `, `GNSS`, `VIB `, `BLE `.

```
00:00:03  OK  BLE advertising as GATE_A1B2C3D4E5F6
```

## Firmware update

Since firmware 3.1.0 this is the only way to update GATE without a cable.

Use the plain application image (`GATE_vX.Y.Z.bin`). The merged image for an empty board is rejected.

1. Write `BEGIN <size>` to OTA_CONTROL, size in bytes. Answer: `{"ota":"ready","chunk":508}` or `{"ota":"error","msg":"..."}`.
2. Write the image in order to OTA_DATA, at most `chunk` bytes per write (never more than 512, the ATT limit for an attribute value), as **write with response**. The response is the flow control, the next chunk may only follow after it.
3. Every 64 kB GATE notifies `{"ota":"progress","bytes":65536}`.
4. Write `END`. GATE verifies the image and answers `{"ota":"done"}`, then restarts after one second. On a bad image it answers `{"ota":"error","msg":"..."}` and keeps the old firmware.
5. `ABORT` cancels at any time.

The door remote keeps working during an update. It runs in its own task on the other CPU core.
