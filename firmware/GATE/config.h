// ============================================================
//  GATE  -  GPS Alarm Tracking Entry
//  config.h: defaults, pins and fixed limits
// ============================================================
//  Everything marked "default" can be changed later in the web
//  interface or the app and is stored in flash. The values here are
//  what a fresh board starts with and what a factory reset restores.
#pragma once
#include <Arduino.h>

#define FW_VERSION  "3.0.1"
#define HW_REVISION "rev 1"

// ---- defaults, change before the first flash ----
#define DEF_ADMIN_NUMBER  "+4900000000000"   // only this number may send SMS commands
#define DEF_SIM_PIN       ""                 // empty if the SIM has no PIN
#define DEF_WIFI_SSID     "GATE-Ninja"
#define DEF_WIFI_PASS     "change-me"        // at least 8 characters
#define DEF_BLE_PIN       123456             // 6 digit passkey for pairing the app

// ---- default behaviour ----
#define DEF_CHECK_MIN       90    // inbox check interval while parked
#define DEF_COV_RETRY_H     12    // with bad coverage, try again after this long (0 = never)
#define DEF_VIB_EVENTS      3     // shocks inside VIB_WINDOW_MS that count as theft
#define DEF_ENTRY_DELAY_S   180   // grace time after a confirmed shock, key on cancels
#define DEF_ARM_DELAY_MIN   15    // no alarm this long after the key goes off
#define DEF_ALARM_SMS_MIN   5     // report interval while the alarm runs
#define DEF_ALARM_QUIET_MIN 15    // alarm clears after this long without motion
#define DEF_BATT_LOW_V      11.8f // one SMS below this, then no more timer wake-ups
#define DEF_BATT_CRIT_V     11.2f // same SMS, marked critical
#define DEF_GATE_AUTO       true  // fire the door remote with the ignition on
#define DEF_WIFI_ON_IGN     true  // start the access point with the ignition on

// ---- fixed limits ----
static const uint32_t NET_TIMEOUT_MS     = 45000;  // give up registering after this
static const uint32_t SMS_SETTLE_MS      = 60000;  // inbox listening window, hard limit
static const uint32_t SMS_MIN_LISTEN     = 25000;  // the SMSC needs 10 to 30 s to deliver
static const uint32_t SMS_QUIET_MS       = 10000;
static const uint32_t GNSS_TIMEOUT_MS    = 90000;
static const uint32_t IDLE_SLEEP_MS      = 20000;  // linger before sleeping
static const uint32_t BOOT_GRACE_MS      = 30000;  // never sleep right after a cold start
static const uint32_t SUPPLY_SETTLE_MS   = 500;
static const uint32_t COLD_FIRST_MIN     = 2;      // short first sleep after a cold start
static const uint32_t RADIO_IDLE_OFF_MS  = 600000; // Wi-Fi AP off after 10 min without client

static const uint32_t VIB_WINDOW_MS         = 10000;
static const uint32_t VIB_QUIET_MS          = 1500;
static const uint32_t VIB_SETTLE_TIMEOUT_MS = 8000;
static const uint8_t  VIB_LOOP_LIMIT        = 5;   // wake-ups in a row before motion is muted

static const uint32_t ALARM_MAX_MIN      = 240;    // hard limit for one alarm
static const uint32_t ALARM_RETRY_MIN[]  = {5, 10, 20, 30};   // no coverage while alarmed

// coverage: two failed registrations in a row, or parking with a signal at
// or below this CSQ value, marks the spot as bad (CSQ 5 = -103 dBm)
static const uint8_t  COV_FAILS_BAD      = 2;
static const int      COV_MIN_CSQ        = 5;

// battery
static const float    BATT_SANE_MIN      = 6.0f;   // below: nothing connected
static const float    BATT_RECOVER_V     = 12.4f;  // resting voltage that rearms the warning
static const uint32_t BATT_CRANK_MS      = 8000;   // ignore readings after the key turns
static const uint32_t BATT_RECHECK_MIN   = 120;    // resting check after a ride while latched

// prepaid balance
static const bool     BAL_ENABLED        = true;
static const char     BAL_USSD[]         = "*101#";  // balance query code of your operator
static const float    BAL_MIN_EUR        = 1.00f;
static const uint32_t BAL_CHECK_HOURS    = 24;
static const uint32_t BAL_WARN_HOURS     = 24;

// door remote. Holding a button of the transmitter longer than about 3 s
// starts its learning mode, so the press is hard limited.
static const uint32_t GATE_PULSE_MS      = 1000;
static const uint32_t GATE_PERIOD_MS     = 3000;
static const uint32_t GATE_PULSE_MAX_MS  = 1200;
static_assert(GATE_PULSE_MS <= 1500, "remote button must not be held that long");
static_assert(GATE_PERIOD_MS >= 3000, "the transmitter needs a pause between pulses");

static const uint32_t BUZZER_MAX_MS      = 10000;

// battery divider 510k over 100k
static const float    R_TOP              = 510000.0f;
static const float    R_BOTTOM           = 100000.0f;
static const float    VBAT_CAL           = 1.000f;   // gain trim against a multimeter
static const float    VBAT_OFFSET        = -0.20f;   // offset trim
static const uint8_t  ADC_AVG            = 32;

static const uint8_t  SHT31_ADDR         = 0x44;     // rev 1 only, detected at boot

static const uint16_t SMS_PART_LEN       = 150;
static const uint8_t  SMS_MAX_PARTS      = 4;
static const uint8_t  OUTBOX_SLOTS       = 4;        // SMS kept for later in RTC memory

// ---- pins ----
#define MODEM_TX_PIN        26
#define MODEM_RX_PIN        25
#define MODEM_PWRKEY_PIN     4
#define MODEM_RESET_PIN     27
#define MODEM_DTR_PIN       14
#define MODEM_RING_PIN      13
#define BOARD_LED_PIN       12
#define REMOTE_SW1_PIN      18   // LOW presses button 1 (garage door)
#define REMOTE_SW2_PIN      19   // LOW presses button 2
#define I2C_SDA_PIN         21
#define I2C_SCL_PIN         22
#define BUZZER_PIN          23   // HIGH is on
#define IGNITION_PIN        32   // HIGH means ignition on, divider 100k over 33k
#define VIBRATION_PIN       33   // LOW means shock, 100k pull-up
#define VBAT_PIN            35   // divider 510k over 100k
// GPIO 2 is not connected on rev 1.

#define MODEM_BAUDRATE  115200
#define SerialAT        Serial1
#define SerialMon       Serial

// The ignition divider (100k over 33k) gives 2.98 V at 12 V. The internal
// pull-down (about 45k) would drop that to 1.92 V, below the 2.48 V
// threshold, so the pad must stay floating.
static const bool     IGNITION_EXT_DIVIDER = true;
