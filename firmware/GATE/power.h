// power.h: deep sleep, wake sources and the low battery logic
#pragma once
#include <Arduino.h>

void     powerPinsAfterWake();     // release the RTC pads from the last sleep
// Minutes until the next timer wake-up while parked, 0 means no timer at
// all (low battery latched, or bad coverage without retry).
uint32_t parkedWakeMinutes();
// Goes to deep sleep. minutes 0 = only motion and ignition wake the board.
// Returns only when the sleep was refused because the key is on.
void     goToSleep(uint32_t minutes);
// Parked battery check: one SMS below the threshold, then the latch.
void     checkBatteryParked();
