// power.cpp
#include "power.h"
#include "config.h"
#include "state.h"
#include "settings.h"
#include "log.h"
#include "io.h"
#include "sensors.h"
#include "modem.h"
#include "radio.h"
#include <esp_sleep.h>
#include <driver/rtc_io.h>
#include <driver/gpio.h>

void powerPinsAfterWake()
{
  // Release the RTC hold from the previous sleep, otherwise the pads stay
  // in their sleep configuration and digitalRead lies.
  rtc_gpio_deinit((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_deinit((gpio_num_t)IGNITION_PIN);
  gpio_reset_pin((gpio_num_t)VIBRATION_PIN);
  gpio_reset_pin((gpio_num_t)IGNITION_PIN);
  pinMode(IGNITION_PIN, INPUT);
  pinMode(VIBRATION_PIN, INPUT);
  gpio_set_pull_mode((gpio_num_t)VIBRATION_PIN, GPIO_PULLUP_ONLY);
  vibIrqStart();
  gpio_set_pull_mode((gpio_num_t)IGNITION_PIN, IGNITION_EXT_DIVIDER ? GPIO_FLOATING : GPIO_PULLDOWN_ONLY);
}

uint32_t parkedWakeMinutes()
{
  if (rtcLowBatt) return rtcLowBattRecheck ? BATT_RECHECK_MIN : 0;
  if (rtcCovBad)  return cfg.covRetryH * 60;
  return cfg.checkMin;
}

// ---- battery ----
static String battText(float v)
{
  // stays below 150 characters, so it fits one SMS even as "(delayed) ..."
  bool crit = v < cfg.battCrit;
  String s = crit ? "GATE: battery CRITICAL " : "GATE: battery low ";
  s += String(v, 2) + " V.\nPlease charge. Until then GATE only wakes on motion or ignition.";
  return s;
}

void checkBatteryParked()
{
  if (ignitionOn) return;                      // the alternator lies, only resting voltage counts
  float v = readVbat();
  if (v < BATT_SANE_MIN) return;
  vbat = v;

  if (rtcLowBatt) {
    // A resting voltage above the recover level after a ride rearms the warning.
    bool rested = rtcIgnOffMin && totalMin() - rtcIgnOffMin >= BATT_RECHECK_MIN - 5;
    if (rested && v >= BATT_RECOVER_V) {
      rtcLowBatt = false;
      logOk("battery recovered at " + String(v, 2) + " V, warning rearmed");
    } else if (rested) {
      rtcLowBattRecheck = false;               // checked once, back to motion only
    }
    return;
  }

  if (v >= cfg.battLow) return;
  delay(500);                                  // a single dip does not count
  float second = readVbat();
  if (second >= cfg.battLow) return;
  vbat = second;

  logWarn("battery low: " + String(second, 2) + " V, sending one warning");
  rtcLowBatt = true;
  rtcLowBattRecheck = false;
  sendOrQueue(battText(second));
}

// ---- deep sleep ----
static void armRtcPulls()
{
  rtc_gpio_init((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_set_direction((gpio_num_t)VIBRATION_PIN, RTC_GPIO_MODE_INPUT_ONLY);
  rtc_gpio_pulldown_dis((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_pullup_en((gpio_num_t)VIBRATION_PIN);

  rtc_gpio_init((gpio_num_t)IGNITION_PIN);
  rtc_gpio_set_direction((gpio_num_t)IGNITION_PIN, RTC_GPIO_MODE_INPUT_ONLY);
  rtc_gpio_pullup_dis((gpio_num_t)IGNITION_PIN);
  if (IGNITION_EXT_DIVIDER) rtc_gpio_pulldown_dis((gpio_num_t)IGNITION_PIN);
  else                      rtc_gpio_pulldown_en((gpio_num_t)IGNITION_PIN);

  esp_sleep_pd_config(ESP_PD_DOMAIN_RTC_PERIPH, ESP_PD_OPTION_ON);
  delay(20);
}

// The shock switch has no resting state. Wait until the line has been
// quiet, then arm ext0 against the level it settled on.
static bool armMotionWake()
{
  uint32_t t0 = millis(), since = millis();
  int lvl = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);
  while (millis() - since < VIB_QUIET_MS && millis() - t0 < VIB_SETTLE_TIMEOUT_MS) {
    int now = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);
    if (now != lvl) { lvl = now; since = millis(); }
    delay(10);
  }
  lvl = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);
  esp_sleep_enable_ext0_wakeup((gpio_num_t)VIBRATION_PIN, lvl ? 0 : 1);
  return true;
}

void goToSleep(uint32_t minutes)
{
  if (readIgnition()) {
    logWarn("ignition is on, sleep refused");
    ignitionOn = true;
    return;
  }

  if (lastFix.valid) storeFix(lastFix);
  gateAutoStop();
  buzzerOff();
  radioStopAll();
  modemEnd();
  digitalWrite(BOARD_LED_PIN, LOW);

  vibIrqStop();
  armRtcPulls();
  armMotionWake();
  bool ignArmed = false;
  if (rtc_gpio_get_level((gpio_num_t)IGNITION_PIN) == 0) {
    esp_sleep_enable_ext1_wakeup(1ULL << IGNITION_PIN, ESP_EXT1_WAKEUP_ANY_HIGH);
    ignArmed = true;
  }
  if (minutes) esp_sleep_enable_timer_wakeup((uint64_t)minutes * 60ULL * 1000000ULL);

  String why = minutes ? "timer " + String(minutes) + " min" : String("no timer");
  if (rtcLowBatt) why += ", low battery";
  if (rtcCovBad)  why += ", no coverage";
  logInfo("deep sleep, wake on motion" + String(ignArmed ? ", ignition" : "") + ", " + why);
  SerialMon.flush();
  delay(50);
  esp_deep_sleep_start();
}
