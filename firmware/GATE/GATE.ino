/* ============================================================
 *  G A T E   v2.7  —  GPS Alarm Tracking Entry
 *  Carrier board for LilyGO T-Call A7670 V1.0
 *  ESP32-WROVER-E + A7670E   |   Kawasaki Ninja 400
 * ============================================================
 *
 *  ARDUINO IDE
 *    Board          ESP32 Dev Module
 *    PSRAM          Enabled
 *    Flash Size     4 MB
 *    Upload Speed   115200
 *    Libraries      none, everything runs on AT commands and Wire
 *
 *  SERIAL OUTPUT
 *    Default is plain text, readable in the Arduino Serial Monitor.
 *    For a real terminal (tio, picocom, screen) set UI_ANSI and
 *    UI_STICKY_BAR to 1 and UI_ROWS to the window height.
 *
 *  BUILD NOTES
 *    Partition scheme must contain two app slots, otherwise the web
 *    update has nowhere to write. "Default 4MB with spiffs" works.
 *    For the update itself use the plain GATE.ino.bin, never the
 *    merged, bootloader or partition images.
 *
 *  DUAL CORE
 *    core 1  Arduino loop: modem, GNSS, SMS, alarm logic, door remote
 *    core 0  background task: web interface, climate sensor, battery
 *    The I2C bus is shared and protected by a mutex. The AT layer is not
 *    reentrant and stays on core 1 only.
 *
 *  WEB INTERFACE
 *    With the ignition on the board opens a Wi-Fi access point. Connect
 *    the phone to it and open http://192.168.4.1 in a browser.
 *      home      speed in the middle, temperature, humidity, satellites
 *                and battery voltage below, plus a link to Maps
 *      settings  admin number, SIM PIN, Wi-Fi name and password, alarm
 *                sensitivity, entry delay, arming delay, alarm quiet
 *                time, check interval, battery thresholds and the
 *                automatic door opener
 *      device    chip serial number, cores, free heap and flash, build
 *      update    upload a .bin exported from the Arduino IDE
 *    Everything set there is stored in flash and survives a restart.
 *    The access point shuts down on its own after ten minutes without
 *    a client, because it costs 60 to 80 mA while it runs.
 *
 *  SET BEFORE FIRST INSTALL
 *    DEF_ADMIN_NUMBER your phone number, only this one may send commands
 *    DEF_SIM_PIN      SIM PIN, or empty after AT+CLCK="SC",0,"pin"
 *    DEF_WIFI_PASS    access point password, at least eight characters
 *                     (all four are defaults, change them later in the UI)
 *    VBAT_CAL         trim the voltage reading against a multimeter
 *    VIB_MIN_EVENTS   sensitivity of the shock sensor
 *    VIB_WAKE_ENABLED set to false on the bench if no external pull-up
 *
 *  WAKE SOURCES
 *    ext0  shock switch, armed against the level the line settled on
 *    ext1  ignition, only armed when the line is low at sleep entry
 *    timer CHECK_MINUTES
 *
 * ------------------------------------------------------------
 *  SMS COMMANDS   (send to the SIM in the board, case insensitive)
 * ------------------------------------------------------------
 *    HELP             list of commands
 *    STATUS           ignition, battery, temperature, humidity,
 *                     signal, GNSS, prepaid balance, alarm state
 *    LOC              current position as a Google Maps link
 *    TRACK <min>      send position every <min> minutes
 *    TRACK OFF        stop tracking
 *    GPS ON           power up the GNSS receiver
 *    GPS OFF          power down the GNSS receiver
 *    ALARM ON         theft tracking, stays awake and reports
 *    ALARM OFF        back to normal operation
 *    GATE             fire one garage door pulse
 *    SW2              fire the second remote button
 *    BUZZER           short beep, only available via SMS
 *    SIREN            external siren for 10 seconds
 *    WIFI ON / OFF    start or stop the web interface
 *    BALANCE          query prepaid credit over USSD
 *    SLEEP            go to deep sleep now
 *    REBOOT           restart
 *
 * ------------------------------------------------------------
 *  OPERATING MODES
 * ------------------------------------------------------------
 *    Ignition on      stays awake, accepts SMS commands and keeps
 *                     firing the garage door remote continuously
 *    Ignition off     deep sleep, roughly 0.3 mA
 *    Shock switch     ext0 is armed against the level the line settled on,
 *                     so any change wakes the board. A contact that stays
 *                     closed is therefore harmless.
 *    Motion           wakes up and watches for VIB_WINDOW_MS. Only
 *                     VIB_MIN_EVENTS shocks count as a theft attempt,
 *                     then an alarm SMS with position goes out.
 *                     On a false alarm the modem is never powered up.
 *    Every 90 min     short wake-up, inbox check only
 *    No coverage      back to sleep after NET_TIMEOUT_MS. After
 *                     NONET_BACKOFF failures the pause grows to
 *                     BACKOFF_MINUTES, which matters in the garage.
 *
 * ------------------------------------------------------------
 *  PIN MAP
 * ------------------------------------------------------------
 *    Dev board:  25 26 modem UART | 4 PWRKEY | 27 reset | 14 DTR
 *                13 RING | 12 dev board status LED
 *    GATE:       18 door SW1 (LOW fires) | 19 SW2 | 21 SDA | 22 SCL
 *                2 siren | 23 buzzer (HIGH = on)
 *                32 ignition (HIGH = on) | 33 vibration (LOW = shock)
 *                35 battery through 510k/100k divider
 *    Off limits: 6..11 flash | 16 17 PSRAM
 *    Strapping:  0 2 5 12 15, never tie these to 3V3 through a pull-up
 *
 *  GPIO 33 needs an external 100k pull-up to 3V3. Without it the pin
 *  floats, ext0 fires immediately and the board never stays asleep.
 *
 *  GPIO 32 must be left floating in software. The external divider of
 *  100k over 30k already defines the level. Enabling the internal
 *  pull-down puts about 45k in parallel with the lower leg and drops
 *  2.77 V to 1.83 V, below the 2.48 V threshold, so the line would read
 *  low no matter what the bike does. See IGNITION_EXT_DIVIDER.
 *
 *  SMS length is 160 characters in text mode. Longer texts are split
 *  into numbered parts automatically.
 * ============================================================ */

#include <Arduino.h>
#include <Wire.h>
#include <math.h>
#include <esp_sleep.h>
#include <driver/rtc_io.h>
#include <driver/gpio.h>
#include <WiFi.h>
#include <WebServer.h>
#include <Preferences.h>
#include <Update.h>
#include <esp_system.h>
#include <esp_timer.h>
#include "pages.h"        // the two web pages, kept out of the .ino on purpose

// ============================================================
//  1  CONFIGURATION
// ============================================================
// These are defaults only. Everything here can be changed in the web UI
// and is then stored in flash, so the values below are what a fresh board
// starts with or what a factory reset restores.
static const char    *DEF_ADMIN_NUMBER = "+4900000000000";
static const char    *DEF_SIM_PIN      = "";       // empty if the SIM has no PIN
static const char    *DEF_WIFI_SSID    = "GATE-Ninja";
static const char    *DEF_WIFI_PASS    = "change-me";  // at least 8 characters

String   ADMIN_NUMBER = DEF_ADMIN_NUMBER;
String   SIM_PIN      = DEF_SIM_PIN;
String   WIFI_SSID    = DEF_WIFI_SSID;
String   WIFI_PASS    = DEF_WIFI_PASS;

static const bool     RESTRICT_ADMIN = true;
static const char    *SMSC_NUMBER    = "";       // only if AT+CSCA? comes back empty

// ---- web interface ----
static const bool     WIFI_ON_IGNITION = true;   // start the AP when the key turns
static const uint32_t WIFI_IDLE_OFF_MS = 600000; // stop the AP after this idle time

// ---- timing, everything here costs power ----
uint32_t              CHECK_MINUTES   = 90;      // wake-up interval for the inbox
static const uint32_t NET_TIMEOUT_MS  = 45000;   // give up if there is no network
// After registering, the network needs a moment to deliver messages that
// were waiting at the SMSC while the modem was off. Polling the inbox
// straight away finds nothing, so keep listening for this long.
// A message that waited at the SMSC while the modem was off is delivered
// ten to thirty seconds after the device attaches, not immediately. The
// old code gave up after eight seconds of silence and fell asleep right
// while the message was on its way, every single wake-up.
static const uint32_t SMS_SETTLE_MS  = 60000;   // hard limit for the listening window
static const uint32_t SMS_MIN_LISTEN = 25000;   // always listen at least this long
static const uint32_t SMS_QUIET_MS   = 10000;   // then stop after this much silence
static const uint32_t GNSS_TIMEOUT_MS = 90000;   // give up if there is no fix
static const uint32_t IDLE_SLEEP_MS   = 20000;   // linger before sleeping
static const uint32_t SUPPLY_SETTLE_MS = 500;   // let the rail come up after a cold start
static const uint32_t COLD_FIRST_MIN   = 2;     // short first sleep after a cold start
static const bool     PIN_SELFTEST     = true;  // log both input pins at boot

// The shock switch has no defined resting state. It stays wherever the
// last shock left it, so ext0 is armed against the level measured right
// before sleeping: open means wake on LOW, closed means wake on HIGH.
// Either way the next movement has to change the state.
//
// A tap also produces a burst of edges over a few dozen milliseconds.
// Arming in the middle of that burst wakes the board again instantly,
// so wait until the line has held one level for VIB_QUIET_MS first.
static const uint32_t VIB_QUIET_MS          = 1500;
static const uint32_t VIB_SETTLE_TIMEOUT_MS = 8000;

// Wake on the ignition line as well, through ext1. It is only armed when
// the line is actually low at sleep entry, otherwise the level triggered
// source would fire immediately and the board would never stay asleep.
static const bool     WAKE_ON_IGNITION = true;


// The ignition input has an external divider on the board, 100k over 30k.
// The internal pull-down of about 45k would sit in parallel with the lower
// leg and drag 2.77 V down to 1.83 V, which is below the 2.48 V threshold.
// So the pad must stay floating and the divider does the work.
// Set this to false only when testing without the divider fitted, then the
// internal pull-down keeps an open input from floating.
static const bool     IGNITION_EXT_DIVIDER = true;

static const uint32_t BOOT_GRACE_MS   = 30000;   // never sleep right after boot
static const uint8_t  NONET_BACKOFF   = 3;       // failures before backing off
static const uint32_t BACKOFF_MINUTES = 120;     // sleep this long after that

// ---- arming delay ----
// After the key is switched off the theft detection stays asleep for a
// while. That covers packing up, taking the helmet off and walking away
// without setting off the alarm on yourself.
uint32_t              ARM_DELAY_MIN   = 15;

// ---- motion alarm ----
static const bool     VIB_WAKE_ENABLED = true;   // false while testing on the bench
static const uint32_t VIB_WINDOW_MS    = 10000;  // observation window
uint8_t               VIB_MIN_EVENTS   = 3;      // shocks needed inside the window
uint32_t              ALARM_SMS_MIN    = 5;      // report interval while alarmed
uint32_t              ALARM_QUIET_MIN  = 15;     // clears after this long without motion
static const uint32_t ALARM_MAX_MIN    = 240;    // hard limit no matter what

// Entry delay. After a confirmed shock the board waits this long before
// it raises the alarm. Switching the ignition on during that window
// cancels everything, which covers the case of the owner walking up to
// the bike, sitting down and only then turning the key.
uint32_t              ALARM_ENTRY_DELAY_S = 180;  // 3 minutes
static const bool     ALARM_PREP_IN_DELAY = true; // warm up modem and GNSS meanwhile

// ---- battery warning ----
// Resting voltage of a lead acid battery: 12.7 V full, 12.0 V half,
// 11.8 V about a quarter left, 11.2 V empty and taking damage. Cranking
// briefly pulls it down to 9 or 10 V, which is normal and must not
// trigger a warning, so readings are ignored while the starter turns and
// for a moment after the ignition comes on.
float                 BATT_LOW_V      = 11.8f;
float                 BATT_CRIT_V     = 11.2f;
uint32_t              BATT_WARN_HOURS = 12;
bool                  BATT_WARN_ONCE  = false;  // true: one warning until it recovers
static const float    BATT_SANE_MIN   = 6.0f;   // below this the reading is nonsense
static const float    BATT_RECOVER_V  = 12.4f;  // rearm the warning above this
static const uint32_t BATT_CRANK_MS   = 8000;   // no readings for this long after IGN on

// ---- prepaid balance ----
static const bool     BAL_ENABLED     = true;
static const char    *BAL_USSD        = "*101#";  // balance query code of your operator
static const float    BAL_MIN_EUR     = 1.00f;
static const uint32_t BAL_CHECK_HOURS = 24;
static const uint32_t BAL_WARN_HOURS  = 24;

// ---- garage door remote ----
bool                  GATE_AUTO       = true;   // fire automatically on ignition
// Holding the remote button for more than about three seconds puts the
// transmitter into its learning mode, so the press is hard limited to one
// second and the gap to at least three. The release does not depend on
// the main loop, see gateTimer below.
static const uint32_t GATE_PULSE_MS   = 1000;   // button hold time, never longer
static const uint32_t GATE_PERIOD_MS  = 3000;   // gap between attempts, never shorter
static const uint32_t GATE_PULSE_MAX  = 1200;   // absolute ceiling for the hardware timer

static_assert(GATE_PULSE_MS  <= 1500, "remote button must not be held that long");
static_assert(GATE_PERIOD_MS >= 3000, "the transmitter needs a pause between pulses");
static const uint16_t GATE_MAX_PULSES = 0;      // 0 means keep firing forever

// ---- audible outputs ----
static const uint32_t SIREN_MAX_MS    = 30000;
static const uint32_t BUZZER_MAX_MS   = 10000;
static const bool     SIREN_ON_ALARM  = false;  // siren on theft alarm

// ---- battery divider 510k over 100k ----
static const float    R_TOP    = 510000.0f;
static const float    R_BOTTOM = 100000.0f;
static const float    VBAT_CAL    = 1.000f;     // gain trim against a multimeter
static const float    VBAT_OFFSET = -0.20f;    // offset trim, measured on this board
static const uint8_t  ADC_AVG  = 32;

static const uint8_t  SHT31_ADDR = 0x44;        // ADDR tied to GND

// ---- SMS splitting ----
static const uint16_t SMS_PART_LEN  = 150;      // 160 minus room for "1/3 "
static const uint8_t  SMS_MAX_PARTS = 4;

// ============================================================
//  2  PIN MAP
// ============================================================
// ---- used by the dev board ----
#define MODEM_TX_PIN        26     // ESP32 TX -> modem RX
#define MODEM_RX_PIN        25     // ESP32 RX <- modem TX
#define MODEM_PWRKEY_PIN     4
#define MODEM_RESET_PIN     27
#define MODEM_DTR_PIN       14
#define MODEM_RING_PIN      13
#define BOARD_LED_PIN       12     // status LED on the dev board

// ---- GATE carrier board ----
#define REMOTE_SW1_PIN      18     // garage door, LOW fires
#define REMOTE_SW2_PIN      19     // second button, LOW fires
#define I2C_SDA_PIN         21
#define I2C_SCL_PIN         22
#define SIREN_PIN            2     // MOSFET, gate pull-down on the board
#define BUZZER_PIN          23     // buzzer, HIGH is on
#define IGNITION_PIN        32     // HIGH means ignition on
#define VIBRATION_PIN       33     // LOW means shock detected
#define VBAT_PIN            35     // divider 510k over 100k

#define MODEM_BAUDRATE  115200
#define SerialAT   Serial1
#define SerialMon  Serial

// ============================================================
//  3  CONSOLE
// ============================================================
// UI_ANSI 0 = plain text, correct for the Arduino Serial Monitor
// UI_ANSI 1 = colours and a fixed status bar, real terminals only
#define UI_ANSI         0
#define UI_STICKY_BAR   0
#define UI_AT_DEBUG     0       // 1 echoes every AT command
#define UI_ROWS        24
#define UI_COLS        66
#define UI_BAR_MS    1000
#define UI_BAR_IDLE_MS 20000    // plain mode repeats at most this often

#if UI_ANSI
  #define A_RST  "\033[0m"
  #define A_BOLD "\033[1m"
  #define A_DIM  "\033[2m"
  #define A_RED  "\033[31m"
  #define A_GRN  "\033[32m"
  #define A_YEL  "\033[33m"
  #define A_BLU  "\033[94m"
  #define A_MAG  "\033[35m"
  #define A_CYN  "\033[36m"
  #define A_BAR  "\033[44m\033[97m\033[1m"
  #define A_EOL  "\033[K"
#else
  #define A_RST  ""
  #define A_BOLD ""
  #define A_DIM  ""
  #define A_RED  ""
  #define A_GRN  ""
  #define A_YEL  ""
  #define A_BLU  ""
  #define A_MAG  ""
  #define A_CYN  ""
  #define A_BAR  ""
  #define A_EOL  ""
#endif

// ============================================================
//  4  STATE
// ============================================================
struct GpsFix {
  bool     valid   = false;
  bool     fromRtc = false;
  double   lat = 0, lon = 0;
  float    alt = 0, speedKmh = 0, hdop = 0;
  int      sats = 0;
  int      year = 0, mon = 0, day = 0, hh = 0, mm = 0, ss = 0;
  String   utc;
  uint32_t stamp = 0;
};

// ---- survives deep sleep ----
RTC_DATA_ATTR uint32_t rtcBootCount     = 0;
RTC_DATA_ATTR bool     rtcAlarmMode     = false;
RTC_DATA_ATTR uint32_t rtcAlarmStartMin = 0;
RTC_DATA_ATTR uint32_t rtcAlarmSmsMin   = 0;
RTC_DATA_ATTR bool     rtcFixValid      = false;
RTC_DATA_ATTR double   rtcLat = 0, rtcLon = 0;
RTC_DATA_ATTR int      rtcSats          = 0;
RTC_DATA_ATTR uint32_t rtcBattWarnMin   = 0;
RTC_DATA_ATTR uint8_t  rtcNoNetCount    = 0;
RTC_DATA_ATTR int32_t  rtcBalanceCent   = -1;  // -1 means unknown
RTC_DATA_ATTR uint32_t rtcBalCheckMin   = 0;
RTC_DATA_ATTR uint32_t rtcBalWarnMin    = 0;
RTC_DATA_ATTR uint8_t  rtcVibLoop       = 0;   // detects a wake-up loop
RTC_DATA_ATTR uint32_t rtcIgnOffMin     = 0;   // when the key was last switched off
RTC_DATA_ATTR uint32_t rtcAlarmMotionMin= 0;   // last motion while alarmed
RTC_DATA_ATTR bool     rtcBattWarned    = false;

// ---- wake statistics, so the web interface can show what happened
//      while nobody was watching the serial monitor ----
RTC_DATA_ATTR uint16_t rtcWakeTimer     = 0;
RTC_DATA_ATTR uint16_t rtcWakeMotion    = 0;
RTC_DATA_ATTR uint16_t rtcWakeIgnition  = 0;
RTC_DATA_ATTR uint16_t rtcNoNetTotal    = 0;
RTC_DATA_ATTR uint16_t rtcSmsHandled    = 0;
RTC_DATA_ATTR uint16_t rtcSmsSentTotal  = 0;
RTC_DATA_ATTR uint32_t rtcLastNetMin    = 0;   // last successful registration
RTC_DATA_ATTR uint32_t rtcLastSmsMin    = 0;   // last message actually handled

// ---- runtime ----
GpsFix   lastFix;
bool     modemUp       = false;
bool     simReady      = false;
bool     netRegistered = false;
bool     gnssActive    = false;
int      netRssi       = 99;
String   netOperator;
String   simNumber;

bool     ignitionOn   = false;
bool     vibrationNow = false;
uint32_t vibEvents    = 0;

bool     sht31Ok     = false;
float    temperature = NAN;
float    humidity    = NAN;
float    vbat        = 0;
uint32_t vbatRaw_mV  = 0;

uint32_t trackInterval = 0;
uint32_t trackLast     = 0;
String   trackTarget;

uint32_t sirenUntil  = 0;
uint32_t buzzerUntil = 0;
uint16_t gatePulses  = 0;
uint32_t gateNext    = 0;
uint32_t gatePressedUntil = 0;
esp_timer_handle_t gateTimer = nullptr;
bool     gateRunning = false;

bool     wokeByVib = false, wokeByIgn = false;
uint32_t ignOnSince = 0;          // millis when the ignition came on, 0 if off
SemaphoreHandle_t i2cMux = nullptr;

uint16_t smsSent = 0;

#define MAX_PENDING 8
int  pendingSms[MAX_PENDING];
int  pendingCount = 0;

// forward declarations
bool   readIgnition();
bool   readVibration();
// Returns only when the sleep was refused, which happens when the key is
// on. Every caller has to treat a return as "carry on awake".
void   goToSleep(uint32_t minutes);
String positionText();
bool   gnssPower(bool on);
bool   modemBegin();
void   cycleActive();
void   cycleCheckSms(uint32_t sleepMin);
bool   armMotionWake();
void   readAndHandleSms(int index);
int    pollUnread(bool all);
void   pollUnread();
void   wifiStart();
void   wifiStop();
void   wifiTick();
void   gateReleaseCb(void *);
void   runWebCommand();
void   startBackgroundTask();
void   stopBackgroundTask();
float  readVbat();
void   readClimate();

// ============================================================
//  5  CONSOLE HELPERS
// ============================================================
String fmtUptime(uint32_t ms)
{
  uint32_t s = ms / 1000;
  char b[12];
  snprintf(b, sizeof(b), "%02u:%02u:%02u",
           (unsigned)(s / 3600), (unsigned)((s / 60) % 60), (unsigned)(s % 60));
  return String(b);
}

// ---- log ring buffer, readable over the web interface ----
#define LOG_LINES  110
#define LOG_WIDTH   96
char     logRing[LOG_LINES][LOG_WIDTH];
uint32_t logHead  = 0;            // total lines ever written
SemaphoreHandle_t logMux = nullptr;

void logPush(const char *tag, const String &msg)
{
  if (logMux && xSemaphoreTake(logMux, pdMS_TO_TICKS(50)) != pdTRUE) return;
  char *dst = logRing[logHead % LOG_LINES];
  snprintf(dst, LOG_WIDTH, "%s %-4s %s", fmtUptime(millis()).c_str(), tag, msg.c_str());
  logHead++;
  if (logMux) xSemaphoreGive(logMux);
}

String padTo(String s, unsigned n)
{
  while (s.length() < n) s += ' ';
  if (s.length() > n) s = s.substring(0, n);
  return s;
}

String oneLine(String s)
{
  s.replace("\r", " "); s.replace("\n", " ");
  while (s.indexOf("  ") >= 0) s.replace("  ", " ");
  s.trim();
  return s;
}

// Minutes since the first power-up. esp_timer keeps counting through deep
// sleep, so this is real elapsed time. The old version added the planned
// sleep length up front, which jumped the clock forward whenever the board
// woke early on motion and silently skipped the arming delay.
uint32_t totalMin() { return (uint32_t)(esp_timer_get_time() / 60000000ULL); }

String barText()
{
  String s = " IGN ";
  s += ignitionOn ? "on " : "off";

  s += " | NET ";
  if (!modemUp)            s += "off";
  else if (!netRegistered) s += "--";
  else if (netRssi == 99)  s += "ok";
  else                     s += String(-113 + 2 * netRssi) + "dBm";

  s += " | GPS ";
  if (!gnssActive)        s += "off";
  else if (lastFix.valid) s += String(lastFix.sats) + "sat";
  else                    s += "srch";

  s += " | ";
  s += isnan(temperature) ? String("--C") : String(temperature, 0) + "C";
  s += " | " + String(vbat, 1) + "V";
  s += " | VIB " + String(vibEvents);
  if (rtcAlarmMode) s += " | ALARM";
  if (gateRunning)  s += " | DOOR " + String(gatePulses);

#if UI_ANSI && UI_STICKY_BAR
  s += " | " + fmtUptime(millis());
  return padTo(s, UI_COLS);
#else
  return s;               // no uptime, otherwise the line never stops changing
#endif
}

#if UI_ANSI && UI_STICKY_BAR
void ui_bar(bool force = false)
{
  static uint32_t last = 0;
  if (!force && millis() - last < UI_BAR_MS) return;
  last = millis();
  SerialMon.print("\033" "7");
  SerialMon.printf("\033[%d;1H", UI_ROWS);
  SerialMon.print(A_BAR); SerialMon.print(barText());
  SerialMon.print(A_EOL); SerialMon.print(A_RST);
  SerialMon.print("\033" "8");
}
#else
// Plain mode: only print when something actually changed, and never
// more often than every 1.5 s. Keeps the monitor readable.
void ui_bar(bool force = false)
{
  static String   lastText;
  static uint32_t lastPrint = 0;

  String t = barText();
  t.trim();

  bool changed = (t != lastText);
  bool overdue = (millis() - lastPrint > UI_BAR_IDLE_MS);
  if (!changed && !overdue) return;
  if (millis() - lastPrint < 1500 && !force) return;

  lastText  = t;
  lastPrint = millis();
  SerialMon.print("           >> ");
  SerialMon.println(t);
}
#endif

void ui_log(const char *tag, const char *color, const String &msg)
{
  logPush(tag, msg);
  SerialMon.print(A_DIM); SerialMon.print("[");
  SerialMon.print(fmtUptime(millis())); SerialMon.print("] ");
  SerialMon.print(A_RST); SerialMon.print(color); SerialMon.print(A_BOLD);
  SerialMon.print(padTo(String(tag), 5));
  SerialMon.print(A_RST); SerialMon.print(" ");
  SerialMon.print(msg); SerialMon.println(A_EOL);
  ui_bar(true);
}

void logOk  (const String &m) { ui_log("OK",   A_GRN, m); }
void logInfo(const String &m) { ui_log("INFO", A_CYN, m); }
void logWarn(const String &m) { ui_log("WARN", A_YEL, m); }
void logErr (const String &m) { ui_log("ERR",  A_RED, m); }
void logSms (const String &m) { ui_log("SMS",  A_MAG, m); }
void logGps (const String &m) { ui_log("GPS",  A_BLU, m); }
void logVib (const String &m) { ui_log("VIB",  A_YEL, m); }

void ui_rule(char c = '=')
{
  for (int i = 0; i < UI_COLS; i++) SerialMon.print(c);
  SerialMon.println();
}

void ui_init()
{
  SerialMon.println();
  ui_rule('=');
  SerialMon.println("   G A T E   v1.0      GPS Alarm Tracking Entry");
  SerialMon.println("   Ninja 400   |   T-Call A7670 V1.0");
  ui_rule('=');
  SerialMon.println();
}

// ============================================================
//  6  INPUTS AND OUTPUTS
// ============================================================
// The remote buttons idle at OUTPUT HIGH and fire on LOW.
void remoteIdle()
{
  pinMode(REMOTE_SW1_PIN, OUTPUT); digitalWrite(REMOTE_SW1_PIN, HIGH);
  pinMode(REMOTE_SW2_PIN, OUTPUT); digitalWrite(REMOTE_SW2_PIN, HIGH);
}

// Buzzer and siren are active HIGH and must be silent after every reset.
void silenceOutputs()
{
  pinMode(BUZZER_PIN, OUTPUT); digitalWrite(BUZZER_PIN, LOW);
  pinMode(SIREN_PIN,  OUTPUT); digitalWrite(SIREN_PIN,  LOW);
  buzzerUntil = 0;
  sirenUntil  = 0;
}

// Samples both inputs for a second and reports what they actually do.
// A floating pin shows up as a mix of highs and lows, a wired one does not.
void pinSelfTest()
{
  const int SAMPLES = 100;
  int ignHigh = 0, vibLow = 0;
  for (int i = 0; i < SAMPLES; i++) {
    if (digitalRead(IGNITION_PIN)  == HIGH) ignHigh++;
    if (digitalRead(VIBRATION_PIN) == LOW)  vibLow++;
    delay(10);
  }

  String ign = String(ignHigh) + "/" + String(SAMPLES) + " high";
  if (ignHigh > 5 && ignHigh < SAMPLES - 5) ign += "  UNSTABLE, pin is floating";
  else if (ignHigh >= SAMPLES - 5)          ign += "  ignition on";
  else                                      ign += "  ignition off";

  String vib = String(vibLow) + "/" + String(SAMPLES) + " low";
  if (vibLow > 5 && vibLow < SAMPLES - 5)   vib += "  UNSTABLE, check the 100k pull-up";
  else if (vibLow == 0)                     vib += "  idle, pull-up works";
  else                                      vib += "  contact closed or pin stuck low";

  logInfo("pin test GPIO " + String(IGNITION_PIN)  + ": " + ign);
  logInfo("pin test GPIO " + String(VIBRATION_PIN) + ": " + vib);
}

// True the moment the key is turned while the board thinks it is off.
// Used to break out of the long waits in the alarm path, otherwise the
// rider stands there for two minutes before anything reacts.
bool ignitionInterrupt()
{
  if (ignitionOn) return false;
  if (digitalRead(IGNITION_PIN) != HIGH) return false;
  delay(20);
  if (digitalRead(IGNITION_PIN) != HIGH) return false;
  ignitionOn = true;
  ignOnSince = millis();
  logOk("ignition came on, breaking out of the wait");
  return true;
}

// Read several times so a glitch does not trigger anything.
bool readIgnition()
{
  int hits = 0;
  for (int i = 0; i < 5; i++) { if (digitalRead(IGNITION_PIN) == HIGH) hits++; delay(2); }
  return hits >= 3;
}

bool readVibration() { return digitalRead(VIBRATION_PIN) == LOW; }

// ---- buzzer, SMS only ----
void buzzerOn(uint32_t ms)
{
  if (ms > BUZZER_MAX_MS) ms = BUZZER_MAX_MS;
  buzzerUntil = millis() + ms;
  digitalWrite(BUZZER_PIN, HIGH);
  logInfo("buzzer on for " + String(ms) + " ms");
}
void buzzerOff() { digitalWrite(BUZZER_PIN, LOW); buzzerUntil = 0; }

// ---- siren ----
void sirenOn(uint32_t ms)
{
  if (ms > SIREN_MAX_MS) ms = SIREN_MAX_MS;
  sirenUntil = millis() + ms;
  digitalWrite(SIREN_PIN, HIGH);
  logWarn("siren on for " + String(ms / 1000) + " s");
}
void sirenOff() { digitalWrite(SIREN_PIN, LOW); sirenUntil = 0; }

// Both timers live in the main loop so a hung task cannot leave them on.
void audioTick()
{
  if (sirenUntil  && millis() > sirenUntil)  sirenOff();
  if (buzzerUntil && millis() > buzzerUntil) buzzerOff();
}

// ---- garage door remote ----
// Fires from the esp_timer dispatch task, so the button is released on
// time even while the main loop sits in a 60 second AT command.
void gateReleaseCb(void *)
{
  digitalWrite(REMOTE_SW1_PIN, HIGH);
  gatePressedUntil = 0;
  gateNext = millis() + GATE_PERIOD_MS;
}

void gateTimerInit()
{
  if (gateTimer) return;
  esp_timer_create_args_t a = {};
  a.callback = &gateReleaseCb;
  a.name     = "gate_rel";
  esp_timer_create(&a, &gateTimer);
}

void gateTick();

void gateStart(const char *why)
{
  gateRunning = true;
  gatePulses  = 0;
  gateNext    = millis();
  logInfo(String("door remote started: ") + why);
  gateTick();          // fire the first pulse now, do not wait for the modem
}

void gateStop()
{
  if (!gateRunning) return;
  gateRunning      = false;
  gatePressedUntil = 0;
  if (gateTimer) esp_timer_stop(gateTimer);
  digitalWrite(REMOTE_SW1_PIN, HIGH);
  logInfo("door remote stopped after " + String(gatePulses) + " pulses");
}

// Keeps firing as long as the ignition is on. GATE_MAX_PULSES 0 means
// no limit at all, which is what the bike needs on the way in.
// State machine instead of a blocking pulse. The old version sat in
// delay(1000) with the button held down, which stalled the AT layer and
// swallowed incoming URCs once every three seconds.
void gateTick()
{
  if (!gateRunning) return;

  // Safety net in case the timer never ran: release by hand.
  if (gatePressedUntil) {
    if (millis() > gatePressedUntil + 200) {
      logWarn("door button released late, timer did not fire");
      gateReleaseCb(nullptr);
    }
    return;
  }

  if (GATE_MAX_PULSES && gatePulses >= GATE_MAX_PULSES) { gateStop(); return; }
  if (millis() < gateNext) return;

  gatePulses++;
  logInfo("door pulse " + String(gatePulses) +
          ", " + String(GATE_PULSE_MS) + " ms on, " + String(GATE_PERIOD_MS / 1000) + " s off");

  gatePressedUntil = millis() + GATE_PULSE_MS;
  digitalWrite(REMOTE_SW1_PIN, LOW);
  esp_timer_stop(gateTimer);
  esp_timer_start_once(gateTimer, (uint64_t)min(GATE_PULSE_MS, GATE_PULSE_MAX) * 1000ULL);
  ui_bar(true);
}

// Called from inside the long blocking waits. The door remote and the
// audible outputs must not stop just because the modem takes half a
// minute to register.
void serviceFast()
{
  gateTick();
  audioTick();
  vTaskDelay(1);          // hand the core over, keeps the watchdog happy
}

// single press, used by the SMS commands
void remotePress(int which, uint32_t ms)
{
  if (ms > GATE_PULSE_MAX) ms = GATE_PULSE_MAX;      // never reach learning mode
  int pin = (which == 1) ? REMOTE_SW1_PIN : REMOTE_SW2_PIN;
  logInfo("button " + String(which) + " for " + String(ms) + " ms");
  digitalWrite(pin, LOW);
  delay(ms);
  digitalWrite(pin, HIGH);
}

// ============================================================
//  7  BATTERY VOLTAGE
// ============================================================
float readVbat()
{
  uint32_t sum = 0;
  for (uint8_t i = 0; i < ADC_AVG; i++) { sum += analogReadMilliVolts(VBAT_PIN); delayMicroseconds(200); }
  vbatRaw_mV = sum / ADC_AVG;
  return (vbatRaw_mV / 1000.0f) * ((R_TOP + R_BOTTOM) / R_BOTTOM) * VBAT_CAL + VBAT_OFFSET;
}

// ============================================================
//  8  SHT31 OVER RAW I2C
// ============================================================
uint8_t sht31Crc(const uint8_t *d, int n)
{
  uint8_t c = 0xFF;
  for (int i = 0; i < n; i++) {
    c ^= d[i];
    for (int b = 0; b < 8; b++) c = (c & 0x80) ? (uint8_t)((c << 1) ^ 0x31) : (uint8_t)(c << 1);
  }
  return c;
}

bool sht31Cmd(uint16_t cmd)
{
  Wire.beginTransmission(SHT31_ADDR);
  Wire.write((uint8_t)(cmd >> 8)); Wire.write((uint8_t)(cmd & 0xFF));
  return Wire.endTransmission() == 0;
}

bool sht31Read(float &t, float &rh)
{
  if (!sht31Cmd(0x2400)) return false;       // single shot, high repeatability
  delay(20);
  if (Wire.requestFrom((int)SHT31_ADDR, 6) != 6) return false;
  uint8_t d[6];
  for (int i = 0; i < 6; i++) d[i] = Wire.read();
  if (sht31Crc(d, 2) != d[2] || sht31Crc(d + 3, 2) != d[5]) return false;
  t  = -45.0f + 175.0f * (((uint16_t)d[0] << 8 | d[1]) / 65535.0f);
  rh = 100.0f * (((uint16_t)d[3] << 8 | d[4]) / 65535.0f);
  return true;
}

bool sht31Init()
{
  sht31Cmd(0x3041); delay(2);                // break any running measurement
  sht31Cmd(0x30A2); delay(5);                // soft reset
  sht31Cmd(0x3066); delay(2);                // heater off
  float t, h;
  return sht31Read(t, h);
}

void readClimate()
{
  if (!sht31Ok) return;
  // The sensor task on core 0 and the command handler on core 1 both read
  // the SHT31, so the bus needs a lock.
  if (i2cMux && xSemaphoreTake(i2cMux, pdMS_TO_TICKS(200)) != pdTRUE) return;
  float t, h;
  if (sht31Read(t, h)) { temperature = t; humidity = h; }
  if (i2cMux) xSemaphoreGive(i2cMux);
}

// ============================================================
//  9  AT COMMAND LAYER
// ============================================================
void queueSms(int idx)
{
  for (int i = 0; i < pendingCount; i++) if (pendingSms[i] == idx) return;
  if (pendingCount < MAX_PENDING) pendingSms[pendingCount++] = idx;
}

String digitsOnly(const String &s)
{
  String o;
  for (unsigned i = 0; i < s.length(); i++) if (isDigit(s[i])) o += s[i];
  return o;
}

// Compare the last nine digits so +49, 0049 and 0 all match.
bool sameNumber(const String &a, const String &b)
{
  String da = digitsOnly(a), db = digitsOnly(b);
  if (da.length() < 6 || db.length() < 6) return false;
  unsigned n = min((unsigned)9, min(da.length(), db.length()));
  return da.substring(da.length() - n) == db.substring(db.length() - n);
}

String field(const String &s, int idx)
{
  int st = 0;
  for (int c = 0; c < idx; c++) { st = s.indexOf(',', st); if (st < 0) return ""; st++; }
  int e = s.indexOf(',', st); if (e < 0) e = s.length();
  return s.substring(st, e);
}

String quoted(const String &s, int idx)
{
  int p = 0;
  for (int c = 0; c <= idx; c++) {
    int a = s.indexOf('"', p); if (a < 0) return "";
    int b = s.indexOf('"', a + 1); if (b < 0) return "";
    if (c == idx) return s.substring(a + 1, b);
    p = b + 1;
  }
  return "";
}

void scanUrcLine(const String &l)
{
  if (l.startsWith("+CMTI:")) {              // a new SMS was stored
    int c = l.indexOf(',');
    if (c > 0) {
      int i = l.substring(c + 1).toInt();
      if (i > 0) { queueSms(i); logSms("new message in slot " + String(i)); }
    }
  }
}

void scanUrcBlock(const String &b)
{
  int st = 0;
  while (st < (int)b.length()) {
    int nl = b.indexOf('\n', st); if (nl < 0) nl = b.length();
    String l = b.substring(st, nl); l.trim();
    if (l.length()) scanUrcLine(l);
    st = nl + 1;
  }
}

void pumpModem()
{
  if (!modemUp) return;
  static String line;
  while (SerialAT.available()) {
    char c = SerialAT.read();
    if (c == '\n') {
      line.trim();
#if UI_AT_DEBUG
      if (line.length()) ui_log("AT<", A_DIM, line);
#endif
      if (line.length()) scanUrcLine(line);
      line = "";
    } else if (c != '\r') {
      line += c;
      if (line.length() > 220) line = "";
    }
  }
}

String atSend(const String &cmd, uint32_t timeout = 3000)
{
  if (!modemUp) return "";
  pumpModem();
#if UI_AT_DEBUG
  ui_log("AT>", A_DIM, cmd);
#endif
  SerialAT.print(cmd); SerialAT.print("\r\n");
  String r; r.reserve(256);                  // avoids dozens of reallocations
  uint32_t t0 = millis();
  while (millis() - t0 < timeout) {
    while (SerialAT.available()) r += (char)SerialAT.read();
    if (r.endsWith("OK\r\n") || r.endsWith("ERROR\r\n") ||
        r.indexOf("+CME ERROR") >= 0 || r.indexOf("+CMS ERROR") >= 0) break;
    delay(5);
  }
#if UI_AT_DEBUG
  if (r.length()) ui_log("AT<", A_DIM, oneLine(r));
#endif
  scanUrcBlock(r);
  return r;
}

bool atOk(const String &c, uint32_t t = 3000) { return atSend(c, t).indexOf("OK") >= 0; }

String atValue(const String &cmd, const char *tag, uint32_t t = 3000)
{
  String r = atSend(cmd, t);
  int p = r.indexOf(tag); if (p < 0) return "";
  p += strlen(tag);
  int e = r.indexOf('\r', p); if (e < 0) e = r.length();
  String v = r.substring(p, e); v.trim();
  return v;
}

// ============================================================
//  10  MODEM POWER AND REGISTRATION
// ============================================================
void modemPowerOn()
{
  pinMode(MODEM_RESET_PIN, OUTPUT); digitalWrite(MODEM_RESET_PIN, HIGH);
  pinMode(MODEM_PWRKEY_PIN, OUTPUT);
  digitalWrite(MODEM_PWRKEY_PIN, LOW);  delay(100);
  digitalWrite(MODEM_PWRKEY_PIN, HIGH); delay(100);   // A7670 wants a 100 ms pulse
  digitalWrite(MODEM_PWRKEY_PIN, LOW);
}

bool waitForModem(uint32_t timeout = 25000)
{
  uint32_t t0 = millis();
  while (millis() - t0 < timeout) {
    if (atSend("AT", 1000).indexOf("OK") >= 0) return true;
    serviceFast();
    delay(400);
  }
  return false;
}

// Never leave the modem stuck in flight mode.
bool modemEnsureFullFunction()
{
  for (int i = 0; i < 3; i++) {
    String f = atValue("AT+CFUN?", "+CFUN:", 5000);
    if (f.length() && f.toInt() == 1) return true;
    logWarn("modem in flight mode, switching the radio on");
    atOk("AT+CFUN=1", 15000); delay(4000);
  }
  return false;
}

// Exactly one PIN attempt, so the card never runs into the PUK.
bool waitSimReady(uint32_t timeout = 40000)
{
  bool pinTried = false;
  uint32_t t0 = millis(), note = 0;
  modemEnsureFullFunction();

  while (millis() - t0 < timeout) {
    String r = atSend("AT+CPIN?", 5000);
    if (r.indexOf("+CPIN: READY") >= 0) { logOk("SIM ready"); modemEnsureFullFunction(); return true; }
    if (r.indexOf("SIM PUK") >= 0) { logErr("SIM locked with PUK"); return false; }
    if (r.indexOf("SIM PIN") >= 0) {
      if (!SIM_PIN.length()) { logErr("SIM wants a PIN, set SIM_PIN"); return false; }
      if (pinTried) { logErr("PIN was not accepted, no second try"); return false; }
      pinTried = true;
      logInfo("sending the PIN once");
      String res = atSend(String("AT+CPIN=\"") + SIM_PIN + "\"", 12000);
      if (res.indexOf("ERROR") >= 0) { logErr("PIN rejected"); return false; }
      delay(4000); continue;
    }
    // SIM busy right after the PIN is normal, just keep waiting
    if (millis() - note > 6000) { note = millis(); logInfo("SIM not ready yet"); }
    serviceFast();
    delay(1500);
  }
  logErr("SIM never became ready");
  return false;
}

int regState(const char *cmd, const char *tag)
{
  String v = atValue(cmd, tag, 3000);
  int c = v.indexOf(','); if (c < 0) return -1;
  return v.substring(c + 1).toInt();
}

// The A7670E is LTE only, so CEREG is what really counts. CREG stays 0.
bool networkRegistered()
{
  int e = regState("AT+CEREG?", "+CEREG:"); if (e == 1 || e == 5) return true;
  int g = regState("AT+CGREG?", "+CGREG:"); if (g == 1 || g == 5) return true;
  int c = regState("AT+CREG?",  "+CREG:");  return (c == 1 || c == 5);
}

// Powers up the modem. Returns false when there is no coverage, in which
// case the caller should go straight back to sleep.
bool modemBegin()
{
  if (modemUp && netRegistered) return true;

  logInfo("powering up the modem");
  pinMode(MODEM_DTR_PIN, OUTPUT); digitalWrite(MODEM_DTR_PIN, LOW);
  pinMode(MODEM_RING_PIN, INPUT);
  SerialAT.setRxBufferSize(2048);
  SerialAT.begin(MODEM_BAUDRATE, SERIAL_8N1, MODEM_RX_PIN, MODEM_TX_PIN);
  modemUp = true;
  modemPowerOn();

  if (!waitForModem()) { logErr("modem does not answer"); modemUp = false; return false; }
  atOk("ATE0");                              // echo off, needed for parsing
  atOk("AT+CMEE=2");                         // verbose errors

  simReady = waitSimReady();
  if (!simReady) { logErr("no SIM, nothing will work"); return false; }

  logInfo("waiting for the network, up to " + String(NET_TIMEOUT_MS / 1000) + " s");
  uint32_t t0 = millis();
  while (millis() - t0 < NET_TIMEOUT_MS) {
    if (networkRegistered()) { netRegistered = true; break; }
    if (ignitionInterrupt()) break;          // the rider is here, react now
    serviceFast();
    delay(1500);
  }

  if (!netRegistered) {
    rtcNoNetCount++;
    rtcNoNetTotal++;
    logWarn("no coverage, failure number " + String(rtcNoNetCount));
    return false;
  }

  rtcNoNetCount = 0;
  rtcLastNetMin = totalMin();
  digitalWrite(BOARD_LED_PIN, HIGH);
  String csq = atValue("AT+CSQ", "+CSQ:"); if (csq.length()) netRssi = csq.toInt();
  netOperator = quoted(atValue("AT+COPS?", "+COPS:", 5000), 0);
  logOk("registered, " + String(-113 + 2 * netRssi) + " dBm");

  atOk("AT+CMGF=1");                         // SMS text mode
  atOk("AT+CSCS=\"GSM\"");
  if (!atOk("AT+CPMS=\"ME\",\"ME\",\"ME\"")) atOk("AT+CPMS=\"SM\",\"SM\",\"SM\"");
  atOk("AT+CNMI=2,1,0,0,0");                 // report incoming messages
  if (strlen(SMSC_NUMBER)) atOk(String("AT+CSCA=\"") + SMSC_NUMBER + "\",145", 5000);

  String cnum = atValue("AT+CNUM", "+CNUM:", 5000);
  if (cnum.length()) simNumber = quoted(cnum, 1);
  return true;
}

void modemEnd()
{
  if (!modemUp) return;
  if (gnssActive) gnssPower(false);
  logInfo("shutting the modem down");
  atOk("AT+CPOF", 8000);
  delay(2500);
  SerialAT.end();
  pinMode(MODEM_TX_PIN,  INPUT);             // do not feed a powered-down modem
  pinMode(MODEM_RX_PIN,  INPUT);
  pinMode(MODEM_DTR_PIN, INPUT);
  digitalWrite(MODEM_PWRKEY_PIN, LOW);
  digitalWrite(BOARD_LED_PIN, LOW);
  modemUp = false; netRegistered = false; simReady = false;
}

// ============================================================
//  11  SMS
// ============================================================
// Sends exactly one message, no length check.
bool sendSmsPart(const String &number, const String &text)
{
  if (!number.length()) return false;
  if (!modemUp || !netRegistered) { logErr("cannot send SMS without a network"); return false; }

  logSms("sending to " + number + " (" + String(text.length()) + " chars)");
  atOk("AT+CMGF=1");
  SerialAT.print("AT+CMGS=\""); SerialAT.print(number); SerialAT.print("\"\r\n");

  bool prompt = false; String pre; uint32_t t0 = millis();
  while (millis() - t0 < 8000 && !prompt) {
    while (SerialAT.available()) { char c = SerialAT.read(); pre += c; if (c == '>') { prompt = true; break; } }
    delay(5);
  }
  if (!prompt) { logErr("no send prompt: " + oneLine(pre)); SerialAT.write(0x1B); return false; }

  SerialAT.print(text); SerialAT.write(0x1A);   // Ctrl+Z sends it

  String r; t0 = millis();
  while (millis() - t0 < 60000) {
    while (SerialAT.available()) r += (char)SerialAT.read();
    if (r.indexOf("+CMGS:") >= 0 || r.indexOf("ERROR") >= 0) break;
    delay(10);
  }
  scanUrcBlock(r);
  bool ok = r.indexOf("+CMGS:") >= 0;
  if (ok) { smsSent++; rtcSmsSentTotal++; logOk("SMS delivered"); }
  else     logErr("send failed: " + oneLine(r));
  ui_bar(true);
  return ok;
}

// Splits long texts at line breaks. The A7670 rejects anything above
// 160 characters in text mode.
bool sendSms(const String &number, const String &text)
{
  if (text.length() <= SMS_PART_LEN + 10) return sendSmsPart(number, text);

  String parts[SMS_MAX_PARTS];
  uint8_t n = 0;
  String cur;
  int pos = 0;

  while (pos < (int)text.length() && n < SMS_MAX_PARTS) {
    int nl = text.indexOf('\n', pos);
    if (nl < 0) nl = text.length();
    String line = text.substring(pos, nl);
    pos = nl + 1;

    while (line.length() > SMS_PART_LEN) {     // hard split an oversized line
      if (cur.length()) { parts[n++] = cur; cur = ""; if (n >= SMS_MAX_PARTS) break; }
      parts[n++] = line.substring(0, SMS_PART_LEN);
      line = line.substring(SMS_PART_LEN);
      if (n >= SMS_MAX_PARTS) break;
    }
    if (n >= SMS_MAX_PARTS) break;

    if (cur.length() + line.length() + 1 > SMS_PART_LEN) { parts[n++] = cur; cur = ""; }
    if (cur.length()) cur += "\n";
    cur += line;
  }
  if (cur.length() && n < SMS_MAX_PARTS) parts[n++] = cur;
  if (n == 0) return false;

  logSms("splitting the text into " + String(n) + " messages");
  bool all = true;
  for (uint8_t i = 0; i < n; i++) {
    String body = (n > 1) ? String(i + 1) + "/" + String(n) + " " + parts[i] : parts[i];
    if (!sendSmsPart(number, body)) all = false;
    if (i + 1 < n) delay(1500);                // give the network some room
  }
  return all;
}

// ============================================================
//  12  PREPAID BALANCE OVER USSD
// ============================================================
// Finds the first amount shaped like 12,34 or 12.34. An amount followed
// by EUR wins over any other number in the text.
int32_t parseBalanceCent(const String &txt)
{
  int32_t best = -1, first = -1;

  for (unsigned i = 0; i < txt.length(); i++) {
    if (!isDigit(txt[i])) continue;
    if (i > 0 && (isDigit(txt[i - 1]) || txt[i - 1] == ',' || txt[i - 1] == '.')) continue;

    unsigned j = i;
    while (j < txt.length() && isDigit(txt[j])) j++;
    if (j >= txt.length() || (txt[j] != ',' && txt[j] != '.')) continue;

    unsigned k = j + 1, digits = 0;
    while (k < txt.length() && isDigit(txt[k]) && digits < 2) { k++; digits++; }
    if (digits == 0) continue;

    int32_t euro = txt.substring(i, j).toInt();
    int32_t cent = txt.substring(j + 1, k).toInt();
    if (digits == 1) cent *= 10;
    int32_t total = euro * 100 + cent;
    if (first < 0) first = total;

    String tail = txt.substring(k, min((unsigned)(k + 8), (unsigned)txt.length()));
    tail.toUpperCase();
    if (tail.indexOf("EUR") >= 0) { best = total; break; }
  }
  return (best >= 0) ? best : first;
}

String balanceString()
{
  if (rtcBalanceCent < 0) return "unknown";
  return String(rtcBalanceCent / 100) + "." +
         (rtcBalanceCent % 100 < 10 ? "0" : "") + String(rtcBalanceCent % 100) + " EUR";
}

// Returns the raw operator text, or an empty string on failure.
String queryBalance(uint32_t timeout = 30000)
{
  if (!BAL_ENABLED || !modemUp || !netRegistered) return "";

  logInfo("querying balance with " + String(BAL_USSD));
  atOk("AT+CSCS=\"GSM\"");
  atOk("AT+CUSD=1", 3000);

  String buf = atSend(String("AT+CUSD=1,\"") + BAL_USSD + "\",15", 8000);

  // The answer arrives as a URC and can take several seconds
  uint32_t t0 = millis();
  while (millis() - t0 < timeout && buf.indexOf("+CUSD:") < 0) {
    while (SerialAT.available()) buf += (char)SerialAT.read();
    delay(50);
  }

  int p = buf.indexOf("+CUSD:");
  if (p < 0) { logWarn("no USSD reply"); return ""; }

  String resp = quoted(buf.substring(p), 0);
  if (!resp.length()) { logWarn("USSD reply without text"); return ""; }

  logOk("operator says: " + oneLine(resp));

  int32_t cent = parseBalanceCent(resp);
  if (cent >= 0) {
    rtcBalanceCent = cent;
    rtcBalCheckMin = totalMin();
    logOk("balance " + balanceString());
  } else {
    logWarn("no amount found in the text");
  }
  atOk("AT+CUSD=2", 3000);                   // close the session
  return resp;
}

// Scheduled check plus warning, both rate limited.
void checkBalance(bool maySend, bool force = false)
{
  if (!BAL_ENABLED || !modemUp || !netRegistered) return;

  uint32_t now = totalMin();
  bool due = force || rtcBalCheckMin == 0 || (now - rtcBalCheckMin >= BAL_CHECK_HOURS * 60);
  if (!due) return;

  if (!queryBalance().length()) return;
  if (rtcBalanceCent < 0 || !maySend) return;

  if (rtcBalanceCent < (int32_t)(BAL_MIN_EUR * 100)) {
    if (rtcBalWarnMin && now - rtcBalWarnMin < BAL_WARN_HOURS * 60) return;
    logWarn("balance below " + String(BAL_MIN_EUR, 2) + " EUR");
    String m = "GATE: low prepaid balance\n";
    m += balanceString() + " left on the SIM\n";
    m += "Please top up or the tracker cannot send SMS.";
    if (sendSms(ADMIN_NUMBER, m)) rtcBalWarnMin = now;
  }
}

// ============================================================
//  13  GNSS
// ============================================================
double nmeaToDeg(double ddmm)
{
  double d = floor(fabs(ddmm) / 100.0);
  double v = d + (fabs(ddmm) - d * 100.0) / 60.0;
  return (ddmm < 0) ? -v : v;
}

// Some A7670 firmware builds report ddmm.mmmm, others plain decimal degrees.
double toDegLat(double v) { return (fabs(v) > 90.0)  ? nmeaToDeg(v) : v; }
double toDegLon(double v) { return (fabs(v) > 180.0) ? nmeaToDeg(v) : v; }

bool gnssPower(bool on)
{
  if (!modemUp) return false;
  if (!on) { gnssActive = false; atOk("AT+CGNSSPWR=0", 5000); logGps("GNSS off"); return true; }

  logGps("starting GNSS");
  String r = atSend("AT+CGNSSPWR=1", 5000);
  if (r.indexOf("OK") < 0 && r.indexOf("READY") < 0) { logErr("GNSS start rejected"); return false; }

  uint32_t t0 = millis(); String buf;
  while (millis() - t0 < 15000) {
    while (SerialAT.available()) buf += (char)SerialAT.read();
    if (buf.indexOf("READY") >= 0) break;
    delay(20);
  }
  scanUrcBlock(buf);
  gnssActive = true;
  atOk("AT+CGNSSMODE=3", 3000);              // GPS + GLONASS + BeiDou
  return true;
}

bool queryGnss(GpsFix &f)
{
  String r = atSend("AT+CGNSSINFO", 3000);
  int p = r.indexOf("+CGNSSINFO:"); if (p < 0) return false;
  int e = r.indexOf('\r', p); if (e < 0) e = r.length();
  String d = r.substring(p + 11, e); d.trim();
  if (field(d, 0).length() == 0) return false;      // no fix

  double rl = field(d, 5).toDouble(), ro = field(d, 7).toDouble();
  if (rl == 0 && ro == 0) return false;

  f.lat = toDegLat(rl); f.lon = toDegLon(ro);
  if (field(d, 6) == "S") f.lat = -fabs(f.lat);
  if (field(d, 8) == "W") f.lon = -fabs(f.lon);

  f.sats = field(d, 1).toInt() + field(d, 2).toInt() + field(d, 3).toInt() + field(d, 4).toInt();
  f.alt = field(d, 11).toFloat();
  f.speedKmh = field(d, 12).toFloat() * 1.852f;     // knots to km/h
  f.hdop = field(d, 15).toFloat();

  String dt = field(d, 9), tm = field(d, 10);
  if (dt.length() >= 6 && tm.length() >= 6) {
    f.day  = dt.substring(0, 2).toInt();
    f.mon  = dt.substring(2, 4).toInt();
    f.year = 2000 + dt.substring(4, 6).toInt();
    f.hh   = tm.substring(0, 2).toInt();
    f.mm   = tm.substring(2, 4).toInt();
    f.ss   = tm.substring(4, 6).toInt();
    f.utc  = dt.substring(0, 2) + "." + dt.substring(2, 4) + ".20" + dt.substring(4, 6) + " " +
             tm.substring(0, 2) + ":" + tm.substring(2, 4) + ":" + tm.substring(4, 6);
  } else f.utc = "";

  f.valid = true; f.fromRtc = false; f.stamp = millis();
  return true;
}

void storeFix(const GpsFix &f)
{
  rtcFixValid = true; rtcLat = f.lat; rtcLon = f.lon; rtcSats = f.sats;
}

bool waitForFix(uint32_t timeoutMs)
{
  if (!gnssActive && !gnssPower(true)) return false;
  logGps("waiting for a fix, up to " + String(timeoutMs / 1000) + " s");
  uint32_t t0 = millis();
  GpsFix f;
  while (millis() - t0 < timeoutMs) {
    if (queryGnss(f)) {
      lastFix = f; storeFix(f);
      logOk("fix after " + String((millis() - t0) / 1000) + " s, " + String(f.sats) + " satellites");
      return true;
    }
    pumpModem();
    for (int i = 0; i < 20; i++) {           // 2 s, but responsive to the key
      if (ignitionInterrupt()) { logInfo("fix search interrupted"); return false; }
      serviceFast();
      delay(100);
    }
  }
  logWarn("no fix within the time window");
  return false;
}

String mapsLink(const GpsFix &f)
{
  return "https://maps.google.com/?q=" + String(f.lat, 6) + "," + String(f.lon, 6);
}

// ============================================================
//  14  MESSAGE TEXTS
// ============================================================
String positionText()
{
  GpsFix f;
  bool fresh = gnssActive && queryGnss(f);
  if (fresh) { lastFix = f; storeFix(f); }

  if (!lastFix.valid)
    return gnssActive ? "No GPS fix yet. Try again in one or two minutes."
                      : "GNSS is off. Send GPS ON to enable it.";

  String s;
  if (lastFix.fromRtc && !fresh) s += "Last position before sleep\n";
  else if (!fresh)               s += "Last known position (" +
                                      String((millis() - lastFix.stamp) / 60000UL) + " min ago)\n";
  else                           s += "Current position\n";

  s += mapsLink(lastFix) + "\n";
  s += "Sat " + String(lastFix.sats);
  s += " | HDOP " + String(lastFix.hdop, 1);
  s += " | " + String(lastFix.speedKmh, 0) + " km/h";
  s += " | " + String(lastFix.alt, 0) + " m";
  if (lastFix.utc.length()) s += "\n" + lastFix.utc + " UTC";
  return s;
}

String statusText()
{
  String csq = atValue("AT+CSQ", "+CSQ:");
  if (csq.length()) netRssi = csq.toInt();
  readClimate();
  vbat = readVbat();

  GpsFix f;
  bool fresh = gnssActive && queryGnss(f);
  if (fresh) lastFix = f;

  String s = "GATE STATUS\n";
  s += "Ignition " + String(readIgnition() ? "ON" : "off");
  s += " | Alarm " + String(rtcAlarmMode ? "ON" : "off") + "\n";
  s += "Batt " + String(vbat, 2) + " V";
  if (vbat < BATT_CRIT_V)     s += " CRITICAL";
  else if (vbat < BATT_LOW_V) s += " low";
  s += "\n";
  if (!isnan(temperature)) {
    s += String(temperature, 1) + " C";
    if (!isnan(humidity)) s += " | " + String(humidity, 0) + " % RH";
    s += "\n";
  }
  s += "Net " + String(netRssi == 99 ? String("?") : String(-113 + 2 * netRssi) + " dBm");
  if (netOperator.length()) s += " " + netOperator;
  s += "\nCredit " + balanceString() + "\n";
  s += "GNSS ";
  s += gnssActive ? (fresh ? String(f.sats) + " sat fix" : String("no fix")) : String("off");
  s += " | VIB " + String(vibEvents) + "\n";
  s += "Track " + String(trackInterval ? String(trackInterval / 60000UL) + " min" : String("off"));
  s += " | Boot " + String(rtcBootCount);
  s += " | " + String(totalMin()) + " min";
  return s;
}

String helpText()
{
  return "GATE commands\n"
         "LOC position\n"
         "STATUS data\n"
         "TRACK <min> / TRACK OFF\n"
         "GPS ON / OFF\n"
         "ALARM ON / OFF\n"
         "GATE | SW2\n"
         "BUZZER | SIREN\n"
         "WIFI ON / OFF\n"
         "BALANCE | SLEEP | REBOOT";
}

String alarmText()
{
  String s = "ALARM! Motion with the ignition off.\n";
  s += positionText();
  s += "\nBatt " + String(vbat, 2) + " V";
  s += "\nSend ALARM OFF to stop.";
  return s;
}

// ============================================================
//  15  COMMAND HANDLING
// ============================================================
void handleCommand(const String &from, const String &raw)
{
  String cmd = raw; cmd.trim(); cmd.toUpperCase();
  logSms("from " + from + " -> \"" + cmd + "\"");

  if (RESTRICT_ADMIN && !sameNumber(from, ADMIN_NUMBER)) {
    logWarn("sender is not the admin number, discarded");
    return;
  }

  if (cmd == "LOC" || cmd == "POS" || cmd == "WHERE" || cmd == "?") {
    if (!gnssActive) { gnssPower(true); waitForFix(GNSS_TIMEOUT_MS); }
    sendSms(from, positionText());
  }
  else if (cmd == "STATUS" || cmd == "INFO") sendSms(from, statusText());
  else if (cmd == "HELP")                    sendSms(from, helpText());
  else if (cmd.startsWith("TRACK")) {
    String a = cmd.substring(5); a.trim();
    if (a == "OFF" || a == "0") {
      trackInterval = 0;
      sendSms(from, "Tracking off.");
    } else {
      uint32_t m = (a == "ON" || a == "") ? 5 : a.toInt();
      if (m < 1) m = 1;
      if (m > 1440) m = 1440;
      trackInterval = m * 60000UL; trackTarget = from; trackLast = millis();
      if (!gnssActive) gnssPower(true);
      sendSms(from, "Tracking on, every " + String(m) + " min.");
    }
  }
  else if (cmd == "GPS ON")  sendSms(from, gnssPower(true) ? "GNSS on." : "GNSS start failed.");
  else if (cmd == "GPS OFF") { gnssPower(false); sendSms(from, "GNSS off."); }
  else if (cmd == "ALARM ON") {
    rtcAlarmMode = true; rtcAlarmStartMin = totalMin();
    if (!gnssActive) gnssPower(true);
    sendSms(from, "Alarm mode ON. Reporting every " + String(ALARM_SMS_MIN) + " min.");
  }
  else if (cmd == "ALARM OFF") {
    rtcAlarmMode = false; sirenOff();
    sendSms(from, "Alarm mode OFF.");
  }
  else if (cmd == "GATE" || cmd == "DOOR") {
    remotePress(1, GATE_PULSE_MS);
    sendSms(from, "Door pulse sent.");
  }
  else if (cmd == "SW2") { remotePress(2, GATE_PULSE_MS); sendSms(from, "Button 2 sent."); }
  else if (cmd == "BUZZER" || cmd == "BEEP") {
    buzzerOn(2000);
    sendSms(from, "Buzzer for 2 s.");
  }
  else if (cmd == "SIREN") { sirenOn(10000); sendSms(from, "Siren for 10 s."); }
  else if (cmd == "WIFI ON") {
    wifiStart();
    sendSms(from, "Wi-Fi on.\nSSID " + WIFI_SSID + "\nhttp://" + WiFi.softAPIP().toString());
  }
  else if (cmd == "WIFI OFF") { wifiStop(); sendSms(from, "Wi-Fi off."); }
  else if (cmd == "BALANCE" || cmd == "CREDIT") {
    String rawTxt = queryBalance();
    if (!rawTxt.length())         sendSms(from, "Balance query failed.");
    else if (rtcBalanceCent >= 0) sendSms(from, "Credit: " + balanceString());
    else                          sendSms(from, "Reply without an amount:\n" + oneLine(rawTxt));
  }
  else if (cmd == "SLEEP") {
    sendSms(from, "Going to sleep. Wake on ignition or motion.");
    delay(2000); goToSleep(CHECK_MINUTES);
  }
  else if (cmd == "REBOOT" || cmd == "RESET") {
    sendSms(from, "Restarting..."); delay(2000); ESP.restart();
  }
  else sendSms(from, "Unknown command.\n" + helpText());
  ui_bar(true);
}

void readAndHandleSms(int index)
{
  String r = atSend("AT+CMGR=" + String(index), 6000);
  int h = r.indexOf("+CMGR:");
  if (h < 0) { atOk("AT+CMGD=" + String(index)); return; }
  int le = r.indexOf('\n', h); if (le < 0) return;
  String sender = quoted(r.substring(h, le), 1);      // 0 = status, 1 = sender
  int be = r.lastIndexOf("\r\nOK"); if (be < le) be = r.length();
  String body = r.substring(le + 1, be); body.trim();
  atOk("AT+CMGD=" + String(index));                   // free the slot
  if (sender.length() && body.length()) handleCommand(sender, body);
}

// Fallback in case a +CMTI notification was lost. With all set to true it
// also picks up messages that are already flagged as read, which happens
// when a delivery is interrupted halfway through.
int pollUnread(bool all)
{
  if (!modemUp || !netRegistered) return 0;
  String r = atSend(all ? "AT+CMGL=\"ALL\"" : "AT+CMGL=\"REC UNREAD\"", 12000);
  if (!r.length() || r.indexOf("ERROR") >= 0) return 0;
  int p = 0, n = 0;
  while ((p = r.indexOf("+CMGL:", p)) >= 0) {
    int i = r.substring(p + 6).toInt();
    if (i > 0) { queueSms(i); n++; }
    p += 6;
  }
  if (n) logSms("inbox: " + String(n) + (all ? " stored" : " unread"));
  return n;
}

void pollUnread() { pollUnread(false); }

void processPending(uint32_t maxMs);

// Stays awake for a while after registering so the network can deliver
// messages that were stored while the modem was off. Returns as soon as
// nothing new has arrived for SMS_QUIET_MS.
void collectSms(uint32_t maxMs)
{
  if (!modemUp || !netRegistered) return;

  logSms("listening for stored messages, " + String(SMS_MIN_LISTEN / 1000) +
         " to " + String(maxMs / 1000) + " s");
  uint32_t t0       = millis();
  uint32_t lastFind = millis();
  uint32_t lastPoll = 0;
  int      handled  = 0;

  // the first sweep also picks up anything still sitting in memory
  if (pollUnread(true)) lastFind = millis();

  while (millis() - t0 < maxMs) {
    pumpModem();                       // catches +CMTI as it arrives

    if (pendingCount > 0) {
      lastFind = millis();
      while (pendingCount > 0) {
        int idx = pendingSms[0];
        for (int i = 1; i < pendingCount; i++) pendingSms[i - 1] = pendingSms[i];
        pendingCount--;
        readAndHandleSms(idx);
        handled++;
        rtcSmsHandled++;
        rtcLastSmsMin = totalMin();
      }
      lastFind = millis();             // answering takes time, restart the clock
    }

    if (millis() - lastPoll > 5000) {  // belt and braces if a URC was missed
      lastPoll = millis();
      if (pollUnread(false)) lastFind = millis();
    }

    // Never give up before the minimum window has passed, no matter how
    // quiet it is. That window is what the network needs to deliver.
    if (millis() - t0 > SMS_MIN_LISTEN && millis() - lastFind > SMS_QUIET_MS) break;

    serviceFast();
    ui_bar();
    delay(50);
  }

  logSms(String(handled) + " message(s) handled in " + String((millis() - t0) / 1000) + " s");
}

void processPending(uint32_t maxMs)
{
  uint32_t t0 = millis();
  while (pendingCount > 0 && millis() - t0 < maxMs) {
    int idx = pendingSms[0];
    for (int i = 1; i < pendingCount; i++) pendingSms[i - 1] = pendingSms[i];
    pendingCount--;
    readAndHandleSms(idx);
  }
}

// ============================================================
//  16  BATTERY WARNING
// ============================================================
// True while the reading cannot be trusted: right after the key is turned
// the starter pulls the rail down to nine or ten volts, and a divider
// reading below BATT_SANE_MIN means nothing is connected at all.
bool batteryReadingUsable()
{
  if (vbat < BATT_SANE_MIN) return false;
  if (ignOnSince && millis() - ignOnSince < BATT_CRANK_MS) return false;
  return true;
}

void checkBattery(bool maySend)
{
  vbat = readVbat();

  // rearm the warning once the battery has recovered
  if (vbat > BATT_RECOVER_V && rtcBattWarned) {
    rtcBattWarned = false;
    logInfo("battery recovered, warning rearmed");
  }

  if (!batteryReadingUsable()) return;
  if (vbat >= BATT_LOW_V) return;
  if (!maySend) return;

  if (BATT_WARN_ONCE && rtcBattWarned) return;

  uint32_t now = totalMin();
  if (rtcBattWarnMin && now - rtcBattWarnMin < BATT_WARN_HOURS * 60) return;

  // measure again after a moment, a single dip should not send anything
  delay(500);
  float second = readVbat();
  if (second >= BATT_LOW_V) { logInfo("battery dip only, no warning"); return; }
  vbat = second;

  logWarn("battery low: " + String(vbat, 2) + " V");
  if (!modemBegin()) return;

  String s = (vbat < BATT_CRIT_V) ? "GATE: battery CRITICAL\n" : "GATE: battery low\n";
  s += String(vbat, 2) + " V measured\n";
  s += "Warning below " + String(BATT_LOW_V, 1) + " V\n";
  s += (vbat < BATT_CRIT_V) ? "Empty and taking damage, please charge."
                            : "About a quarter left, please check.";

  if (sendSms(ADMIN_NUMBER, s)) { rtcBattWarnMin = now; rtcBattWarned = true; }
}


// ============================================================
//  17  SETTINGS IN FLASH
// ============================================================
Preferences prefs;

void loadSettings()
{
  prefs.begin("gate", true);
  ADMIN_NUMBER        = prefs.getString("admin",  DEF_ADMIN_NUMBER);
  SIM_PIN             = prefs.getString("pin",    DEF_SIM_PIN);
  WIFI_SSID           = prefs.getString("ssid",   DEF_WIFI_SSID);
  WIFI_PASS           = prefs.getString("wpass",  DEF_WIFI_PASS);
  CHECK_MINUTES       = prefs.getUInt  ("check",  CHECK_MINUTES);
  VIB_MIN_EVENTS      = prefs.getUChar ("vibev",  VIB_MIN_EVENTS);
  ALARM_ENTRY_DELAY_S = prefs.getUInt  ("entry",  ALARM_ENTRY_DELAY_S);
  ALARM_SMS_MIN       = prefs.getUInt  ("asms",   ALARM_SMS_MIN);
  BATT_LOW_V          = prefs.getFloat ("battlo", BATT_LOW_V);
  GATE_AUTO           = prefs.getBool  ("gauto",  GATE_AUTO);
  prefs.end();

  if (WIFI_PASS.length() < 8) WIFI_PASS = DEF_WIFI_PASS;   // WPA2 minimum
  logInfo("settings loaded, admin " + ADMIN_NUMBER + ", AP " + WIFI_SSID);
}

void saveSettings()
{
  prefs.begin("gate", false);
  prefs.putString("admin",  ADMIN_NUMBER);
  prefs.putString("pin",    SIM_PIN);
  prefs.putString("ssid",   WIFI_SSID);
  prefs.putString("wpass",  WIFI_PASS);
  prefs.putUInt  ("check",  CHECK_MINUTES);
  prefs.putUChar ("vibev",  VIB_MIN_EVENTS);
  prefs.putUInt  ("entry",  ALARM_ENTRY_DELAY_S);
  prefs.putUInt  ("asms",   ALARM_SMS_MIN);
  prefs.putFloat ("battlo", BATT_LOW_V);
  prefs.putBool  ("gauto",  GATE_AUTO);
  prefs.end();
  logOk("settings saved to flash");
}

void factoryReset()
{
  prefs.begin("gate", false);
  prefs.clear();
  prefs.end();
  logWarn("settings cleared, restarting");
}

// ============================================================
//  18  WEB INTERFACE
// ============================================================
WebServer server(80);
bool     wifiActive   = false;
uint32_t wifiLastSeen = 0;
String   otaReject;                          // empty means the upload is fine
String   webCmd;                             // queued by core 0, run by core 1
String   webCmdReply;                        // last result, shown in the UI


// Unique per chip, taken from the eFuse MAC. Useful for telling several
// boards apart and for support questions.
String chipSerial()
{
  uint64_t mac = ESP.getEfuseMac();
  char b[20];
  snprintf(b, sizeof(b), "%04X%08X",
           (uint16_t)(mac >> 32), (uint32_t)mac);
  return String(b);
}

String jsonData()
{
  // Runs on core 0. It must not touch the modem, the AT layer belongs to
  // core 1. Only cached values are read here, the main loop keeps lastFix
  // up to date every ten seconds anyway.
  String j = "{";
  j += "\"speed\":"  + String(lastFix.valid ? lastFix.speedKmh : 0, 1);
  j += ",\"fix\":"   + String(lastFix.valid && !lastFix.fromRtc ? "true" : "false");
  j += ",\"gnss\":"  + String(gnssActive ? "true" : "false");
  j += ",\"sats\":"  + String(lastFix.valid ? lastFix.sats : 0);
  j += ",\"lat\":"   + String(lastFix.lat, 6);
  j += ",\"lon\":"   + String(lastFix.lon, 6);
  j += ",\"hdop\":"  + String(lastFix.hdop, 1);
  j += ",\"temp\":"  + (isnan(temperature) ? String("null") : String(temperature, 1));
  j += ",\"hum\":"   + (isnan(humidity)    ? String("null") : String(humidity, 1));
  j += ",\"batt\":"  + String(vbat, 2);
  j += ",\"battLow\":"  + String(BATT_LOW_V, 1);
  j += ",\"battCrit\":" + String(BATT_CRIT_V, 1);
  j += ",\"ign\":"   + String(ignitionOn ? "true" : "false");
  j += ",\"net\":"   + String(netRegistered ? "true" : "false");
  j += ",\"rssi\":"  + String(netRssi == 99 ? 0 : -113 + 2 * netRssi);
  j += ",\"alarm\":" + String(rtcAlarmMode ? "true" : "false");
  j += ",\"gate\":"  + String(gateRunning ? "true" : "false");
  j += ",\"siren\":" + String(sirenUntil ? "true" : "false");
  j += ",\"busy\":"  + String(webCmd.length() ? "true" : "false");
  j += ",\"reply\":\"" + webCmdReply + "\"";
  j += ",\"up\":"    + String(millis() / 1000);
  j += ",\"boot\":"  + String(rtcBootCount);
  j += ",\"vib\":"   + String(vibEvents);
  j += "}";
  return j;
}

// Escapes what JSON cannot carry raw. The log holds plain ASCII, so
// quotes and backslashes are the only real concern.
String jsonEscape(const char *p)
{
  String o; o.reserve(strlen(p) + 8);
  for (; *p; p++) {
    if (*p == '"' || *p == '\\') { o += '\\'; o += *p; }
    else if ((uint8_t)*p < 0x20)   { }
    else                            o += *p;
  }
  return o;
}

// Returns the lines the browser has not seen yet. The client sends the
// index it last received, so only the new tail goes over the air.
String jsonLog(uint32_t from)
{
  String j; j.reserve(2048);
  j = "{\"head\":" + String(logHead);

  uint32_t first = (logHead > LOG_LINES) ? logHead - LOG_LINES : 0;
  if (from < first) from = first;

  j += ",\"from\":" + String(from) + ",\"lines\":[";
  bool comma = false;

  if (logMux && xSemaphoreTake(logMux, pdMS_TO_TICKS(100)) == pdTRUE) {
    for (uint32_t i = from; i < logHead; i++) {
      if (comma) j += ',';
      j += '"' + jsonEscape(logRing[i % LOG_LINES]) + '"';
      comma = true;
      if (j.length() > 6000) break;          // keep the response small
    }
    xSemaphoreGive(logMux);
  }
  j += "]}";
  return j;
}

String jsonSettings()
{
  String j = "{";
  j += "\"admin\":\"" + ADMIN_NUMBER + "\"";
  j += ",\"pin\":\""  + SIM_PIN + "\"";
  j += ",\"ssid\":\"" + WIFI_SSID + "\"";
  j += ",\"wpass\":\""+ WIFI_PASS + "\"";
  j += ",\"vibev\":"  + String(VIB_MIN_EVENTS);
  j += ",\"entry\":"  + String(ALARM_ENTRY_DELAY_S);
  j += ",\"asms\":"   + String(ALARM_SMS_MIN);
  j += ",\"check\":"  + String(CHECK_MINUTES);
  j += ",\"gauto\":"  + String(GATE_AUTO ? "true" : "false");
  j += ",\"armdel\":" + String(ARM_DELAY_MIN);
  j += ",\"aquiet\":" + String(ALARM_QUIET_MIN);
  j += ",\"battlo\":" + String(BATT_LOW_V, 1);
  j += ",\"battcr\":" + String(BATT_CRIT_V, 1);
  j += ",\"bonce\":"  + String(BATT_WARN_ONCE ? "true" : "false");
  j += ",\"serial\":\"" + chipSerial() + "\"";
  j += ",\"cores\":"  + String(ESP.getChipCores());
  j += ",\"heap\":"   + String(ESP.getFreeHeap() / 1024);
  j += ",\"sketch\":" + String(ESP.getSketchSize() / 1024);
  j += ",\"free\":"   + String(ESP.getFreeSketchSpace() / 1024);
  j += ",\"build\":\"" + String(__DATE__) + " " + String(__TIME__) + "\"";
  j += ",\"wkTimer\":"  + String(rtcWakeTimer);
  j += ",\"wkMotion\":" + String(rtcWakeMotion);
  j += ",\"wkIgn\":"    + String(rtcWakeIgnition);
  j += ",\"nonet\":"    + String(rtcNoNetTotal);
  j += ",\"smsIn\":"    + String(rtcSmsHandled);
  j += ",\"smsOut\":"   + String(rtcSmsSentTotal);
  j += ",\"lastNet\":"  + String(rtcLastNetMin ? (int32_t)(totalMin() - rtcLastNetMin) : -1);
  j += ",\"lastSms\":"  + String(rtcLastSmsMin ? (int32_t)(totalMin() - rtcLastSmsMin) : -1);
  j += ",\"uptime\":"   + String(totalMin());
  j += "}";
  return j;
}

void wifiStart()
{
  if (wifiActive) return;

  WiFi.mode(WIFI_AP);
  WiFi.softAP(WIFI_SSID.c_str(), WIFI_PASS.c_str());
  delay(150);

  server.on("/", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send_P(200, "text/html", PAGE_MAIN);
  });
  server.on("/settings", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send_P(200, "text/html", PAGE_SET);
  });
  server.on("/api/data", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send(200, "application/json", jsonData());
  });
  server.on("/control", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send_P(200, "text/html", PAGE_CTRL);
  });
  server.on("/log", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send_P(200, "text/html", PAGE_LOG);
  });
  server.on("/api/log", HTTP_GET, []() {
    wifiLastSeen = millis();
    uint32_t from = server.hasArg("from") ? server.arg("from").toInt() : 0;
    server.send(200, "application/json", jsonLog(from));
  });
  server.on("/api/cmd", HTTP_POST, []() {
    wifiLastSeen = millis();
    String c = server.arg("c");
    c.trim(); c.toUpperCase();
    if (!c.length()) { server.send(400, "application/json", "{\"ok\":false}"); return; }
    if (webCmd.length()) { server.send(200, "application/json", "{\"ok\":false,\"msg\":\"busy\"}"); return; }
    webCmd = c;                              // core 1 picks it up in loop()
    server.send(200, "application/json", "{\"ok\":true}");
  });
  server.on("/api/settings", HTTP_GET, []() {
    wifiLastSeen = millis();
    server.send(200, "application/json", jsonSettings());
  });
  server.on("/api/settings", HTTP_POST, []() {
    wifiLastSeen = millis();
    if (server.hasArg("admin"))  ADMIN_NUMBER = server.arg("admin");
    if (server.hasArg("pin"))    SIM_PIN      = server.arg("pin");
    if (server.hasArg("ssid") && server.arg("ssid").length() >= 1) WIFI_SSID = server.arg("ssid");
    if (server.hasArg("wpass") && server.arg("wpass").length() >= 8) WIFI_PASS = server.arg("wpass");
    if (server.hasArg("vibev"))  VIB_MIN_EVENTS      = constrain(server.arg("vibev").toInt(), 1, 10);
    if (server.hasArg("entry"))  ALARM_ENTRY_DELAY_S = constrain(server.arg("entry").toInt(), 0, 900);
    if (server.hasArg("asms"))   ALARM_SMS_MIN       = constrain(server.arg("asms").toInt(), 1, 60);
    if (server.hasArg("check"))  CHECK_MINUTES       = constrain(server.arg("check").toInt(), 5, 720);
    if (server.hasArg("battlo")) BATT_LOW_V          = constrain(server.arg("battlo").toFloat(), 9.0f, 13.0f);
    if (server.hasArg("battcr")) BATT_CRIT_V         = constrain(server.arg("battcr").toFloat(), 8.0f, 12.5f);
    if (server.hasArg("armdel")) ARM_DELAY_MIN       = constrain(server.arg("armdel").toInt(), 0, 240);
    if (server.hasArg("aquiet")) ALARM_QUIET_MIN     = constrain(server.arg("aquiet").toInt(), 1, 240);
    if (server.hasArg("bonce"))  BATT_WARN_ONCE      = (server.arg("bonce") == "1");
    if (server.hasArg("gauto"))  GATE_AUTO           = (server.arg("gauto") == "1");
    saveSettings();
    server.send(200, "application/json", "{\"ok\":true}");
  });
  // ---- over the air firmware update ----
  server.on("/api/update", HTTP_POST,
    []() {
      bool bad = Update.hasError() || otaReject.length();
      server.sendHeader("Connection", "close");
      server.send(200, "application/json",
                  bad ? "{\"ok\":false,\"msg\":\"" + (otaReject.length() ? otaReject : String("write error")) + "\"}"
                      : "{\"ok\":true}");
      if (!bad) { delay(400); ESP.restart(); }
    },
    []() {
      HTTPUpload &up = server.upload();
      if (up.status == UPLOAD_FILE_START) {
        wifiLastSeen = millis();
        String n = up.filename; n.toLowerCase();

        // merged.bin starts at address 0 and contains the bootloader. Written
        // into an app partition it bricks the board until it is reflashed over
        // USB, so refuse it outright. Same for the bootloader and the
        // partition table, neither belongs in an OTA image.
        if (n.indexOf("merged") >= 0 || n.indexOf("bootloader") >= 0 ||
            n.indexOf("partition") >= 0) {
          logErr("refused " + up.filename + ", this is not an OTA image");
          otaReject = "wrong file, use the plain .ino.bin";
          return;
        }
        if (!n.endsWith(".bin")) {
          logErr("refused " + up.filename + ", not a .bin");
          otaReject = "not a .bin file";
          return;
        }

        otaReject = "";
        logWarn("firmware upload started: " + up.filename);
        if (!Update.begin(UPDATE_SIZE_UNKNOWN)) {
          otaReject = "no room in the OTA partition";
          logErr("update could not start, check the partition scheme");
        }
      } else if (up.status == UPLOAD_FILE_WRITE) {
        if (otaReject.length()) return;
        wifiLastSeen = millis();
        if (Update.write(up.buf, up.currentSize) != up.currentSize) logErr("write failed");
      } else if (up.status == UPLOAD_FILE_END) {
        if (otaReject.length()) return;
        if (Update.end(true)) logOk("firmware written, " + String(up.totalSize / 1024) + " kB, restarting");
        else { otaReject = "image rejected"; logErr("update failed, the old firmware stays active"); }
      }
    });

  server.on("/api/reboot", HTTP_POST, []() {
    server.send(200, "application/json", "{\"ok\":true}");
    delay(300);
    ESP.restart();
  });
  server.onNotFound([]() { server.sendHeader("Location", "/"); server.send(302, "text/plain", ""); });

  server.begin();
  wifiActive   = true;
  wifiLastSeen = millis();
  startBackgroundTask();

  logOk("Wi-Fi access point up: " + WIFI_SSID + "  http://" + WiFi.softAPIP().toString());
}

void wifiStop()
{
  if (!wifiActive) return;
  server.stop();
  WiFi.softAPdisconnect(true);
  WiFi.mode(WIFI_OFF);
  wifiActive = false;
  logInfo("Wi-Fi access point stopped");
}

// Runs in the main loop. Also shuts the AP down when nobody is connected
// and nothing has been requested for a while, which saves 60 to 80 mA.
void wifiTick()
{
  if (!wifiActive) return;
  server.handleClient();

  if (WiFi.softAPgetStationNum() > 0) wifiLastSeen = millis();
  else if (millis() - wifiLastSeen > WIFI_IDLE_OFF_MS) {
    logInfo("no client for a while, shutting the access point down");
    wifiStop();
  }
}

// ============================================================
//  19  BACKGROUND TASK ON THE SECOND CORE
// ============================================================
// The Arduino loop() always runs on core 1. Everything that talks to the
// modem stays there, because the AT layer is not reentrant. Core 0 gets
// the work that is independent of it: serving the web interface and
// sampling the climate sensor and the battery. That keeps the UI smooth
// while the main loop is stuck in a 30 second AT command.
TaskHandle_t coreTaskHandle = nullptr;

void backgroundTask(void *)
{
  logInfo("background task running on core " + String(xPortGetCoreID()));

  uint32_t lastSensor = 0;
  for (;;) {
    wifiTick();                         // web server, cheap when idle

    if (millis() - lastSensor > 2000) {
      lastSensor = millis();
      readClimate();                    // takes the I2C lock itself
      float v = readVbat();
      if (v > BATT_SANE_MIN) vbat = v;
    }

    vTaskDelay(pdMS_TO_TICKS(10));      // yields, keeps the watchdog happy
  }
}

void startBackgroundTask()
{
  if (coreTaskHandle) return;
  xTaskCreatePinnedToCore(backgroundTask, "gate_bg", 8192, nullptr, 1,
                          &coreTaskHandle, 0);       // 0 = second core
}

void stopBackgroundTask()
{
  if (!coreTaskHandle) return;
  vTaskDelete(coreTaskHandle);
  coreTaskHandle = nullptr;
  logInfo("background task stopped");
}

// ============================================================
//  20  DEEP SLEEP
// ============================================================
// The internal pull resistors are switched off during deep sleep. They
// have to be armed through the RTC IO driver instead, and the pad must
// be put into RTC mode first or the setting has no effect at all.
void armRtcPulls()
{
  rtc_gpio_init((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_set_direction((gpio_num_t)VIBRATION_PIN, RTC_GPIO_MODE_INPUT_ONLY);
  rtc_gpio_pulldown_dis((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_pullup_en((gpio_num_t)VIBRATION_PIN);

  rtc_gpio_init((gpio_num_t)IGNITION_PIN);
  rtc_gpio_set_direction((gpio_num_t)IGNITION_PIN, RTC_GPIO_MODE_INPUT_ONLY);
  rtc_gpio_pullup_dis((gpio_num_t)IGNITION_PIN);
  // Same reasoning as in setup: the internal pull-down loads the external
  // divider so hard that the line never reaches the high threshold, and
  // ext1 would never fire.
  if (IGNITION_EXT_DIVIDER) rtc_gpio_pulldown_dis((gpio_num_t)IGNITION_PIN);
  else                      rtc_gpio_pulldown_en((gpio_num_t)IGNITION_PIN);

  esp_sleep_pd_config(ESP_PD_DOMAIN_RTC_PERIPH, ESP_PD_OPTION_ON);
  delay(50);
}

// Waits for the shock line to go quiet, then arms ext0 against the level
// it settled on. Returns true when the wake source is active.
bool armMotionWake()
{
  if (!VIB_WAKE_ENABLED) { logWarn("motion wake-up disabled by configuration"); return false; }

  uint32_t t0    = millis();
  uint32_t since = millis();
  int      lvl   = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);

  while (millis() - since < VIB_QUIET_MS && millis() - t0 < VIB_SETTLE_TIMEOUT_MS) {
    int now = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);
    if (now != lvl) { lvl = now; since = millis(); }
    delay(10);
  }

  if (millis() - t0 >= VIB_SETTLE_TIMEOUT_MS)
    logWarn("shock line never went quiet, arming against the last level");

  lvl = rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN);
  esp_sleep_enable_ext0_wakeup((gpio_num_t)VIBRATION_PIN, lvl ? 0 : 1);

  logInfo(String("motion wake armed after ") + String(millis() - t0) + " ms, contact " +
          (lvl ? "open, waking on LOW" : "closed, waking on HIGH"));
  return true;
}

void goToSleep(uint32_t minutes)
{
  if (rtcNoNetCount >= NONET_BACKOFF && minutes < BACKOFF_MINUTES) {
    minutes = BACKOFF_MINUTES;
    logWarn("no coverage repeatedly, extending the pause to " + String(minutes) + " min");
  }

  // Sleeping with the key already turned makes no sense.
  if (readIgnition()) {
    logWarn("ignition is on, sleep aborted");
    ignitionOn = true;
    if (GATE_AUTO && !gateRunning) gateStart("ignition still on");
    return;
  }

  logInfo("going to sleep for " + String(minutes) + " min");

  if (lastFix.valid) storeFix(lastFix);

  gateStop();
  wifiStop();
  stopBackgroundTask();
  sirenOff();
  buzzerOff();
  modemEnd();
  remoteIdle();
  digitalWrite(BOARD_LED_PIN, LOW);

  armRtcPulls();
  bool vibArmed = armMotionWake();

  bool ignArmed = false;
  if (WAKE_ON_IGNITION) {
    if (rtc_gpio_get_level((gpio_num_t)IGNITION_PIN) == 0) {
      esp_sleep_enable_ext1_wakeup(1ULL << IGNITION_PIN, ESP_EXT1_WAKEUP_ANY_HIGH);
      ignArmed = true;
      logInfo("ignition wake armed on ext1, waking on HIGH");
    } else {
      logWarn("ignition line is already HIGH, ext1 not armed");
    }
  }

  esp_sleep_enable_timer_wakeup((uint64_t)minutes * 60ULL * 1000000ULL);

  SerialMon.println();
  ui_rule('-');
  SerialMon.println("  DEEP SLEEP for " + String(minutes) + " minutes");
  SerialMon.print("  wake on: ");
  if (vibArmed) SerialMon.print("motion GPIO " + String(VIBRATION_PIN) + ", ");
  if (ignArmed) SerialMon.print("ignition GPIO " + String(IGNITION_PIN) + ", ");
  SerialMon.println("timer after " + String(minutes) + " min");
  SerialMon.print("  levels at entry: IGN ");
  SerialMon.print(rtc_gpio_get_level((gpio_num_t)IGNITION_PIN)  ? "HIGH" : "LOW");
  SerialMon.print("   VIB ");
  SerialMon.println(rtc_gpio_get_level((gpio_num_t)VIBRATION_PIN) ? "HIGH" : "LOW");
  ui_rule('-');
  SerialMon.println();
  SerialMon.flush();
  delay(150);

  esp_deep_sleep_start();
}

// Runs on core 1. The web handler only queues the string, everything
// that touches the modem has to happen here.
void runWebCommand()
{
  if (!webCmd.length()) return;
  String c = webCmd;
  webCmd = "";
  logInfo("web command: " + c);

  if      (c == "GATE")      { remotePress(1, GATE_PULSE_MS); webCmdReply = "door pulse sent"; }
  else if (c == "SW2")       { remotePress(2, GATE_PULSE_MS); webCmdReply = "button 2 sent"; }
  else if (c == "GATE AUTO") { gateStart("web interface");    webCmdReply = "door remote repeating"; }
  else if (c == "GATE STOP") { gateStop();                    webCmdReply = "door remote stopped"; }
  else if (c == "SIREN")     { sirenOn(10000);                webCmdReply = "siren for 10 s"; }
  else if (c == "BUZZER")    { buzzerOn(2000);                webCmdReply = "buzzer"; }
  else if (c == "GPS ON")    { webCmdReply = gnssPower(true) ? "GNSS on" : "GNSS start failed"; }
  else if (c == "GPS OFF")   { gnssPower(false);              webCmdReply = "GNSS off"; }
  else if (c == "ALARM ON")  { rtcAlarmMode = true; rtcAlarmStartMin = totalMin();
                               rtcAlarmMotionMin = totalMin();
                               if (!gnssActive) gnssPower(true); webCmdReply = "alarm armed"; }
  else if (c == "ALARM OFF") { rtcAlarmMode = false; sirenOff(); webCmdReply = "alarm cleared"; }
  else if (c == "MODEM ON")  { webCmdReply = modemBegin() ? "modem registered" : "no coverage"; }
  else if (c == "BALANCE")   { queryBalance(); webCmdReply = "credit " + balanceString(); }
  else if (c == "LOCATE")    { webCmdReply = waitForFix(30000) ? "fix acquired" : "no fix yet"; }
  else if (c == "TESTSMS")   { webCmdReply = sendSms(ADMIN_NUMBER, statusText())
                                             ? "status sent by SMS" : "SMS failed"; }
  else if (c == "SLEEP")     { logWarn("sleep requested from the web interface");
                               delay(300); goToSleep(CHECK_MINUTES); }
  else if (c == "REBOOT")    { delay(300); ESP.restart(); }
  else                        webCmdReply = "unknown command";

  logInfo("web command done: " + webCmdReply);
}

// ============================================================
//  21  MOTION CONFIRMATION
// ============================================================
// Counts shocks inside the observation window. Only a run of them
// counts as a theft attempt, a single bump does not.
bool confirmVibration()
{
  logVib("motion detected, watching for " + String(VIB_WINDOW_MS / 1000) + " s");
  uint32_t t0 = millis();
  uint8_t  events = 0;
  bool     last = readVibration();

  while (millis() - t0 < VIB_WINDOW_MS) {
    if (readIgnition()) { logInfo("ignition came on, that was the rider"); return false; }

    bool now = readVibration();
    // Count every change of state. A contact closing and a contact opening
    // are both movement, and with a sticky ball switch the opening edge is
    // often the only one you get.
    if (now != last) {
      events++;
      logVib("edge " + String(events) + " of " + String(VIB_MIN_EVENTS) +
             (now ? "  contact closed" : "  contact opened"));
      if (events >= VIB_MIN_EVENTS) { logWarn("threshold reached, raising the alarm"); return true; }
    }
    last = now;
    serviceFast();
    ui_bar();
    delay(20);
  }
  logInfo("only " + String(events) + " edge(s), no alarm");
  return false;
}

// ============================================================
//  22  WAKE-UP ROUTINES
// ============================================================
// Short look into the inbox, then straight back to sleep.
void cycleCheckSms(uint32_t sleepMin)
{
  logInfo("scheduled wake-up, inbox check only");

  if (!modemBegin()) {
    logWarn("no coverage, back to sleep");
    goToSleep(sleepMin);
    return;                                  // only reached if the key came on
  }

  collectSms(SMS_SETTLE_MS);
  checkBattery(true);
  checkBalance(true);

  if (!rtcAlarmMode && !ignitionOn) goToSleep(sleepMin);
}

// Entry delay. Returns true when the alarm should really go off, false
// when the ignition came on in time and this was the owner after all.
// The waiting time is used to warm up the modem and the GNSS receiver,
// so a real theft still gets a position without extra delay.
bool alarmEntryDelay()
{
  if (ALARM_ENTRY_DELAY_S == 0) return true;

  logWarn("entry delay " + String(ALARM_ENTRY_DELAY_S) + " s, turn the ignition on to cancel");
  uint32_t deadline = millis() + ALARM_ENTRY_DELAY_S * 1000UL;
  bool prepared = false;
  uint32_t noteLast = 0;

  while (millis() < deadline) {
    if (readIgnition()) {
      ignitionOn = true;
      ignOnSince = millis();
      logOk("ignition switched on during the entry delay, alarm cancelled");
      return false;
    }

    // warm up in the background so the alarm SMS can go out immediately
    if (ALARM_PREP_IN_DELAY && !prepared) {
      prepared = true;
      if (modemBegin()) { gnssPower(true); pollUnread(); }
      else logWarn("no coverage during the entry delay");
    }

    if (modemUp) {
      pumpModem();
      GpsFix f;
      static uint32_t fixLast = 0;
      if (gnssActive && millis() - fixLast > 5000) {
        fixLast = millis();
        if (queryGnss(f)) { lastFix = f; storeFix(f); }
      }
    }

    if (millis() - noteLast > 30000) {
      noteLast = millis();
      logInfo("entry delay, " + String((deadline - millis()) / 1000) + " s left");
    }

    serviceFast();
    ui_bar();
    delay(50);
  }

  logWarn("entry delay expired without ignition, this is a theft attempt");
  return true;
}

// Theft alarm: get a position and report it.
// withDelay is false when an alarm from an earlier cycle is simply
// continuing, there is no point in waiting again in that case.
void cycleAlarm(bool withDelay = true)
{
  if (withDelay && !alarmEntryDelay()) {
    // owner arrived, hand over to normal operation
    rtcAlarmMode = false;
    rtcVibLoop   = 0;
    cycleActive();
    return;
  }

  rtcAlarmMode      = true;
  rtcAlarmStartMin  = totalMin();
  rtcAlarmMotionMin = totalMin();

  if (SIREN_ON_ALARM) sirenOn(SIREN_MAX_MS);

  // Bring the web interface up right away. Waiting until the modem and the
  // fix are done would leave the rider staring at a dead phone for a minute.
  if (WIFI_ON_IGNITION && readIgnition()) { ignitionOn = true; wifiStart(); }

  if (!modemBegin()) {
    if (ignitionOn) { rtcAlarmMode = false; cycleActive(); return; }
    logWarn("alarm but no coverage, short pause then retry");
    goToSleep(5);
    return;
  }
  if (ignitionOn) { rtcAlarmMode = false; sirenOff(); cycleActive(); return; }

  if (!lastFix.valid || lastFix.fromRtc) waitForFix(GNSS_TIMEOUT_MS);
  if (ignitionOn) { rtcAlarmMode = false; sirenOff(); cycleActive(); return; }

  vbat = readVbat();
  readClimate();

  if (sendSms(ADMIN_NUMBER, alarmText())) rtcAlarmSmsMin = totalMin();
  collectSms(SMS_SETTLE_MS);
}

// Ignition on: stay awake, keep firing the door remote, take commands.
void cycleActive()
{
  logOk("ignition on, device is active");
  ignOnSince = millis();

  // The rider is on the bike, so any alarm is over.
  if (rtcAlarmMode) {
    rtcAlarmMode = false;
    sirenOff();
    logOk("alarm mode cleared by the ignition");
  }
  rtcVibLoop = 0;

  // Door and web interface first, both are instant. The modem takes half a
  // minute and must not hold them up.
  if (GATE_AUTO) gateStart("ignition switched on");
  if (WIFI_ON_IGNITION) wifiStart();

  if (!modemBegin()) logWarn("no coverage, SMS commands are unavailable");
  else collectSms(SMS_SETTLE_MS);

  checkBattery(netRegistered);
  checkBalance(netRegistered);
}

// ============================================================
//  23  SETUP
// ============================================================
void setup()
{
  // First thing after every reset: put every output into a safe state so
  // nothing fires while flashing or during the boot sequence.
  remoteIdle();
  silenceOutputs();
  pinMode(BOARD_LED_PIN, OUTPUT); digitalWrite(BOARD_LED_PIN, LOW);

  // Release the RTC hold from the previous sleep, otherwise the pads stay
  // locked in their sleep configuration and digitalRead lies to us.
  // gpio_reset_pin also clears any leftover analog or matrix routing,
  // which rtc_gpio_deinit alone does not always do.
  rtc_gpio_deinit((gpio_num_t)VIBRATION_PIN);
  rtc_gpio_deinit((gpio_num_t)IGNITION_PIN);
  gpio_reset_pin((gpio_num_t)VIBRATION_PIN);
  gpio_reset_pin((gpio_num_t)IGNITION_PIN);


  pinMode(IGNITION_PIN,  INPUT);             // external divider sets the level
  pinMode(VIBRATION_PIN, INPUT);
  // Set the pull explicitly through the driver. pinMode alone does not
  // always survive the pad being handed back from the RTC subsystem.
  gpio_set_pull_mode((gpio_num_t)VIBRATION_PIN, GPIO_PULLUP_ONLY);
  gpio_set_pull_mode((gpio_num_t)IGNITION_PIN,
                     IGNITION_EXT_DIVIDER ? GPIO_FLOATING : GPIO_PULLDOWN_ONLY);
  analogReadResolution(12);
  analogSetPinAttenuation(VBAT_PIN, ADC_11db);

  SerialMon.begin(115200);
  delay(300);
  ui_init();
  loadSettings();

  i2cMux = xSemaphoreCreateMutex();
  logMux = xSemaphoreCreateMutex();
  gateTimerInit();
  startBackgroundTask();               // core 0 takes sensors and the web UI

  rtcBootCount++;
  esp_sleep_wakeup_cause_t causeEarly = esp_sleep_get_wakeup_cause();
  bool coldStart = (causeEarly == ESP_SLEEP_WAKEUP_UNDEFINED);

  // A cold start begins while the supply rail is still rising. Reading the
  // inputs during that window gives wrong levels on both pins, which is
  // exactly what makes the board fall asleep and look dead afterwards.
  if (coldStart) {
    logInfo("cold start, waiting " + String(SUPPLY_SETTLE_MS) + " ms for the supply");
    delay(SUPPLY_SETTLE_MS);
  }
  if (PIN_SELFTEST) pinSelfTest();

  switch (causeEarly) {
    case ESP_SLEEP_WAKEUP_EXT0:  wokeByVib = true; rtcWakeMotion++;   logWarn("woke up on motion"); break;
    case ESP_SLEEP_WAKEUP_EXT1:  wokeByIgn = true; rtcWakeIgnition++; logOk("woke up on ignition"); break;
    case ESP_SLEEP_WAKEUP_TIMER:                   rtcWakeTimer++;    logInfo("woke up on timer");  break;
    default:
      rtcNoNetCount = 0; rtcVibLoop = 0; rtcIgnOffMin = 0;
      logInfo("cold start");
      break;
  }

  ignitionOn = readIgnition();
  vbat       = readVbat();

  Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN, 100000);
  delay(20);
  sht31Ok = sht31Init();
  if (sht31Ok) readClimate();

  if (rtcFixValid) {
    lastFix.valid = true; lastFix.fromRtc = true;
    lastFix.lat = rtcLat; lastFix.lon = rtcLon; lastFix.sats = rtcSats;
    lastFix.stamp = millis();
  }

  ui_rule('-');
  SerialMon.println("  Boot " + String(rtcBootCount) +
                    "   |   Runtime " + String(totalMin()) + " min" +
                    "   |   Alarm " + String(rtcAlarmMode ? "ACTIVE" : "off"));
  SerialMon.println("  Ignition " + String(ignitionOn ? "ON" : "off") +
                    "   |   Battery " + String(vbat, 2) + " V" +
                    "   |   " + (sht31Ok && !isnan(temperature)
                        ? String(temperature, 1) + " C  " + String(humidity, 0) + " % RH"
                        : String("SHT31 missing")));
  if (rtcIgnOffMin && ARM_DELAY_MIN) {
    uint32_t since = totalMin() - rtcIgnOffMin;
    SerialMon.println("  Arming delay " +
                      String(since >= ARM_DELAY_MIN
                             ? String("elapsed, theft detection is live")
                             : String(ARM_DELAY_MIN - since) + " min left"));
  }
  SerialMon.println("  Wakes  timer " + String(rtcWakeTimer) +
                    " | motion " + String(rtcWakeMotion) +
                    " | ignition " + String(rtcWakeIgnition) +
                    "   SMS in " + String(rtcSmsHandled) +
                    " out " + String(rtcSmsSentTotal) +
                    "   no coverage " + String(rtcNoNetTotal));
  ui_rule('-');
  SerialMon.println();

  // ---------- decide what this wake-up is for ----------

  // 1) ignition on beats everything else. wokeByIgn covers the case where
  // ext1 fired but the level has already dropped again by the time we read it.
  if (ignitionOn || wokeByIgn) {
    ignitionOn = true;
    rtcVibLoop = 0;
    cycleActive();
    return;
  }

  // 2) an alarm is still running
  if (rtcAlarmMode) {
    uint32_t age = totalMin() - rtcAlarmStartMin;
    if (ALARM_QUIET_MIN && totalMin() - rtcAlarmMotionMin >= ALARM_QUIET_MIN && !wokeByVib) {
      rtcAlarmMode = false;
      logInfo("alarm cleared, " + String(ALARM_QUIET_MIN) + " min without motion");
      goToSleep(CHECK_MINUTES);
    }
    if (wokeByVib) rtcAlarmMotionMin = totalMin();
    if (age > ALARM_MAX_MIN) {
      rtcAlarmMode = false;
      logInfo("alarm cleared automatically after " + String(age) + " min");
      goToSleep(CHECK_MINUTES);
    }
    logWarn("alarm mode still active");
    cycleAlarm(false);            // no second entry delay
    return;
  }

  // 3) motion with the ignition off
  if (wokeByVib) {
    // Arming delay: right after the key goes off the rider is still at the
    // bike, packing up or pushing it into place. No alarm during that time.
    if (ARM_DELAY_MIN && rtcIgnOffMin) {
      uint32_t sinceOff = totalMin() - rtcIgnOffMin;
      if (sinceOff < ARM_DELAY_MIN) {
        logInfo("still within the arming delay, " +
                String(ARM_DELAY_MIN - sinceOff) + " min to go, ignoring motion");
        goToSleep(CHECK_MINUTES);
      }
    }

    // A run of wake-ups points at a stuck contact or a missing pull-up
    if (rtcVibLoop >= 5) {
      logErr("too many motion wake-ups, ignoring motion for 60 min");
      rtcVibLoop = 0;
      goToSleep(60);
    }
    rtcVibLoop++;

    if (confirmVibration()) { rtcVibLoop = 0; cycleAlarm(); return; }

    // confirmVibration returns false either because the shocks stopped or
    // because the key was turned. In the second case hand over to active
    // mode instead of going back to sleep.
    if (readIgnition()) {
      ignitionOn = true;
      rtcVibLoop = 0;
      cycleActive();
      return;
    }

    // False alarm: go back to sleep without ever touching the modem.
    // This single line is what keeps the battery alive.
    logInfo("false alarm, modem stays off");
    goToSleep(CHECK_MINUTES);
  }
  rtcVibLoop = 0;

  // 4) scheduled inbox check. After a cold start the first sleep is
  // deliberately short so the wake sources can be observed without
  // waiting a whole hour.
  cycleCheckSms(coldStart ? COLD_FIRST_MIN : CHECK_MINUTES);
}

// ============================================================
//  24  LOOP
// ============================================================
void loop()
{
  pumpModem();
  audioTick();
  gateTick();
  runWebCommand();

  // ---- count shocks ----
  bool v = readVibration();
  if (v != vibrationNow) {
    vibrationNow = v;
    vibEvents++;                             // both edges are movement
    if (rtcAlarmMode) rtcAlarmMotionMin = totalMin();
    ui_bar(true);
  }

  // ---- watch the ignition ----
  static uint32_t ignChanged = 0;
  bool ign = (digitalRead(IGNITION_PIN) == HIGH);
  if (ign != ignitionOn) {
    if (!ignChanged) ignChanged = millis();
    else if (millis() - ignChanged > 100) {
      ignitionOn = ign; ignChanged = 0;
      logOk(String("ignition ") + (ignitionOn ? "switched on" : "switched off"));
      if (ignitionOn) {
        if (rtcAlarmMode) {
          rtcAlarmMode = false;
          sirenOff();
          logOk("alarm mode cleared by the ignition");
          if (modemUp && netRegistered)
            sendSms(ADMIN_NUMBER, "GATE: alarm cleared, ignition is on.");
        }
        rtcVibLoop = 0;
        ignOnSince = millis();
        if (GATE_AUTO) gateStart("ignition switched on");
        if (WIFI_ON_IGNITION) wifiStart();
        if (!modemUp) modemBegin();
      } else {
        gateStop();
        wifiStop();
        ignOnSince    = 0;
        rtcIgnOffMin  = totalMin();      // starts the arming delay
        logInfo("arming delay of " + String(ARM_DELAY_MIN) + " min started");
      }
      ui_bar(true);
    }
  } else ignChanged = 0;

  // ---- incoming messages ----
  if (pendingCount > 0) processPending(60000);

  static uint32_t pollLast = 0;
  if (modemUp && netRegistered && millis() - pollLast > 60000) {
    pollLast = millis();
    pollUnread();
  }

  // ---- with the ignition on, keep GNSS running and keep retrying ----
  // In the underground garage the first attempt never gets a fix. Rather
  // than giving up after one timeout, restart the receiver periodically
  // for as long as the key is on, so a fix arrives the moment the bike
  // reaches daylight.
  static uint32_t gnssRetry = 0;
  if (ignitionOn && modemUp && millis() - gnssRetry > 60000) {
    gnssRetry = millis();
    if (!gnssActive) {
      logGps("ignition is on, starting the GNSS search");
      gnssPower(true);
    } else if (!lastFix.valid || lastFix.fromRtc) {
      logGps("still no fix, restarting the receiver");
      gnssPower(false);
      delay(300);
      gnssPower(true);
    }
  }

  // ---- keep the fix fresh so LOC answers immediately ----
  static uint32_t fixLast = 0;
  if (gnssActive && millis() - fixLast > 10000) {
    fixLast = millis();
    GpsFix f;
    bool had = lastFix.valid;
    if (queryGnss(f)) {
      lastFix = f; storeFix(f);
      if (!had) logOk("first fix, " + String(f.sats) + " satellites");
    }
  }

  // ---- slow housekeeping ----
  static uint32_t slowLast = 0;
  if (millis() - slowLast > 30000) {
    slowLast = millis();
    // climate and battery are sampled by the background task on core 0
    if (modemUp) {
      String csq = atValue("AT+CSQ", "+CSQ:", 2000);
      if (csq.length()) netRssi = csq.toInt();
      netRegistered = networkRegistered();
      digitalWrite(BOARD_LED_PIN, netRegistered ? HIGH : LOW);
    }

    // The web server and the modem both allocate freely. If the heap runs
    // dry the board crashes silently, so watch it and shed the AP first.
    uint32_t heap = ESP.getFreeHeap();
    if (heap < 24000) {
      logWarn("free heap down to " + String(heap / 1024) + " kB");
      if (wifiActive && WiFi.softAPgetStationNum() == 0) {
        logWarn("shutting the access point down to free memory");
        wifiStop();
      }
    }
    checkBattery(modemUp && netRegistered);
  }

  // ---- periodic tracking by SMS ----
  if (trackInterval && trackTarget.length() && millis() - trackLast >= trackInterval) {
    trackLast = millis();
    sendSms(trackTarget, positionText());
  }

  // ---- alarm mode reporting ----
  if (rtcAlarmMode) {
    uint32_t now = totalMin();
    if (vibrationNow) rtcAlarmMotionMin = now;      // still being moved

    bool quiet = ALARM_QUIET_MIN && (now - rtcAlarmMotionMin >= ALARM_QUIET_MIN);
    bool tooLong = (now - rtcAlarmStartMin > ALARM_MAX_MIN);

    if (quiet || tooLong) {
      rtcAlarmMode = false; sirenOff();
      String why = quiet ? String(ALARM_QUIET_MIN) + " min without motion"
                         : String(ALARM_MAX_MIN) + " min runtime";
      logInfo("alarm cleared, " + why);
      sendSms(ADMIN_NUMBER, "GATE: alarm cleared after " + why + ".");
    } else if (now - rtcAlarmSmsMin >= ALARM_SMS_MIN) {
      rtcAlarmSmsMin = now;
      sendSms(ADMIN_NUMBER, alarmText());
    }
  }

  // ---- go to sleep once there is nothing left to do ----
  static uint32_t idleSince = 0;
  bool busy = ignitionOn || rtcAlarmMode || trackInterval ||
              pendingCount > 0 || sirenUntil || buzzerUntil ||
              gateRunning ||
              (wifiActive && WiFi.softAPgetStationNum() > 0);

  if (busy || millis() < BOOT_GRACE_MS) idleSince = 0;
  else {
    if (!idleSince) {
      idleSince = millis();
      logInfo("idle, sleeping in " + String(IDLE_SLEEP_MS / 1000) + " s");
    } else if (millis() - idleSince >= IDLE_SLEEP_MS) goToSleep(CHECK_MINUTES);
  }

  ui_bar();
  delay(10);
}