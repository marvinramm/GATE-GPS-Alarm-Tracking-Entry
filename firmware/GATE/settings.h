// settings.h: user settings in flash, plus a tiny flat JSON reader
#pragma once
#include <Arduino.h>
#include <vector>

struct Settings {
  String   admin, simPin, wifiSsid, wifiPass;
  uint32_t blePin;
  uint32_t checkMin, covRetryH;
  uint8_t  vibEvents;
  uint32_t entryDelayS, armDelayMin, alarmSmsMin, alarmQuietMin;
  float    battLow, battCrit;
  bool     gateAuto, wifiOnIgn;
};
extern Settings cfg;

typedef std::vector<std::pair<String, String>> KVList;

void   settingsLoad();
void   settingsSave();
void   settingsFactoryReset();
// Applies key/value pairs (as sent by the app or the web form). Returns a
// short message, ok is false when a value was rejected. Must run on core 1.
String settingsApply(const KVList &kv, bool &ok);
String settingsJson();

// Parses a flat JSON object: strings, numbers, true/false/null.
bool   jsonFlatParse(const String &json, KVList &out);
