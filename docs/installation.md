# Installation

From the parts on the bench to a working GATE on the bike. All files come from the [latest release](../../../releases/latest).

1. [Flash the firmware](#1-flash-the-firmware)
2. [Install the app](#2-install-the-app)
3. [First setup](#3-first-setup)
4. [Wiring on the bike](#4-wiring-on-the-bike)
5. [Updates](#5-updates)
6. [Troubleshooting](#6-troubleshooting)

## 1. Flash the firmware

Needed once for a new board, and once when coming from firmware 2.x (the partition table changed). Every later update works without a cable, see [5. Updates](#5-updates).

**Prepare the board**

- Take the LILYGO T-Call off the GATE board, or at least disconnect `BAT` and `IGN`. Then only USB powers it and nothing feeds back into the 5 V module.
- Insert the SIM later, it is not needed for flashing.
- Connect the T-Call to the computer with a USB C data cable (charging-only cables do not work).

### Option A: in the browser (no installation)

Works in **Chrome or Edge** on Windows, Linux and macOS. Firefox and Safari cannot access serial ports.

1. Download `GATE_vX.Y.Z_full.bin` from the release.
2. Open **https://espressif.github.io/esptool-js/**
3. Under *Program*, set the baud rate to **460800** and click **Connect**. Pick the serial port of the board:
   Linux `ttyACM0` or `ttyUSB0`, Windows `COMx`, macOS `cu.usbserial-…` or `cu.wchusbserial…`.
4. Enter flash address **`0x0`** and choose the `_full.bin` file.
5. Click **Program** and wait for 100 %.
6. Press the reset button of the T-Call or unplug USB for a moment.

The full image overwrites the whole flash, old settings are gone afterwards.

### Option B: command line

```bash
pip install esptool
esptool --chip esp32 --port /dev/ttyACM0 write_flash 0x0 GATE_vX.Y.Z_full.bin
```

On Windows use the port name, for example `--port COM5`.

### Check that it runs (optional)

Open a serial monitor at 115200 baud (Arduino IDE, or the *Console* tab of the web flasher). After a reset GATE prints lines like:

```
00:00:00 INFO GATE 3.0.0, GATE_A1B2C3D4E5F6, boot 1
00:00:00 INFO cold start
```

`GATE_A1B2C3D4E5F6` is the Bluetooth name of your board.

## 2. Install the app

The app is not in the Play Store yet. It is installed directly from the APK, Android 8 or newer.

1. On the phone, download `GATE-app-vX.Y.Z.apk` from the release (GitHub app or browser, logged in while the repository is private).
2. Tap the downloaded file. Android asks to allow installing apps from this source: **Settings → Allow from this source**, back, **Install**.
3. If Play Protect warns about an unknown app: **More details → Install anyway**. The app is signed by the author but not distributed through the Play Store.
4. Start **GATE** and allow **Nearby devices** (Bluetooth). Android 11 and older ask for location instead, which Android needs for Bluetooth scanning. The app does not use the location.

Updates of the app: install the newer APK over the old one, the settings stay.

## 3. First setup

GATE only has Bluetooth while it is awake. On the bench it is awake for the first minutes after power on. On the bike, turn the key.

1. Open the app. **GATE_…** appears in the list, tap it.
2. Android shows a pairing request. Enter the PIN **123456**.
3. Open **Settings** and set at least:
   - **Admin number**: your mobile number in international format (`+49…`). Only this number can send SMS commands, and all messages go to it.
   - **SIM PIN**: the PIN of the SIM, or leave it empty if the PIN is disabled on the card. GATE tries the PIN only once per start, so a wrong PIN never locks the SIM.
   - **Wi-Fi password**: a new one, at least 8 characters.
   - **BLE PIN**: a new 6 digit PIN. It takes effect after a restart (Control → Restart). Your phone stays paired.
4. Save. Insert the SIM (power off), mount the T-Call back on the GATE board.

Without the app, the same settings are on the web page: connect the phone to the Wi-Fi **GATE-Ninja** (password `change-me`) and open **http://192.168.4.1** → Settings.

Test from the phone: send the SMS `STATUS` to the number of the SIM in GATE. The answer comes within a minute while GATE is awake, otherwise with the next wake-up.

## 4. Wiring on the bike

| Terminal | Connect to |
|---|---|
| `BAT +` / `BAT -` | battery, **with an inline fuse (2 to 3 A) close to the battery** |
| `IGN +` / `IGN -` | a line that carries 12 V only with the ignition on |
| `OUT +` / `OUT -` | optional accessories, switched with the ignition (for example a wireless phone charger) |

- The board has no fuse of its own. The fuse protects the wiring, not only the board.
- The ZANPIERO remote board has to learn the code of your original Hörmann remote before it is soldered onto GATE. See the manual of the remote and [remote-learning.md](remote-learning.md).
- Place the housing so the LTE and GNSS antennas are not covered by metal.

After installation, turn the key: the door remote starts, the app connects, and the status page shows ignition ON. Turn the key off: after the arming delay (15 min) GATE goes to sleep.

## 5. Updates

Use **`GATE_vX.Y.Z.bin`** (without `_full`) for all updates from firmware 3.0 on. Turn the key so GATE is awake.

- **App:** Device → Firmware update → pick the file → Start. Keep the phone close to the bike. Over Bluetooth it takes a few minutes.
- **Web page:** connect to the GATE Wi-Fi, open `http://192.168.4.1` → Settings → Firmware update. Much faster than Bluetooth.

GATE checks the file and restarts with the new firmware. A wrong or broken file is refused and the old firmware stays active. The door remote keeps working during the update. Settings are kept.

## 6. Troubleshooting

| Problem | Solution |
|---|---|
| Web flasher: Connect shows no port | Other cable (data, not charging only). Windows: install the USB serial driver (CH9102/CH340 or CP210x, depending on the board). Linux: `sudo usermod -aG dialout $USER`, then log out and in again. |
| Web flasher: connects but fails to start | Hold **BOOT**, press **RESET**, release **BOOT**, click Connect again. |
| App finds no GATE | GATE sleeps: turn the key. Bluetooth and Nearby devices permission on? |
| Pairing fails | Wrong PIN. In Android Bluetooth settings, forget **GATE_…**, then connect again from the app. After `BLE FORGET` every phone has to pair again. |
| No SMS answer | SIM PIN, credit and admin number correct? In a garage without coverage GATE does not try at all. The status shows **Coverage: bad**, messages wait in the outbox. |
| Update over the app refused | Use `GATE_vX.Y.Z.bin`, not the `_full` file. Coming from 2.x the first update must be the full image over USB. |
