# Operation

How GATE behaves with firmware 3.x. Build and flashing: [firmware/README.md](../firmware/README.md). BLE details: [ble-protocol.md](ble-protocol.md).

## States

| State | Behaviour |
|---|---|
| Ignition on | awake. Door remote fires (1 s press, 3 s pause) until the key goes off. BLE advertises as `GATE_<serial>`, Wi-Fi access point starts (optional), modem registers and takes SMS commands, GNSS searches for a fix. |
| Key off | arming delay (default 15 min), then deep sleep at roughly 0.3 mA. The modem is switched off completely. |
| Shock while parked | wakes up and counts shocks for 10 s. A single bump goes back to sleep without powering the modem. Real movement starts the entry delay (default 3 min, turning the key cancels it), then the alarm SMS with a Google Maps link goes out and repeats every 5 min until the bike has been still for 15 min (hard limit 4 h). |
| Timer while parked | every 90 min: inbox check, credit check, kept messages are sent. Skipped completely with a low battery, and only every 12 h with bad coverage. |

GATE stays awake while a phone is connected over BLE or Wi-Fi, and goes to sleep 20 s after the last connection ends (key off).

## Low battery

Measured on every wake-up while parked, never while the engine runs.

1. Below the warning level (default 11.8 V, measured twice) GATE sends **one** SMS. Below the critical level (11.2 V) the same SMS says CRITICAL.
2. From then on the board no longer wakes up on the timer. Only motion and the ignition wake it, both cost nothing while it sleeps. No inbox checks, no further warnings.
3. After the next ride, GATE wakes up once 2 h after the key went off and measures the resting voltage. At 12.4 V or more the battery counts as charged and normal operation resumes. Otherwise it stays in the low battery state.

`LOWBATT RESET` (app, web, SMS) clears the state by hand.

## Coverage in the garage

Trying to register without coverage costs about 45 s of modem time per attempt. GATE avoids that on its own:

- **When the key goes off** the modem is still running from the ride. A failed registration or a signal of -103 dBm or weaker marks the parking spot as **bad coverage**.
- **Two failed registrations in a row** while parked do the same.
- With bad coverage the modem stays off while parked. The timer only wakes the board for a retry every 12 h (setting `covretry`, 0 = never).
- Messages that should go out meanwhile (low battery, end of an alarm) are kept in the **outbox** (RTC memory, up to 4) and sent with the next successful registration, usually when the bike leaves the garage. They start with `(delayed)`.
- **Alarm mode ignores all of this.** After a confirmed shock GATE always tries to report, because a moving bike may already be outside. Without coverage it retries after 5, 10, 20 and then every 30 min, as long as the alarm runs.
- The state clears with the first successful registration, or with `COVERAGE RESET`.

## App

The Android app (see [app/](../app)) connects over BLE while GATE is awake. It shows the same as the web page: speed, satellites, battery, coverage and alarm state, controls for every command, all settings, device information, the live log and the firmware update.

Pairing: the first connection asks for the 6 digit PIN (`DEF_BLE_PIN`, changeable in the settings). Only paired phones can read or control anything. `BLE FORGET` removes all paired phones.

## Web interface

With the ignition on GATE opens a Wi-Fi access point (`DEF_WIFI_SSID`). Connect the phone and open `http://192.168.4.1`. Pages: live data, control, log, settings with device information and firmware upload. The access point shuts down after 10 min without a client.

## Firmware update

Use `GATE_vX.Y.Z.bin` from the release, never the `_full` image.

- **App:** Device → Firmware update, pick the file. Over BLE this takes a few minutes.
- **Web:** Settings → Firmware update, pick the file. Over Wi-Fi it is much faster.

GATE checks the image and restarts with it. A broken or wrong file is refused and the old firmware stays active. The door remote keeps working during the update.

## SMS commands

Send to the number of the SIM in GATE. Only the admin number is accepted, case does not matter.

| Command | Action |
|---|---|
| `HELP` | list of commands |
| `STATUS` | ignition, battery, temperature, signal, credit, GNSS, BLE name |
| `LOC` | position as a Google Maps link |
| `TRACK <min>` / `TRACK OFF` | position every `<min>` minutes / stop |
| `GPS ON` / `GPS OFF` | GNSS receiver |
| `ALARM ON` / `ALARM OFF` | start / stop the theft alarm |
| `GATE`, `SW2` | press remote button 1 / 2 |
| `BUZZER` | 2 s beep |
| `WIFI ON` / `WIFI OFF` | access point |
| `BALANCE` | prepaid credit |
| `LOWBATT RESET`, `COVERAGE RESET` | clear the low battery or coverage state |
| `SLEEP`, `REBOOT` | deep sleep now / restart |

The app and the web page have additionally `GATE AUTO` / `GATE STOP`, `LOCATE`, `MODEM ON`, `TESTSMS`, `BLE FORGET` and `FACTORY`.

## Settings

| Setting | Default | Meaning |
|---|---|---|
| Admin number | placeholder | receives all messages, the only number allowed to send commands |
| SIM PIN | empty | entered once per start, never twice (no PUK risk) |
| Wi-Fi name / password | `GATE-Ninja` / placeholder | access point |
| BLE PIN | `123456` | pairing PIN, active after a restart |
| Shocks | 3 | edges inside 10 s that count as theft |
| Entry delay | 180 s | grace time after a confirmed shock |
| Arming delay | 15 min | no alarm right after the key goes off |
| Alarm interval / end | 5 / 15 min | report interval, end after this long without motion |
| Inbox check | 90 min | timer interval while parked |
| Coverage retry | 12 h | timer interval with bad coverage, 0 = never |
| Battery warning / critical | 11.8 / 11.2 V | thresholds |
| Door remote / Wi-Fi on ignition | on / on | automatic start with the key |

## Serial console

115200 baud, one line per event with time since boot and a tag (`INFO`, `WARN`, `SMS`, `GNSS`, `BLE`, ...). The same lines appear in the app and on the web log page.
