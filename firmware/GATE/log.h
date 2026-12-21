// log.h: serial console plus a ring buffer for the app
#pragma once
#include <Arduino.h>

#define LOG_LINES 120
#define LOG_WIDTH 100

void   logInit();
void   logLine(const char *tag, const String &msg);
inline void logInfo(const String &m) { logLine("INFO", m); }
inline void logOk  (const String &m) { logLine(" OK ", m); }
inline void logWarn(const String &m) { logLine("WARN", m); }
inline void logErr (const String &m) { logLine("ERR ", m); }
inline void logSms (const String &m) { logLine("SMS ", m); }
inline void logGps (const String &m) { logLine("GNSS", m); }
inline void logVib (const String &m) { logLine("VIB ", m); }
inline void logBle (const String &m) { logLine("BLE ", m); }

void     logReplayHistory();             // parked lines from RTC memory into the log
uint32_t logHead();                       // number of lines written so far
bool     logGet(uint32_t index, char *out, size_t len);   // false if overwritten
String   oneLine(String s);
String   jsonEscape(const char *p);
