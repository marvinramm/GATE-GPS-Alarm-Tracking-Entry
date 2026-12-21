# Firmware

`firmware/GATE/GATE.ino` with the web pages in `pages.h`. Plain Arduino, no external libraries: the modem runs on AT commands, the sensor on raw `Wire`.

## Build and flash

Arduino IDE with the ESP32 core:

| Setting | Value |
|---|---|
| Board | ESP32 Dev Module |
| PSRAM | Enabled |
| Flash size | 4 MB |
| Partition scheme | Default 4MB with spiffs (needs two app slots for the web update) |
| Upload speed | 115200 |

Before the first install, set the defaults at the top of `GATE.ino`:

| Constant | Meaning |
|---|---|
| `DEF_ADMIN_NUMBER` | your phone number. Only this number may send commands |
| `DEF_SIM_PIN` | SIM PIN, or empty if the PIN is disabled |
| `DEF_WIFI_SSID` / `DEF_WIFI_PASS` | access point of the web interface, password with at least 8 characters |
| `VBAT_CAL` / `VBAT_OFFSET` | trim of the battery reading against a multimeter |
| `VIB_MIN_EVENTS` | sensitivity of the shock sensor |
| `BAL_USSD` | USSD code for the prepaid balance (operator specific) |

These are defaults only. Everything can be changed later in the web interface and is stored in flash.

Later updates go through the web interface: export the compiled binary (*Sketch → Export compiled binary*) and upload `GATE.ino.bin`. Never upload the merged, bootloader or partition images, the firmware rejects them.

## Operating modes

| State | Behaviour |
|---|---|
| Ignition on | stays awake, accepts SMS commands, starts the Wi-Fi access point and fires the garage door remote in a fixed rhythm (1 s press, at least 3 s pause) |
| Ignition off | arming delay (default 15 min), then deep sleep at roughly 0.3 mA |
| Shock detected | wakes up and watches the sensor for 10 s. Only `VIB_MIN_EVENTS` shocks inside that window count. A false alarm never powers up the modem |
| Confirmed motion | entry delay (default 3 min) while modem and GNSS warm up. Turning the key cancels. Then an alarm SMS with a Google Maps link, repeated every 5 min until 15 min without motion (hard limit 4 h) |
| Every 90 min | short wake-up, inbox check only |
| No coverage | back to sleep after 45 s, after three failures the pause grows to 120 min (underground garages) |

The battery is checked on every wake-up. Below 11.8 V (warning) or 11.2 V (critical) an SMS goes out, readings during cranking are ignored.

The remote press is hard limited by a hardware timer. Holding a button of the transmitter for more than about 3 s puts it into its learning mode, so the firmware can never hold it that long by accident.

## SMS commands

Send to the number of the SIM in the board, case insensitive. Only the admin number is accepted.

| Command | Action |
|---|---|
| `HELP` | list of commands |
| `STATUS` | ignition, battery, temperature, humidity, signal, GNSS, prepaid balance, alarm state |
| `LOC` | current position as a Google Maps link |
| `TRACK <min>` / `TRACK OFF` | send the position every `<min>` minutes / stop |
| `GPS ON` / `GPS OFF` | power the GNSS receiver up or down |
| `ALARM ON` / `ALARM OFF` | theft tracking mode (stays awake and reports) / back to normal |
| `GATE` | one garage door pulse |
| `SW2` | press the second remote button |
| `BUZZER` | short beep |
| `WIFI ON` / `WIFI OFF` | start or stop the web interface |
| `BALANCE` | query the prepaid credit over USSD |
| `SLEEP` | deep sleep now |
| `REBOOT` | restart |

## Web interface

With the ignition on the board opens a Wi-Fi access point. Connect the phone and open `http://192.168.4.1`.

- **Home:** speed, temperature, humidity, satellites, battery voltage, link to Maps
- **Settings:** admin number, SIM PIN, Wi-Fi, alarm sensitivity, entry and arming delay, check interval, battery thresholds, automatic door opener
- **Device:** chip serial, free heap and flash, build, wake-up statistics, live log
- **Update:** firmware upload

The access point shuts down after 10 minutes without a client, it costs 60 to 80 mA while it runs.

## Dual core

Core 1 runs the Arduino loop: modem, GNSS, SMS, alarm logic, door remote. Core 0 runs a background task for the web interface, the sensor and the battery measurement. The I2C bus is shared through a mutex, the AT layer stays on core 1 only.

## Serial output

115200 baud, plain text for the Arduino Serial Monitor. For a real terminal (tio, picocom, screen) set `UI_ANSI` and `UI_STICKY_BAR` to 1 for colours and a status bar.
