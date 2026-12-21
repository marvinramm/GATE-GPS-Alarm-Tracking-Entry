# Changelog

## Hardware

### rev 1 (schematic v22, layout v40)

First revision. Carrier board for the LILYGO T-Call A7670 V1.0 with automotive supply, reverse polarity protection,
ignition and battery sensing, shock sensor, SHT31, buzzer and a built-in 868.3 MHz remote.

## App

### 1.2.1

- First release built and signed by GitHub Actions (same key as before, installs over 1.2.0).
- Phones only (ARM 32 and 64 bit): the APK is 32 MB instead of 50 MB.

### 1.2.0

- **New languages**: French, Spanish, Italian, Dutch and Polish, next to English and German.
- **Language picker**: translate icon in the app bar of the scan screen and of the connected pages. Choose the system
  language (default) or one of the seven languages, shown in its own name. The choice is stored on the phone and
  applies at once, no connected GATE needed.

### 1.1.1

- Firmware update over BLE failed with "data longer than allowed (514 > 512)". Chunks are now limited to 512 bytes,
  the largest attribute value BLE allows.

### 1.1.0

- For firmware 3.1: Wi-Fi settings, Wi-Fi commands and temperature / humidity removed.
- **Log tab**: the live log of GATE has its own tab with filters (errors, warnings, SMS, GNSS, BLE, motion),
  colours by severity, auto scroll with pause, copy and share.
- The device page keeps device information and the firmware update.

### 1.0.1

- Pairing: the bond state of Android decides whether pairing worked, and the first read after a fresh pairing is
  retried instead of removing the new bond right away. Error messages say which step failed.

### 1.0.0

First version of the Android app: BLE scan for `GATE_<serial>`, pairing with PIN, live data, control, settings,
device information with live log and firmware update over BLE.

## Firmware

### 3.2.1

- No functional change to 3.2.0. First release built by GitHub Actions (ESP32 core 4.0.0).
- Hardware docs: measured standby current, shock switch rework (100 nF) and the rev 2 plans.

### 3.2.0

- **Parked history in the log.** Lines written while the ignition is off (motion wake-ups with the number of shocks,
  false alarms, timer checks, low battery, sleep) are kept in RTC memory (last 40 lines) and shown at the top of
  the log after the next key on, with boot number and age. Before, everything that happened while parked was lost
  in deep sleep, so a motion test could not be checked in the app.

### 3.1.2

- The OTA chunk size reported to the app is limited to 512 bytes (ATT limit). Firmware 3.1.1 reported 514 with an
  MTU of 517, which Android refuses.

### 3.1.1

- **Shock sensor counted by interrupt.** The switch closes for a few milliseconds only, polling every 20 ms missed
  most shocks. Every edge is now counted (bounce within 15 ms counts once), and the shock that woke GATE counts as
  the first one. With the ignition on, shocks appear in the log as `VIB shock, total n`.

### 3.1.0

- **Wi-Fi removed completely**: no access point, no web interface. Everything works over BLE with the app,
  including the firmware update. Less code (1.31 MB instead of 1.93 MB), less attack surface, less current
  while the ignition is on.
- Settings `ssid`, `wpass`, `wifiign` and the SMS commands `WIFI ON` / `WIFI OFF` are gone.
- **Temperature and humidity sensor (SHT31) no longer used**, also on rev 1 boards. STATUS keys `temp` / `hum`
  and INFO key `sht31` are gone. The I2C pins stay unused.
- Same partition table as 3.0.x: update from 3.0.1 over the app.

### 3.0.1

- **BLE fix:** the characteristics RESPONSE, LOG and OTA_CONTROL were missing. The BLE library of core 4.0 silently
  drops a characteristic that has a read permission without the Read property, so the app found the service but
  aborted the connection right after pairing. They are now readable, and missing characteristics are logged.
- The subscription descriptors (CCCD) are created with the authenticated permission. The library added them open,
  which let an unpaired phone subscribe to the status and the log.
- A SIM waiting for its PIN no longer marks the parking spot as "bad coverage".
- Web log page: no more duplicated lines when the board answers slowly.

### 3.0.0

Rewritten from scratch, split into modules (`io`, `modem`, `power`, `commands`, `radio`, `ota`, `settings`, ...).
**Needs one USB flash of the full image when coming from 2.x**, the partition table changed (two 1.94 MB app slots).

- **BLE** for the new app: GATT service with status, commands, settings, device info, live log and firmware
  update. Advertises as `GATE_<chip serial>`, only paired phones (6 digit PIN, LE Secure Connections) get access.
- **Low battery:** one SMS below the warning level instead of one every few hours. After that no timer wake-ups
  at all, only motion and ignition. One resting voltage check 2 h after each ride rearms it once the battery is
  charged (12.4 V).
- **Coverage detection:** a parking spot without coverage is detected when the key goes off (no registration or
  -103 dBm and weaker) or after two failed registrations. The modem then stays off while parked, with an optional
  retry every 12 h. Messages wait in an outbox in RTC memory and go out with the next registration. The theft
  alarm always tries, with retries after 5, 10, 20 and 30 min.
- **Door remote** in its own high priority task on core 1, Wi-Fi, web and BLE on core 0. No radio activity can
  delay or stretch a press. Hardware timer as second safety net.
- **Firmware update** over BLE or Wi-Fi with an image check, wrong files (full image, bootloader) are refused.
- Time keeping through deep sleep with the RTC clock, the arming delay now works across sleeps.
- Settings: BLE PIN, coverage retry, Wi-Fi on ignition, arming delay and alarm end now also editable.
- SHT31 is detected at boot, the firmware runs on boards without it (rev 2).
- Commands from SMS, app and web share one implementation.

### 2.7.1

- Comments corrected for the ignition divider fitted on rev 1 (100k over 33k).
- Unused siren output on GPIO 2 removed (SMS `SIREN`, web button, alarm hook). GPIO 2 is not connected on rev 1.

### 2.7

- Web interface: the menu now always starts closed.

### 2.6

- SMS inbox: after attaching to the network the modem now listens at least 25 s (up to 60 s). Messages waiting at the
  SMSC arrive 10 to 30 s after attach, the old 8 s window missed them on every wake-up.
- Wake-up statistics in the web interface.
- Inbox check interval raised from 60 to 90 min.

### 2.5

- Remote button released by a hardware timer, so the press is limited even while the main loop waits for a long AT
  command. Hard limit 1.5 s, pause at least 3 s, so the transmitter can't enter its learning mode.
- Log ring buffer readable in the web interface.
- Web commands are queued and executed on core 1.

### 2.4

- Web update rejects merged, bootloader and partition images, which would brick the board.
- Door pulse as a state machine instead of a blocking delay.
- Heap watchdog: the access point is shed first when memory runs low.
- Short first sleep after a cold start.

### 2.3

- Firmware update over the web interface.
- Elapsed time based on `esp_timer`, so the arming delay is no longer skipped after an early wake-up.
- Turning the key breaks out of long waits immediately. Door remote and web interface come up before the modem.

### 2.2

- Dual core: web interface, sensor and battery on core 0, modem and alarm logic on core 1, I2C mutex.
- Web pages moved into `pages.h`, settings page with arming delay, entry delay and battery thresholds.
- Battery readings ignored while cranking.

### 2.0

- First version with web interface and settings stored in flash.
