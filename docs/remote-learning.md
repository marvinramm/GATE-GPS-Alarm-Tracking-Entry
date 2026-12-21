# Teaching the remote a new code (planned for rev 2)

Today the remote board inside GATE has to be programmed before it is soldered in: take the new transmitter, copy the code of the original Hörmann remote, then build it into the board. Rev 2 moves this into GATE itself. The ESP32 already presses the two buttons through solid state relays, so it can also play the button sequences that put the transmitter into its learning mode. Hold the original remote next to the board, start the learning from the app or by SMS, done.

## Sequences of the ZANPIERO transmitter

Used remote: ZANPIERO 868.3 MHz, Hörmann compatible, 2 buttons, rolling code (blue LED), [Amazon B0CPSMX7QT](https://www.amazon.de/dp/B0CPSMX7QT). The steps below come from the manufacturer description and user reports and still have to be verified on the bench.

**Copy a code from an original remote** (per button)

1. Press and hold the target button (for example S1).
2. While holding it, press the other button (S2) three times. The LED lights up red for about 10 s.
3. Release all buttons.
4. Hold the original remote as close as possible to the left side of the transmitter and press its button until the LED flashes red and blue alternately and then fast blue.

A variant from user reports: hold both buttons until the LED flashes, release only the lower one, press it three times, then release the upper one. Both variants should be implemented and selectable.

**Factory reset** (new random codes for all buttons)

1. Disconnect the supply for 10 s.
2. Hold one button and reconnect the supply.
3. The LED flashes slowly blue for 4 s, fast blue for 2 s, then stays on. Release the button.

## What rev 2 needs for this

| Requirement | Hardware change |
|---|---|
| Factory reset needs a power cycle with a held button | switchable supply for the remote (load switch on a GPIO). Also removes its quiescent current from the standby budget |
| Know whether learning worked | read back the remote LED (one GPIO, or an optocoupler across the LED) |
| Exact timing | the existing hardware timer of the door pulse, extended to sequences. The 1.5 s safety limit stays for normal operation and is only lifted inside a learning sequence |

## Firmware plan

- Sequence engine: a list of steps `(buttons, state, duration)` played by the hardware timer, so nothing depends on the main loop.
- Commands `LEARN 1` / `LEARN 2` (SMS and BLE) and `REMOTE RESET`, each with a confirmation step.
- Timeout and abort: if the LED does not confirm within the window, release everything and report the failure.
