// state.cpp
#include "state.h"
#include <sys/time.h>

RTC_DATA_ATTR uint32_t rtcBootCount = 0;
RTC_DATA_ATTR bool     rtcAlarmMode = false;
RTC_DATA_ATTR uint32_t rtcAlarmStartMin = 0, rtcAlarmSmsMin = 0, rtcAlarmMotionMin = 0;
RTC_DATA_ATTR uint8_t  rtcAlarmRetry = 0;
RTC_DATA_ATTR bool     rtcFixValid = false;
RTC_DATA_ATTR double   rtcLat = 0, rtcLon = 0;
RTC_DATA_ATTR int      rtcSats = 0;
RTC_DATA_ATTR uint8_t  rtcVibLoop = 0;
RTC_DATA_ATTR uint32_t rtcIgnOffMin = 0;
RTC_DATA_ATTR int32_t  rtcBalanceCent = -1;
RTC_DATA_ATTR uint32_t rtcBalCheckMin = 0, rtcBalWarnMin = 0;
RTC_DATA_ATTR bool     rtcLowBatt = false;
RTC_DATA_ATTR bool     rtcLowBattRecheck = false;
RTC_DATA_ATTR bool     rtcCovBad = false;
RTC_DATA_ATTR uint8_t  rtcNoNetCount = 0;
RTC_DATA_ATTR uint32_t rtcCovBadSinceMin = 0;
RTC_DATA_ATTR uint16_t rtcWakeTimer = 0, rtcWakeMotion = 0, rtcWakeIgnition = 0;
RTC_DATA_ATTR uint16_t rtcNoNetTotal = 0, rtcSmsHandled = 0, rtcSmsSentTotal = 0;
RTC_DATA_ATTR uint32_t rtcLastNetMin = 0, rtcLastSmsMin = 0;

GpsFix   lastFix;
volatile bool modemUp = false, simReady = false, netRegistered = false, gnssActive = false;
volatile int  netRssi = 99;
String   netOperator;

volatile bool ignitionOn = false;
volatile bool vibrationNow = false;
volatile uint32_t vibEvents = 0;
volatile uint32_t ignOnSince = 0;
bool     wokeByVib = false, wokeByIgn = false;

volatile float vbat = 0;
volatile float temperature = NAN, humidity = NAN;
bool     sht31Ok = false;

uint32_t trackInterval = 0, trackLast = 0;
String   trackTarget;

// The system clock is kept by the RTC timer through deep sleep, unlike
// millis() and esp_timer, which both restart at zero on every wake-up.
uint32_t totalMin()
{
  struct timeval tv;
  gettimeofday(&tv, nullptr);
  return (uint32_t)(tv.tv_sec / 60);
}

// Unique per chip, taken from the eFuse MAC.
String chipSerial()
{
  uint64_t mac = ESP.getEfuseMac();
  char b[16];
  snprintf(b, sizeof(b), "%04X%08lX", (unsigned)(uint16_t)(mac >> 32), (unsigned long)(uint32_t)mac);
  return String(b);
}

String bleName() { return "GATE_" + chipSerial(); }
