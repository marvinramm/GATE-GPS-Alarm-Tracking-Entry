# Operation

How GATE behaves with firmware 3.x. Build and flashing: [firmware/README.md](../firmware/README.md). BLE details: [ble-protocol.md](ble-protocol.md).

## States

| State | Behaviour |
|---|---|
| Ignition on | awake. Door remote fires (1 s press, 3 s pause) until the key goes off. BLE advertises as `GATE_<serial>`, modem registers and takes SMS commands, GNSS searches for a fix. |
| Key off | arming delay (default 15 min), then deep sleep (rev 1: 2.3 mA at 12 V, see [hardware](../hardware/README.md#standby-current)). The modem is switched off completely. |
| Shock while parked | wakes up and counts shocks for 10 s. A single bump goes back to sleep without powering the modem. Real movement starts the entry delay (default 3 min, turning the key cancels it), then the alarm SMS with a Google Maps link goes out and repeats every 5 min until the bike has been still for 15 min (hard limit 4 h). |
| Timer while parked | every 90 min: inbox check, credit check, kept messages are sent. Skipped completely with a low battery, and only every 12 h with bad coverage. |

GATE stays awake while a phone is connected over BLE, and goes to sleep 20 s after the last connection ends (key off).

## Low battery

Measured on every wake-up while parked, never while the engine runs.

1. Below the warning level (default 11.8 V, measured twice) GATE sends **one** SMS. Below the critical level (11.2 V) the same SMS says CRITICAL.
2. From then on the board no longer wakes up on the timer. Only motion and the ignition wake it, both cost nothing while it sleeps. No inbox checks, no further warnings.
3. After the next ride, GATE wakes up once 2 h after the key went off and measures the resting voltage. At 12.4 V or more the battery counts as charged and normal operation resumes. Otherwise it stays in the low battery state.

`LOWBATT RESET` (app or SMS) clears the state by hand.

## Coverage in the garage

Trying to register without coverage costs about 45 s of modem time per attempt. GATE avoids that on its own:

- **When the key goes off** the modem is still running from the ride. A failed registration or a signal of -103 dBm or weaker marks the parking spot as **bad coverage**.
- **Two failed registrations in a row** while parked do the same.
- With bad coverage the modem stays off while parked. The timer only wakes the board for a retry every 12 h (setting `covretry`, 0 = never).
- Messages that should go out meanwhile (low battery, end of an alarm) are kept in the **outbox** (RTC memory, up to 4) and sent with the next successful registration, usually when the bike leaves the garage. They start with `(delayed)`.
- **Alarm mode ignores all of this.** After a confirmed shock GATE always tries to report, because a moving bike may already be outside. Without coverage it retries after 5, 10, 20 and then every 30 min, as long as the alarm runs.
- The state clears with the first successful registration, or with `COVERAGE RESET`.

## App

The Android app (see [app/](../app)) connects over BLE while GATE is awake: speed, satellites, battery, coverage and alarm state, controls for every command, all settings, a live log tab with filters, device information and the firmware update.

Pairing: the first connection asks for the 6 digit PIN (`DEF_BLE_PIN`, changeable in the settings). Only paired phones can read or control anything. `BLE FORGET` removes all paired phones.

## Firmware update

Use `GATE_vX.Y.Z.bin` from the release, never the `_full` image. In the app: Device → Firmware update, pick the file. Over BLE this takes a few minutes, keep the phone close.

GATE checks the image and restarts with it. A broken or wrong file is refused and the old firmware stays active. The door remote keeps working during the update.

## SMS commands

Send to the number of the SIM in GATE. Only the admin number is accepted, case does not matter.

| Command | Action |
|---|---|
| `HELP` | list of commands |
| `STATUS` | ignition, battery, signal, credit, GNSS, BLE name |
| `LOC` | position as a Google Maps link |
| `TRACK <min>` / `TRACK OFF` | position every `<min>` minutes / stop |
| `GPS ON` / `GPS OFF` | GNSS receiver |
| `ALARM ON` / `ALARM OFF` | start / stop the theft alarm |
| `GATE`, `SW2` | press remote button 1 / 2 |
| `BUZZER` | 2 s beep |
| `BALANCE` | prepaid credit |
| `LOWBATT RESET`, `COVERAGE RESET` | clear the low battery or coverage state |
| `SLEEP`, `REBOOT` | deep sleep now / restart |

The app has additionally `GATE AUTO` / `GATE STOP`, `LOCATE`, `MODEM ON`, `TESTSMS`, `BLE FORGET` and `FACTORY`.

## Settings

| Setting | Default | Meaning |
|---|---|---|
| Admin number | placeholder | receives all messages, the only number allowed to send commands |
| SIM PIN | empty | entered once per start, never twice (no PUK risk) |
| BLE PIN | `123456` | pairing PIN, active after a restart |
| Shocks | 3 | edges inside 10 s that count as theft |
| Entry delay | 180 s | grace time after a confirmed shock |
| Arming delay | 15 min | no alarm right after the key goes off |
| Alarm interval / end | 5 / 15 min | report interval, end after this long without motion |
| Inbox check | 90 min | timer interval while parked |
| Coverage retry | 12 h | timer interval with bad coverage, 0 = never |
| Battery warning / critical | 11.8 / 11.2 V | thresholds |
| Door remote on ignition | on | automatic start with the key |

## Serial console

115200 baud, one line per event with time since boot and a tag (`INFO`, `WARN`, `SMS`, `GNSS`, `BLE`, ...). The same lines appear in the Log tab of the app.

While parked GATE sleeps and BLE is off, so nothing can be watched live. The lines written while the ignition is off are kept in RTC memory (last 40) and appear at the top of the log after the next key on, marked with the boot number and their age, for example:

```
00:00:00 INFO --- while parked, last 6 lines (#boot, age) ---
00:00:00 WARN #42 -12 min: woke on motion
00:00:00 VIB  #42 -12 min: motion, watching for 10 s
00:00:00 WARN #42 -12 min: motion confirmed, 3 shocks
00:00:00 INFO --- now ---
```

## Testing the shock sensor

1. **Key on:** every shock shows up live in the Log tab as `VIB shock, total n` and in the status as the shock counter. If nothing appears when you tap the housing, check the line `pin test ... shock x/100 low` after a power-up: `100/100` means the pin is stuck low, `0/100` with no shocks means the switch does not close (try another orientation).
2. **Parked:** set the arming delay to 0 for the test. Turn the key off and disconnect the app, GATE sleeps about 20 s later. Wait a few more seconds, then shake: at least the number of shocks set in *Shocks* (default 3) within 10 s, the waking shock counts as the first. After the entry delay (default 3 min) the alarm SMS goes out. Turn the key on and read the parked history in the log.

