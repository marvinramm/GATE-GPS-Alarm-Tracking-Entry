// log.cpp
#include "log.h"
#include "config.h"
#include "state.h"

// ---- parked history ----
// The RAM ring is lost in deep sleep. Lines written while the ignition is
// off (motion wake-ups, timer checks, low battery, sleep) also go into this
// small ring in RTC memory, so the app shows them after the next key on.
struct HistLine { uint32_t min; uint16_t boot; char tag[5]; char msg[58]; };
static const uint8_t HIST_LINES = 40;
RTC_DATA_ATTR static HistLine rtcHist[HIST_LINES];
RTC_DATA_ATTR static uint32_t rtcHistHead = 0;
static bool replaying = false;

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

static void histAdd(const char *tag, const String &msg)
{
  HistLine &h = rtcHist[rtcHistHead % HIST_LINES];
  h.min = totalMin();
  h.boot = (uint16_t)rtcBootCount;
  strlcpy(h.tag, tag, sizeof(h.tag));
  strlcpy(h.msg, msg.c_str(), sizeof(h.msg));
  rtcHistHead = rtcHistHead + 1;
}

void logLine(const char *tag, const String &msg)
{
  if (!replaying && !ignitionOn) histAdd(tag, msg);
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

void logReplayHistory()
{
  uint32_t n = rtcHistHead < HIST_LINES ? rtcHistHead : HIST_LINES;
  if (!n) return;
  uint32_t now = totalMin();
  replaying = true;
  logLine("INFO", "--- while parked, last " + String(n) + " lines (#boot, age) ---");
  for (uint32_t i = rtcHistHead - n; i < rtcHistHead; i++) {
    const HistLine &h = rtcHist[i % HIST_LINES];
    uint32_t age = now >= h.min ? now - h.min : 0;
    String a = age >= 120 ? String(age / 60) + " h" : String(age) + " min";
    char tag[5]; strlcpy(tag, h.tag, sizeof(tag));
    logLine(tag, "#" + String(h.boot) + " -" + a + ": " + String(h.msg));
  }
  logLine("INFO", "--- now ---");
  replaying = false;
}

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
