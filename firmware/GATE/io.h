// io.h: ignition, shock sensor, buzzer and the door remote
#pragma once
#include <Arduino.h>

void ioInit();                 // safe output levels, first thing after reset
bool readIgnition();           // debounced
bool readVibration();          // true while the shock contact is closed
void vibIrqStart();            // count every shock edge by interrupt
void vibIrqStop();             // before deep sleep (RTC takes the pin)
uint32_t vibEdges();           // edges counted since boot
bool ignitionInterrupt();      // true once when the key is turned during a wait
void pinSelfTest();

void buzzerOn(uint32_t ms);
void buzzerOff();
void buzzerTick();
bool buzzerActive();

// ---- door remote ----
// Runs in its own task on core 1 with a priority far above everything
// else on that core. BLE lives on core 0,
// so neither a connection nor an upload can delay or stretch a press.
void gateInit();
void gateAutoStart(const char *why);   // repeat 1 s press / 3 s pause
void gateAutoStop();
bool gateAutoRunning();
void gatePress(uint8_t button);        // one press of button 1 or 2
uint32_t gatePulseCount();
