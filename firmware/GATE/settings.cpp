// settings.cpp
#include "settings.h"
#include "config.h"
#include "log.h"
#include <Preferences.h>

Settings cfg;
static Preferences prefs;
// The web server and BLE read the settings on core 0 while core 1 may
// change them, so String members are only touched under this lock.
static SemaphoreHandle_t cfgMux = nullptr;
struct CfgLock {
  CfgLock()  { if (cfgMux) xSemaphoreTake(cfgMux, portMAX_DELAY); }
  ~CfgLock() { if (cfgMux) xSemaphoreGive(cfgMux); }
};

static void defaults()
{
  cfg.admin = DEF_ADMIN_NUMBER; cfg.simPin = DEF_SIM_PIN;
  cfg.wifiSsid = DEF_WIFI_SSID; cfg.wifiPass = DEF_WIFI_PASS;
  cfg.blePin = DEF_BLE_PIN;
  cfg.checkMin = DEF_CHECK_MIN; cfg.covRetryH = DEF_COV_RETRY_H;
  cfg.vibEvents = DEF_VIB_EVENTS;
  cfg.entryDelayS = DEF_ENTRY_DELAY_S; cfg.armDelayMin = DEF_ARM_DELAY_MIN;
  cfg.alarmSmsMin = DEF_ALARM_SMS_MIN; cfg.alarmQuietMin = DEF_ALARM_QUIET_MIN;
  cfg.battLow = DEF_BATT_LOW_V; cfg.battCrit = DEF_BATT_CRIT_V;
  cfg.gateAuto = DEF_GATE_AUTO; cfg.wifiOnIgn = DEF_WIFI_ON_IGN;
}

void settingsLoad()
{
  if (!cfgMux) cfgMux = xSemaphoreCreateMutex();
  CfgLock lock;
  defaults();
  prefs.begin("gate3", true);
  cfg.admin         = prefs.getString("admin", cfg.admin);
  cfg.simPin        = prefs.getString("pin", cfg.simPin);
  cfg.wifiSsid      = prefs.getString("ssid", cfg.wifiSsid);
  cfg.wifiPass      = prefs.getString("wpass", cfg.wifiPass);
  cfg.blePin        = prefs.getUInt("blepin", cfg.blePin);
  cfg.checkMin      = prefs.getUInt("check", cfg.checkMin);
  cfg.covRetryH     = prefs.getUInt("covretry", cfg.covRetryH);
  cfg.vibEvents     = prefs.getUChar("vibev", cfg.vibEvents);
  cfg.entryDelayS   = prefs.getUInt("entry", cfg.entryDelayS);
  cfg.armDelayMin   = prefs.getUInt("armdel", cfg.armDelayMin);
  cfg.alarmSmsMin   = prefs.getUInt("asms", cfg.alarmSmsMin);
  cfg.alarmQuietMin = prefs.getUInt("aquiet", cfg.alarmQuietMin);
  cfg.battLow       = prefs.getFloat("battlo", cfg.battLow);
  cfg.battCrit      = prefs.getFloat("battcr", cfg.battCrit);
  cfg.gateAuto      = prefs.getBool("gauto", cfg.gateAuto);
  cfg.wifiOnIgn     = prefs.getBool("wifiign", cfg.wifiOnIgn);
  prefs.end();
  if (cfg.wifiPass.length() < 8) cfg.wifiPass = DEF_WIFI_PASS;
  if (cfg.blePin > 999999) cfg.blePin = DEF_BLE_PIN;
}

void settingsSave()
{
  prefs.begin("gate3", false);
  prefs.putString("admin", cfg.admin);
  prefs.putString("pin", cfg.simPin);
  prefs.putString("ssid", cfg.wifiSsid);
  prefs.putString("wpass", cfg.wifiPass);
  prefs.putUInt("blepin", cfg.blePin);
  prefs.putUInt("check", cfg.checkMin);
  prefs.putUInt("covretry", cfg.covRetryH);
  prefs.putUChar("vibev", cfg.vibEvents);
  prefs.putUInt("entry", cfg.entryDelayS);
  prefs.putUInt("armdel", cfg.armDelayMin);
  prefs.putUInt("asms", cfg.alarmSmsMin);
  prefs.putUInt("aquiet", cfg.alarmQuietMin);
  prefs.putFloat("battlo", cfg.battLow);
  prefs.putFloat("battcr", cfg.battCrit);
  prefs.putBool("gauto", cfg.gateAuto);
  prefs.putBool("wifiign", cfg.wifiOnIgn);
  prefs.end();
  logOk("settings saved");
}

void settingsFactoryReset()
{
  CfgLock lock;
  prefs.begin("gate3", false);
  prefs.clear();
  prefs.end();
  defaults();
  logWarn("settings cleared");
}

static bool isTrue(const String &v) { return v == "1" || v == "true" || v == "on"; }
static bool allDigits(const String &v)
{
  if (!v.length()) return false;
  for (unsigned i = 0; i < v.length(); i++) if (!isDigit(v[i])) return false;
  return true;
}

String settingsApply(const KVList &kv, bool &ok)
{
  CfgLock lock;
  ok = true;
  String bad;
  uint8_t changed = 0;
  for (auto &p : kv) {
    const String &k = p.first;
    String v = p.second; v.trim();
    bool good = true;
    if      (k == "admin")   { if (v.length() >= 6 && v.length() <= 20) cfg.admin = v; else good = false; }
    else if (k == "pin")     { if (!v.length() || (allDigits(v) && v.length() >= 4 && v.length() <= 8)) cfg.simPin = v; else good = false; }
    else if (k == "ssid")    { if (v.length() >= 1 && v.length() <= 32) cfg.wifiSsid = v; else good = false; }
    else if (k == "wpass")   { if (v.length() >= 8 && v.length() <= 63) cfg.wifiPass = v; else good = false; }
    else if (k == "blepin")  { if (v.length() == 6 && allDigits(v)) cfg.blePin = v.toInt(); else good = false; }
    else if (k == "vibev")   cfg.vibEvents     = constrain(v.toInt(), 1, 10);
    else if (k == "entry")   cfg.entryDelayS   = constrain(v.toInt(), 0, 900);
    else if (k == "armdel")  cfg.armDelayMin   = constrain(v.toInt(), 0, 240);
    else if (k == "asms")    cfg.alarmSmsMin   = constrain(v.toInt(), 1, 60);
    else if (k == "aquiet")  cfg.alarmQuietMin = constrain(v.toInt(), 1, 240);
    else if (k == "check")   cfg.checkMin      = constrain(v.toInt(), 15, 720);
    else if (k == "covretry")cfg.covRetryH     = constrain(v.toInt(), 0, 168);
    else if (k == "battlo")  cfg.battLow       = constrain(v.toFloat(), 9.0f, 13.0f);
    else if (k == "battcr")  cfg.battCrit      = constrain(v.toFloat(), 9.0f, 13.0f);
    else if (k == "gauto")   cfg.gateAuto      = isTrue(v);
    else if (k == "wifiign") cfg.wifiOnIgn     = isTrue(v);
    else continue;                         // unknown keys are ignored
    if (good) changed++;
    else { ok = false; bad += (bad.length() ? ", " : "") + k; }
  }
  if (cfg.battCrit > cfg.battLow) cfg.battCrit = cfg.battLow;
  if (changed) settingsSave();
  if (!ok) return "rejected: " + bad;
  return changed ? "saved" : "nothing changed";
}

static String q(const String &s) { return "\"" + jsonEscape(s.c_str()) + "\""; }

String settingsJson()
{
  CfgLock lock;
  char pin[8]; snprintf(pin, sizeof(pin), "%06lu", (unsigned long)cfg.blePin);
  String j = "{";
  j += "\"admin\":" + q(cfg.admin);
  j += ",\"pin\":" + q(cfg.simPin);
  j += ",\"ssid\":" + q(cfg.wifiSsid);
  j += ",\"wpass\":" + q(cfg.wifiPass);
  j += ",\"blepin\":\"" + String(pin) + "\"";
  j += ",\"vibev\":" + String(cfg.vibEvents);
  j += ",\"entry\":" + String(cfg.entryDelayS);
  j += ",\"armdel\":" + String(cfg.armDelayMin);
  j += ",\"asms\":" + String(cfg.alarmSmsMin);
  j += ",\"aquiet\":" + String(cfg.alarmQuietMin);
  j += ",\"check\":" + String(cfg.checkMin);
  j += ",\"covretry\":" + String(cfg.covRetryH);
  j += ",\"battlo\":" + String(cfg.battLow, 1);
  j += ",\"battcr\":" + String(cfg.battCrit, 1);
  j += ",\"gauto\":" + String(cfg.gateAuto ? "true" : "false");
  j += ",\"wifiign\":" + String(cfg.wifiOnIgn ? "true" : "false");
  j += "}";
  return j;
}

// ---- flat JSON ----
static void skipWs(const String &s, unsigned &i) { while (i < s.length() && isspace((unsigned char)s[i])) i++; }

static bool readString(const String &s, unsigned &i, String &out)
{
  if (i >= s.length() || s[i] != '"') return false;
  i++;
  out = "";
  while (i < s.length() && s[i] != '"') {
    char c = s[i++];
    if (c == '\\' && i < s.length()) {
      char e = s[i++];
      if (e == 'n') out += '\n'; else if (e == 't') out += '\t';
      else if (e == 'u' && i + 4 <= s.length()) { out += '?'; i += 4; }
      else out += e;
    } else out += c;
  }
  if (i >= s.length()) return false;
  i++;
  return true;
}

bool jsonFlatParse(const String &s, KVList &out)
{
  unsigned i = 0;
  skipWs(s, i);
  if (i >= s.length() || s[i] != '{') return false;
  i++;
  for (;;) {
    skipWs(s, i);
    if (i < s.length() && s[i] == '}') return true;
    String key, val;
    if (!readString(s, i, key)) return false;
    skipWs(s, i);
    if (i >= s.length() || s[i] != ':') return false;
    i++;
    skipWs(s, i);
    if (i < s.length() && s[i] == '"') { if (!readString(s, i, val)) return false; }
    else {
      unsigned st = i;
      while (i < s.length() && s[i] != ',' && s[i] != '}') i++;
      val = s.substring(st, i); val.trim();
      if (val == "null") val = "";
    }
    out.push_back({key, val});
    skipWs(s, i);
    if (i < s.length() && s[i] == ',') { i++; continue; }
    if (i < s.length() && s[i] == '}') return true;
    return false;
  }
}
