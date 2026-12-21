# Changelog

## Hardware

### rev 1 (schematic v22, layout v40)

First revision. Carrier board for the LILYGO T-Call A7670 V1.0 with automotive supply, reverse polarity protection,
ignition and battery sensing, shock sensor, SHT31, buzzer and a built-in 868.3 MHz remote.

## Firmware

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
