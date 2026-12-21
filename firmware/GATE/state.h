// state.h: values shared between the modules
#pragma once
#include <Arduino.h>
#include "config.h"

struct GpsFix {
  bool     valid   = false;
  bool     fromRtc = false;   // restored after sleep, not measured now
  double   lat = 0, lon = 0;
  float    alt = 0, speedKmh = 0, hdop = 0;
  int      sats = 0;
  String   utc;
  uint32_t stamp = 0;
};

// ---- survives deep sleep (RTC memory) ----
extern uint32_t rtcBootCount;
extern bool     rtcAlarmMode;
extern uint32_t rtcAlarmStartMin, rtcAlarmSmsMin, rtcAlarmMotionMin;
extern uint8_t  rtcAlarmRetry;
extern bool     rtcFixValid;
extern double   rtcLat, rtcLon;
extern int      rtcSats;
extern uint8_t  rtcVibLoop;
extern uint32_t rtcIgnOffMin;
extern int32_t  rtcBalanceCent;
extern uint32_t rtcBalCheckMin, rtcBalWarnMin;
// low battery latch: one SMS, then no timer wake-ups until the battery recovers
extern bool     rtcLowBatt;
extern bool     rtcLowBattRecheck;   // one resting check after a ride
// coverage at the parking spot
extern bool     rtcCovBad;
extern uint8_t  rtcNoNetCount;
extern uint32_t rtcCovBadSinceMin;
// statistics
extern uint16_t rtcWakeTimer, rtcWakeMotion, rtcWakeIgnition;
extern uint16_t rtcNoNetTotal, rtcSmsHandled, rtcSmsSentTotal;
extern uint32_t rtcLastNetMin, rtcLastSmsMin;

// ---- runtime ----
extern GpsFix   lastFix;
extern volatile bool modemUp, simReady, netRegistered, gnssActive;
extern volatile int  netRssi;            // CSQ value, 99 = unknown
extern String   netOperator;

extern volatile bool ignitionOn;
extern volatile bool vibrationNow;
extern volatile uint32_t vibEvents;
extern volatile uint32_t ignOnSince;     // millis, 0 while off
extern bool     wokeByVib, wokeByIgn;

extern volatile float vbat;
extern volatile float temperature, humidity;   // NAN without sensor
extern bool     sht31Ok;

extern uint32_t trackInterval, trackLast;
extern String   trackTarget;

// minutes since the first power-up, keeps counting through deep sleep
uint32_t totalMin();
String   chipSerial();
String   bleName();
