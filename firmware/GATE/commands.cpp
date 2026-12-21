// commands.cpp
#include "commands.h"
#include "config.h"
#include "state.h"
#include "log.h"
#include "io.h"
#include "modem.h"
#include "power.h"
#include "radio.h"
#include "sensors.h"

static SemaphoreHandle_t qMux = nullptr;
static String  qCmd;               // queued command, empty when free
static CmdSrc  qSrc;
static KVList  qKv;
static bool    qIsSettings = false;
static String  lastReply;
static volatile bool qBusy = false;   // read from core 0 without the lock

void commandsInit() { qMux = xSemaphoreCreateMutex(); }

static void reply(const String &cmd, CmdSrc src, bool ok, const String &msg)
{
  if (qMux) xSemaphoreTake(qMux, portMAX_DELAY);
  lastReply = msg;
  if (qMux) xSemaphoreGive(qMux);
  if (src == SRC_BLE) bleRespond(cmd, ok, msg);
  logInfo(cmd + ": " + msg);
}

String commandLastReply()
{
  if (qMux) xSemaphoreTake(qMux, portMAX_DELAY);
  String r = lastReply;
  if (qMux) xSemaphoreGive(qMux);
  return r;
}

bool commandBusy() { return qBusy; }

// Door remote and buzzer never wait for the main loop.
static bool runInstant(const String &c, CmdSrc src)
{
  if (c == "GATE" || c == "DOOR") { gatePress(1);  reply(c, src, true, "door pulse sent"); return true; }
  if (c == "SW2")                 { gatePress(2);  reply(c, src, true, "button 2 sent"); return true; }
  if (c == "GATE AUTO")           { gateAutoStart("app or web"); reply(c, src, true, "door remote repeating"); return true; }
  if (c == "GATE STOP")           { gateAutoStop(); reply(c, src, true, "door remote stopped"); return true; }
  if (c == "BUZZER" || c == "BEEP") { buzzerOn(2000); reply(c, src, true, "buzzer 2 s"); return true; }
  return false;
}

bool commandSubmit(const String &raw, CmdSrc src)
{
  String c = raw; c.trim(); c.toUpperCase();
  if (!c.length()) return false;
  if (runInstant(c, src)) return true;
  bool ok = false;
  xSemaphoreTake(qMux, portMAX_DELAY);
  if (!qBusy) { qCmd = c; qSrc = src; qBusy = true; ok = true; }
  xSemaphoreGive(qMux);
  if (!ok) reply(c, src, false, "busy");
  return ok;
}

bool settingsSubmit(const KVList &kv, CmdSrc src)
{
  bool ok = false;
  xSemaphoreTake(qMux, portMAX_DELAY);
  if (!qBusy) { qKv = kv; qIsSettings = true; qSrc = src; qBusy = true; ok = true; }
  xSemaphoreGive(qMux);
  if (!ok) reply("SETTINGS", src, false, "busy");
  return ok;
}

// ---- texts ----
String positionText()
{
  GpsFix f;
  bool fresh = gnssActive && queryGnss(f);
  if (fresh) { lastFix = f; storeFix(f); }
  if (!lastFix.valid) return gnssActive ? "No GPS fix yet. Try again in a minute." : "GNSS is off. Send GPS ON.";
  String s;
  if (lastFix.fromRtc && !fresh) s += "Last position before sleep\n";
  else if (!fresh) s += "Last position (" + String((millis() - lastFix.stamp) / 60000UL) + " min ago)\n";
  else s += "Current position\n";
  s += mapsLink(lastFix) + "\n";
  s += "Sat " + String(lastFix.sats) + " | HDOP " + String(lastFix.hdop, 1) +
       " | " + String(lastFix.speedKmh, 0) + " km/h";
  if (lastFix.utc.length()) s += "\n" + lastFix.utc + " UTC";
  return s;
}

String statusText()
{
  modemRefreshSignal();
  sensorsSample();
  String s = "GATE " FW_VERSION "\n";
  s += "Ignition " + String(ignitionOn ? "ON" : "off") + " | Alarm " + String(rtcAlarmMode ? "ON" : "off") + "\n";
  s += "Batt " + String((float)vbat, 2) + " V";
  if (rtcLowBatt) s += " LOW (latched)";
  s += "\n";
  if (sht31Ok && !isnan(temperature)) s += String((float)temperature, 1) + " C | " + String((float)humidity, 0) + " % RH\n";
  s += "Net " + String(netRssi == 99 ? String("?") : String(-113 + 2 * netRssi) + " dBm") + " " + netOperator + "\n";
  s += "Credit " + balanceString() + "\n";
  s += "GNSS " + String(gnssActive ? (lastFix.valid && !lastFix.fromRtc ? String(lastFix.sats) + " sat" : String("no fix")) : String("off"));
  s += " | Shocks " + String(vibEvents) + "\nBLE " + bleName();
  return s;
}

String alarmText()
{
  String s = "ALARM! Motion with the ignition off.\n" + positionText();
  s += "\nBatt " + String((float)vbat, 2) + " V\nSend ALARM OFF to stop.";
  return s;
}

static String helpText()
{
  return "GATE commands\nLOC | STATUS\nTRACK <min> / TRACK OFF\nGPS ON / OFF\nALARM ON / OFF\n"
         "GATE | SW2 | BUZZER\nWIFI ON / OFF\nBALANCE | SLEEP | REBOOT";
}

// ---- the command set, core 1 ----
static String execute(const String &c, bool &ok, CmdSrc src, const String &from)
{
  ok = true;
  if (c == "LOC" || c == "POS" || c == "WHERE" || c == "?") {
    if (!gnssActive) { gnssPower(true); waitForFix(GNSS_TIMEOUT_MS); }
    return positionText();
  }
  if (c == "STATUS" || c == "INFO") return statusText();
  if (c == "HELP") return helpText();
  if (c.startsWith("TRACK")) {
    String a = c.substring(5); a.trim();
    if (a == "OFF" || a == "0") { trackInterval = 0; return "Tracking off."; }
    uint32_t m = (a == "ON" || a == "") ? 5 : constrain(a.toInt(), 1, 1440);
    trackInterval = m * 60000UL; trackTarget = from.length() ? from : cfg.admin; trackLast = millis();
    if (!gnssActive) gnssPower(true);
    return "Tracking on, every " + String(m) + " min.";
  }
  if (c == "GPS ON")  { if (!modemUp) modemBegin(); ok = gnssPower(true); return ok ? "GNSS on" : "GNSS start failed"; }
  if (c == "GPS OFF") { gnssPower(false); return "GNSS off"; }
  if (c == "LOCATE")  { if (!modemUp) modemBegin(); ok = waitForFix(30000); return ok ? "fix acquired" : "no fix yet"; }
  if (c == "ALARM ON") {
    rtcAlarmMode = true; rtcAlarmStartMin = rtcAlarmMotionMin = totalMin(); rtcAlarmRetry = 0;
    if (modemUp && !gnssActive) gnssPower(true);
    return "Alarm ON, reports every " + String(cfg.alarmSmsMin) + " min.";
  }
  if (c == "ALARM OFF") { rtcAlarmMode = false; return "Alarm OFF."; }
  if (c == "MODEM ON")  { ok = modemBegin(); return ok ? "modem registered" : "no coverage"; }
  if (c == "BALANCE" || c == "CREDIT") {
    if (!modemBegin()) { ok = false; return "no coverage"; }
    String r = queryBalance();
    ok = r.length() > 0;
    return ok ? (rtcBalanceCent >= 0 ? "Credit: " + balanceString() : "Reply: " + oneLine(r)) : String("balance query failed");
  }
  if (c == "TESTSMS") {
    if (!modemBegin()) { ok = false; return "no coverage"; }
    ok = sendSms(cfg.admin, statusText());
    return ok ? "status sent by SMS" : "SMS failed";
  }
  if (c == "WIFI ON")  { wifiStart(); return "Wi-Fi on: " + cfg.wifiSsid + " http://192.168.4.1"; }
  if (c == "WIFI OFF") { wifiStop(); return "Wi-Fi off"; }
  if (c == "LOWBATT RESET")  { rtcLowBatt = false; rtcLowBattRecheck = false; return "low battery latch cleared"; }
  if (c == "COVERAGE RESET") { rtcCovBad = false; rtcNoNetCount = 0; return "coverage state cleared"; }
  if (c == "BLE FORGET")     { bleForgetAll(); return "all paired phones removed"; }
  if (c == "SLEEP") {
    if (readIgnition()) { ok = false; return "ignition is on, no sleep"; }
    if (src == SRC_BLE) bleRespond(c, true, "going to sleep");
    if (src == SRC_SMS) sendSms(from, "Going to sleep.");
    delay(500);
    goToSleep(parkedWakeMinutes());
    ok = false; return "sleep refused";
  }
  if (c == "REBOOT" || c == "RESET") {
    if (src == SRC_BLE) bleRespond(c, true, "restarting");
    if (src == SRC_SMS) sendSms(from, "Restarting.");
    delay(800); ESP.restart();
  }
  if (c == "FACTORY") {
    settingsFactoryReset();
    if (src == SRC_BLE) bleRespond(c, true, "settings cleared, restarting");
    delay(800); ESP.restart();
  }
  ok = false;
  return src == SRC_SMS ? "Unknown command.\n" + helpText() : String("unknown command");
}

void commandRun()
{
  if (!qBusy) return;
  String c; CmdSrc src; KVList kv; bool isSet;
  xSemaphoreTake(qMux, portMAX_DELAY);
  c = qCmd; src = qSrc; isSet = qIsSettings;
  if (isSet) kv = qKv;
  xSemaphoreGive(qMux);
  if (!c.length() && !isSet) return;

  if (isSet) {
    bool ok;
    String msg = settingsApply(kv, ok);
    reply("SETTINGS", src, ok, msg);
  } else {
    bool ok;
    String msg = execute(c, ok, src, "");
    reply(c, src, ok, oneLine(msg));
  }
  xSemaphoreTake(qMux, portMAX_DELAY);
  qCmd = ""; qIsSettings = false; qKv.clear(); qBusy = false;
  xSemaphoreGive(qMux);
}

void handleSmsCommand(const String &from, const String &body)
{
  String c = body; c.trim(); c.toUpperCase();
  logSms("command \"" + c + "\"");
  if (!sameNumber(from, cfg.admin)) { logWarn("sender is not the admin number, ignored"); return; }
  if (c == "GATE" || c == "DOOR" || c == "SW2" || c == "BUZZER" || c == "BEEP") {
    runInstant(c, SRC_SMS);
    sendSms(from, c == "SW2" ? "Button 2 sent." : (c.startsWith("B") ? "Buzzer 2 s." : "Door pulse sent."));
    return;
  }
  bool ok;
  String r = execute(c, ok, SRC_SMS, from);
  sendSms(from, r);
}

// ---- JSON for the app and the web interface (core 0, cached values only) ----
String statusJson()
{
  bool fix = lastFix.valid && !lastFix.fromRtc;
  String j = "{";
  j += "\"speed\":" + String(fix ? lastFix.speedKmh : 0, 1);
  j += ",\"fix\":" + String(fix ? "true" : "false");
  j += ",\"gnss\":" + String(gnssActive ? "true" : "false");
  j += ",\"sats\":" + String(lastFix.valid ? lastFix.sats : 0);
  j += ",\"lat\":" + String(lastFix.lat, 6);
  j += ",\"lon\":" + String(lastFix.lon, 6);
  j += ",\"hdop\":" + String(lastFix.hdop, 1);
  j += ",\"temp\":" + (sht31Ok && !isnan(temperature) ? String((float)temperature, 1) : String("null"));
  j += ",\"hum\":" + (sht31Ok && !isnan(humidity) ? String((float)humidity, 1) : String("null"));
  j += ",\"batt\":" + String((float)vbat, 2);
  j += ",\"battLow\":" + String(cfg.battLow, 1);
  j += ",\"battCrit\":" + String(cfg.battCrit, 1);
  j += ",\"ign\":" + String(ignitionOn ? "true" : "false");
  j += ",\"net\":" + String(netRegistered ? "true" : "false");
  j += ",\"rssi\":" + String(netRssi == 99 ? 0 : -113 + 2 * netRssi);
  j += ",\"alarm\":" + String(rtcAlarmMode ? "true" : "false");
  j += ",\"gate\":" + String(gateAutoRunning() ? "true" : "false");
  j += ",\"busy\":" + String(commandBusy() ? "true" : "false");
  j += ",\"cov\":\"" + String(rtcCovBad ? "bad" : "ok") + "\"";
  j += ",\"lowBatt\":" + String(rtcLowBatt ? "true" : "false");
  j += ",\"outbox\":" + String(outboxCount());
  j += ",\"wifi\":" + String(wifiActive() ? "true" : "false");
  j += ",\"up\":" + String(millis() / 1000);
  j += ",\"boot\":" + String(rtcBootCount);
  j += ",\"vib\":" + String(vibEvents);
  j += ",\"fw\":\"" FW_VERSION "\"}";
  return j;
}

String infoJson()
{
  uint32_t now = totalMin();
  String j = "{";
  j += "\"serial\":\"" + chipSerial() + "\"";
  j += ",\"fw\":\"" FW_VERSION "\",\"build\":\"" __DATE__ " " __TIME__ "\",\"hw\":\"" HW_REVISION "\"";
  j += ",\"cores\":" + String(ESP.getChipCores());
  j += ",\"heap\":" + String(ESP.getFreeHeap() / 1024);
  j += ",\"sketch\":" + String(ESP.getSketchSize() / 1024);
  j += ",\"free\":" + String(ESP.getFreeSketchSpace() / 1024);
  j += ",\"sht31\":" + String(sht31Ok ? "true" : "false");
  j += ",\"wkTimer\":" + String(rtcWakeTimer);
  j += ",\"wkMotion\":" + String(rtcWakeMotion);
  j += ",\"wkIgn\":" + String(rtcWakeIgnition);
  j += ",\"nonet\":" + String(rtcNoNetTotal);
  j += ",\"smsIn\":" + String(rtcSmsHandled);
  j += ",\"smsOut\":" + String(rtcSmsSentTotal);
  j += ",\"lastNet\":" + String(rtcLastNetMin ? (int32_t)(now - rtcLastNetMin) : -1);
  j += ",\"lastSms\":" + String(rtcLastSmsMin ? (int32_t)(now - rtcLastSmsMin) : -1);
  j += ",\"uptime\":" + String(now);
  j += "}";
  return j;
}
