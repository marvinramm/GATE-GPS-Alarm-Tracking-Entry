/* ============================================================
 *  G A T E   -  GPS Alarm Tracking Entry
 *  Carrier board for the LILYGO T-Call A7670 V1.0
 *  ESP32-WROVER-E + A7670E (LTE Cat-1, GNSS)
 *  https://github.com/marvinramm/GATE-GPS-Alarm-Tracking-Entry
 * ============================================================
 *
 *  BUILD (Arduino IDE or arduino-cli, see firmware/README.md)
 *    Board           ESP32 Dev Module, ESP32 core 4.0.x
 *    PSRAM           Enabled
 *    Flash size      4 MB
 *    Partitions      from partitions.csv in this folder (two 1.9 MB app slots)
 *    Libraries       none outside the ESP32 core
 *
 *  CORES
 *    core 1  this loop: modem, GNSS, SMS, alarm logic
 *            plus the door remote task at high priority
 *    core 0  BLE, battery sampling (radio.cpp)
 *    No BLE activity can delay or stretch a remote button press.
 *
 *  FILES
 *    config.h    defaults, pins, limits        state.*    shared values
 *    io.*        inputs, buzzer, door remote   sensors.*  battery
 *    modem.*     AT, SMS, outbox, GNSS         power.*    sleep, battery latch
 *    commands.*  SMS and app commands     radio.*    BLE
 *    ota.*       firmware update               settings.* flash settings
 *    log.*       console and log ring
 * ============================================================ */

#include "config.h"
#include "state.h"
#include "log.h"
#include "settings.h"
#include "io.h"
#include "sensors.h"
#include "modem.h"
#include "power.h"
#include "commands.h"
#include "radio.h"
#include "ota.h"
#include <esp_sleep.h>

static bool coldStart = false;

// ============================================================
//  helpers
// ============================================================
static uint32_t alarmRetryMinutes()
{
  uint8_t i = min((uint8_t)3, rtcAlarmRetry);
  if (rtcAlarmRetry < 255) rtcAlarmRetry++;
  return ALARM_RETRY_MIN[i];
}

static void sleepParked() { goToSleep(parkedWakeMinutes()); }

// Counts shock edges inside the window. Only a run of them is theft.
static bool confirmVibration()
{
  logVib("motion, watching for " + String(VIB_WINDOW_MS / 1000) + " s");
  uint32_t t0 = millis();
  uint32_t base = vibEdges();
  uint32_t events = 1;                         // the shock that woke GATE
  while (millis() - t0 < VIB_WINDOW_MS) {
    if (readIgnition()) return false;
    events = 1 + (vibEdges() - base);
    if (events >= cfg.vibEvents) { logWarn("motion confirmed, " + String(events) + " shocks"); return true; }
    delay(20);
  }
  logInfo("only " + String(events) + " edge(s), no alarm");
  return false;
}

// ============================================================
//  wake-up routines
// ============================================================
// Ignition on: door remote and BLE first, they are instant. The
// modem takes half a minute and must not hold them up.
static void startActive()
{
  logOk("ignition on");
  ignitionOn = true;
  ignOnSince = millis();
  rtcVibLoop = 0;
  if (cfg.gateAuto) gateAutoStart("ignition on");
  bleStart();
  if (rtcAlarmMode) {
    rtcAlarmMode = false;
    logOk("alarm cleared by the ignition");
    if (modemUp && netRegistered) sendSms(cfg.admin, "GATE: alarm cleared, ignition is on.");
  }
}

static void cycleActive()
{
  startActive();
  if (modemBegin()) { collectSms(SMS_SETTLE_MS); checkBalance(); }
  else logWarn("no coverage, SMS commands unavailable for now");
}

// Entry delay: the owner may walk up, sit down and only then turn the key.
// The time is used to warm up the modem and GNSS.
static bool alarmEntryDelay()
{
  if (!cfg.entryDelayS) return true;
  logWarn("entry delay " + String(cfg.entryDelayS) + " s, turn the key to cancel");
  uint32_t deadline = millis() + cfg.entryDelayS * 1000UL;
  bool prepared = false;
  uint32_t fixLast = 0;
  while ((int32_t)(deadline - millis()) > 0) {
    if (readIgnition()) { logOk("key turned, alarm cancelled"); return false; }
    if (!prepared) {
      prepared = true;
      if (modemBegin()) gnssPower(true);
    }
    if (modemUp) {
      pumpModem();
      if (gnssActive && millis() - fixLast > 5000) {
        fixLast = millis();
        GpsFix f;
        if (queryGnss(f)) { lastFix = f; storeFix(f); }
      }
    }
    buzzerTick();
    delay(50);
  }
  return true;
}

// Theft alarm. It always tries to report, even where the coverage was
// known to be bad, because a moving bike may leave the garage.
static void cycleAlarm(bool withDelay)
{
  if (withDelay && !alarmEntryDelay()) { cycleActive(); return; }
  if (!rtcAlarmMode) {
    rtcAlarmMode = true;
    rtcAlarmStartMin = rtcAlarmMotionMin = totalMin();
    rtcAlarmSmsMin = 0;
  }
  if (!modemBegin()) {
    if (readIgnition()) { cycleActive(); return; }
    uint32_t m = alarmRetryMinutes();
    logWarn("alarm without coverage, retry in " + String(m) + " min");
    goToSleep(m);
    return;
  }
  rtcAlarmRetry = 0;
  if (!lastFix.valid || lastFix.fromRtc) waitForFix(GNSS_TIMEOUT_MS);
  if (readIgnition()) { cycleActive(); return; }
  if (sendSms(cfg.admin, alarmText())) rtcAlarmSmsMin = totalMin();
  collectSms(SMS_SETTLE_MS);
}

// Timer wake-up while parked: inbox, credit, outbox. Nothing at all when
// the battery is latched low, and only a rare retry with bad coverage.
static void cycleTimer()
{
  checkBatteryParked();
  if (rtcLowBatt) { sleepParked(); return; }
  if (rtcCovBad) logInfo("coverage retry after " + String(cfg.covRetryH) + " h");
  if (!modemBegin()) { logWarn("no coverage, back to sleep"); sleepParked(); return; }
  collectSms(SMS_SETTLE_MS);
  checkBalance();
  if (!rtcAlarmMode && !readIgnition()) goToSleep(coldStart ? COLD_FIRST_MIN : parkedWakeMinutes());
}

// ============================================================
//  setup
// ============================================================
void setup()
{
  ioInit();                         // outputs safe before anything else
  powerPinsAfterWake();
  SerialMon.begin(115200);
  logInit();
  settingsLoad();
  commandsInit();
  gateInit();

  rtcBootCount++;
  uint32_t causes = esp_sleep_get_wakeup_causes();   // bitmap, several can fire at once
  const uint32_t KNOWN = BIT(ESP_SLEEP_WAKEUP_EXT0) | BIT(ESP_SLEEP_WAKEUP_EXT1) | BIT(ESP_SLEEP_WAKEUP_TIMER);
  coldStart = !(causes & KNOWN);
  if (coldStart) delay(SUPPLY_SETTLE_MS);    // inputs read wrong while the rail rises

  sensorsInit();
  radioInit();
  ignitionOn = readIgnition();         // decides whether lines go to the parked history
  logReplayHistory();
  logInfo("GATE " FW_VERSION ", " + bleName() + ", boot " + String(rtcBootCount));

  if (causes & BIT(ESP_SLEEP_WAKEUP_EXT0))  { wokeByVib = true; rtcWakeMotion++;   logWarn("woke on motion"); }
  if (causes & BIT(ESP_SLEEP_WAKEUP_EXT1))  { wokeByIgn = true; rtcWakeIgnition++; logOk("woke on ignition"); }
  if (causes & BIT(ESP_SLEEP_WAKEUP_TIMER)) { rtcWakeTimer++; logInfo("woke on timer"); }
  if (coldStart) {
    rtcNoNetCount = 0; rtcVibLoop = 0; rtcIgnOffMin = 0;
    logInfo("cold start");
    pinSelfTest();
  }

  ignitionOn = readIgnition();
  if (rtcFixValid) {
    lastFix.valid = true; lastFix.fromRtc = true;
    lastFix.lat = rtcLat; lastFix.lon = rtcLon; lastFix.sats = rtcSats; lastFix.stamp = millis();
  }
  logInfo("battery " + String((float)vbat, 2) + " V" + (rtcLowBatt ? " (latched low)" : "") +
          ", coverage " + coverageText() + ", outbox " + String(outboxCount()));

  // 1) the key beats everything
  if (ignitionOn || wokeByIgn) { cycleActive(); return; }

  // 2) an alarm is still running
  if (rtcAlarmMode) {
    uint32_t now = totalMin();
    if (wokeByVib) rtcAlarmMotionMin = now;
    if (now - rtcAlarmMotionMin >= cfg.alarmQuietMin || now - rtcAlarmStartMin > ALARM_MAX_MIN) {
      rtcAlarmMode = false;
      logInfo("alarm over");
      sendOrQueue("GATE: alarm over, no more motion.");
      sleepParked();
      return;
    }
    cycleAlarm(false);
    return;
  }

  // 3) motion with the key off
  if (wokeByVib) {
    checkBatteryParked();                  // ADC only, the modem stays off
    if (cfg.armDelayMin && rtcIgnOffMin && totalMin() - rtcIgnOffMin < cfg.armDelayMin) {
      logInfo("arming delay, motion ignored");
      sleepParked(); return;
    }
    if (rtcVibLoop >= VIB_LOOP_LIMIT) {
      logErr("too many motion wake-ups in a row, check the sensor");
      rtcVibLoop = 0;
    }
    rtcVibLoop++;
    if (confirmVibration()) { rtcVibLoop = 0; cycleAlarm(true); return; }
    if (readIgnition()) { cycleActive(); return; }
    logInfo("false alarm, modem stays off");
    sleepParked();
    return;
  }
  rtcVibLoop = 0;

  // 4) timer or cold start
  cycleTimer();
}

// ============================================================
//  loop
// ============================================================
void loop()
{
  pumpModem();
  buzzerTick();
  commandRun();
  if (pendingSmsCount()) processPendingSms(60000);

  // ---- shocks ----
  static uint32_t vibSeen = 0;
  uint32_t e = vibEdges();
  vibrationNow = readVibration();
  if (e != vibSeen) {
    uint32_t n = e - vibSeen;
    vibSeen = e;
    vibEvents = vibEvents + n;
    static uint32_t lastVibLog = 0;
    if (millis() - lastVibLog > 2000) { lastVibLog = millis(); logVib("shock, total " + String((uint32_t)vibEvents)); }
    if (rtcAlarmMode) rtcAlarmMotionMin = totalMin();
  }

  // ---- ignition ----
  static uint32_t ignChanged = 0;
  bool ign = digitalRead(IGNITION_PIN) == HIGH;
  if (ign != ignitionOn) {
    if (!ignChanged) ignChanged = millis();
    else if (millis() - ignChanged > 100) {
      ignChanged = 0;
      if (ign) {
        startActive();
        if (!modemUp) modemBegin();
      } else {
        ignitionOn = false;
        ignOnSince = 0;
        gateAutoStop();
        coverageAtParking();
        rtcIgnOffMin = totalMin();
        if (rtcLowBatt) rtcLowBattRecheck = true;   // one resting check after the ride
        logInfo("ignition off, arming delay " + String(cfg.armDelayMin) + " min");
      }
    }
  } else ignChanged = 0;

  // ---- inbox fallback ----
  static uint32_t pollLast = 0;
  if (modemUp && netRegistered && millis() - pollLast > 60000) { pollLast = millis(); pollUnread(); }

  // ---- GNSS with the key on: keep retrying, the garage never gives a fix ----
  static uint32_t gnssRetry = 0;
  if (ignitionOn && modemUp && millis() - gnssRetry > 60000) {
    gnssRetry = millis();
    if (!gnssActive) gnssPower(true);
    else if (!lastFix.valid || lastFix.fromRtc) { gnssPower(false); delay(300); gnssPower(true); }
  }
  static uint32_t fixLast = 0;
  if (gnssActive && millis() - fixLast > 5000) {
    fixLast = millis();
    GpsFix f;
    if (queryGnss(f)) { lastFix = f; storeFix(f); }
  }

  // ---- slow housekeeping ----
  static uint32_t slowLast = 0;
  if (millis() - slowLast > 30000) {
    slowLast = millis();
    if (modemUp) {
      modemRefreshSignal();
      if (netRegistered) outboxFlush();
    } else if (ignitionOn && !otaActive()) {
      modemBegin();                       // left the garage? try again while riding
    }
    if (ESP.getFreeHeap() < 24000) logWarn("free heap low: " + String(ESP.getFreeHeap() / 1024) + " kB");
  }

  // ---- tracking by SMS ----
  if (trackInterval && millis() - trackLast >= trackInterval) {
    trackLast = millis();
    if (netRegistered) sendSms(trackTarget, positionText());
  }

  // ---- alarm reporting ----
  if (rtcAlarmMode && !ignitionOn) {
    uint32_t now = totalMin();
    if (vibrationNow) rtcAlarmMotionMin = now;
    bool quiet = now - rtcAlarmMotionMin >= cfg.alarmQuietMin;
    bool tooLong = now - rtcAlarmStartMin > ALARM_MAX_MIN;
    if (quiet || tooLong) {
      rtcAlarmMode = false;
      String why = quiet ? String(cfg.alarmQuietMin) + " min without motion" : String(ALARM_MAX_MIN) + " min";
      logInfo("alarm over after " + why);
      sendOrQueue("GATE: alarm over after " + why + ".");
    } else if (!netRegistered) {
      if (!modemBegin()) goToSleep(alarmRetryMinutes());
    } else if (now - rtcAlarmSmsMin >= cfg.alarmSmsMin) {
      rtcAlarmSmsMin = now;
      sendSms(cfg.admin, alarmText());
    }
  }

  // ---- sleep once there is nothing left to do ----
  static uint32_t idleSince = 0;
  bool busy = ignitionOn || rtcAlarmMode || trackInterval || pendingSmsCount() || buzzerActive() ||
              gateAutoRunning() || radioHasClients() || commandBusy() || otaActive();
  if (busy || (coldStart && millis() < BOOT_GRACE_MS)) idleSince = 0;
  else if (!idleSince) { idleSince = millis(); logInfo("idle, sleeping in " + String(IDLE_SLEEP_MS / 1000) + " s"); }
  else if (millis() - idleSince >= IDLE_SLEEP_MS) {
    checkBatteryParked();
    sleepParked();
    idleSince = 0;                         // only reached when the sleep was refused
  }

  delay(10);
}
