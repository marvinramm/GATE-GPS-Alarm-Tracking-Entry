// log.cpp
#include "log.h"
#include "config.h"

static char     ring[LOG_LINES][LOG_WIDTH];
static volatile uint32_t head = 0;
static SemaphoreHandle_t mux = nullptr;

void logInit() { if (!mux) mux = xSemaphoreCreateMutex(); }

static String stamp()
{
  uint32_t s = millis() / 1000;
  char b[12];
  snprintf(b, sizeof(b), "%02lu:%02lu:%02lu", (unsigned long)(s / 3600), (unsigned long)(s / 60 % 60),
           (unsigned long)(s % 60));
  return String(b);
}

void logLine(const char *tag, const String &msg)
{
  String line = stamp() + " " + tag + " " + msg;
  if (mux && xSemaphoreTake(mux, pdMS_TO_TICKS(50)) == pdTRUE) {
    strlcpy(ring[head % LOG_LINES], line.c_str(), LOG_WIDTH);
    head = head + 1;
    SerialMon.println(line);
    xSemaphoreGive(mux);
  } else {
    SerialMon.println(line);
  }
}

uint32_t logHead() { return head; }

bool logGet(uint32_t index, char *out, size_t len)
{
  if (index >= head || head - index > LOG_LINES) return false;
  bool ok = false;
  if (mux && xSemaphoreTake(mux, pdMS_TO_TICKS(50)) == pdTRUE) {
    if (index < head && head - index <= LOG_LINES) { strlcpy(out, ring[index % LOG_LINES], len); ok = true; }
    xSemaphoreGive(mux);
  }
  return ok;
}

String oneLine(String s)
{
  s.replace("\r", " "); s.replace("\n", " ");
  while (s.indexOf("  ") >= 0) s.replace("  ", " ");
  s.trim();
  if (s.length() > 90) s = s.substring(0, 87) + "...";
  return s;
}

String jsonEscape(const char *p)
{
  String o; o.reserve(strlen(p) + 8);
  for (; *p; p++) {
    if (*p == '"' || *p == '\\') { o += '\\'; o += *p; }
    else if ((uint8_t)*p >= 0x20) o += *p;
  }
  return o;
}
