// io.cpp
#include "io.h"
#include "config.h"
#include "state.h"
#include "log.h"
#include <driver/gpio.h>
#include <esp_timer.h>

// ---- inputs ----
bool readIgnition()
{
  int hits = 0;
  for (int i = 0; i < 5; i++) { if (digitalRead(IGNITION_PIN) == HIGH) hits++; delay(2); }
  return hits >= 3;
}

bool readVibration() { return digitalRead(VIBRATION_PIN) == LOW; }

// The shock switch closes for a few milliseconds only, polling misses most
// of it. Every edge is counted in an interrupt, contact bounce inside
// VIB_DEAD_US counts once.
static volatile uint32_t vibCount = 0;
static volatile uint32_t vibLastUs = 0;
static bool vibIrqOn = false;

static void IRAM_ATTR vibIsr()
{
  uint32_t now = micros();
  if (now - vibLastUs >= VIB_DEAD_US) { vibCount = vibCount + 1; vibLastUs = now; }
}

void vibIrqStart()
{
  if (vibIrqOn) return;
  attachInterrupt(digitalPinToInterrupt(VIBRATION_PIN), vibIsr, CHANGE);
  vibIrqOn = true;
}

void vibIrqStop()
{
  if (!vibIrqOn) return;
  detachInterrupt(digitalPinToInterrupt(VIBRATION_PIN));
  vibIrqOn = false;
}

uint32_t vibEdges() { return vibCount; }

bool ignitionInterrupt()
{
  if (ignitionOn) return false;
  if (digitalRead(IGNITION_PIN) != HIGH) return false;
  delay(20);
  if (digitalRead(IGNITION_PIN) != HIGH) return false;
  ignitionOn = true;
  ignOnSince = millis();
  logOk("ignition came on");
  return true;
}

void pinSelfTest()
{
  const int N = 100;
  int ignHigh = 0, vibLow = 0;
  for (int i = 0; i < N; i++) {
    if (digitalRead(IGNITION_PIN) == HIGH) ignHigh++;
    if (digitalRead(VIBRATION_PIN) == LOW) vibLow++;
    delay(5);
  }
  String ign = String(ignHigh) + "/" + N + " high";
  if (ignHigh > 5 && ignHigh < N - 5) ign += ", UNSTABLE";
  String vib = String(vibLow) + "/" + N + " low";
  if (vibLow > 5 && vibLow < N - 5) vib += ", UNSTABLE, check the pull-up";
  logInfo("pin test ignition " + ign + ", shock " + vib);
}

// ---- buzzer ----
static volatile uint32_t buzzerUntil = 0;

void buzzerOn(uint32_t ms)
{
  if (ms > BUZZER_MAX_MS) ms = BUZZER_MAX_MS;
  buzzerUntil = millis() + ms;
  if (!buzzerUntil) buzzerUntil = 1;
  digitalWrite(BUZZER_PIN, HIGH);
}
void buzzerOff()     { digitalWrite(BUZZER_PIN, LOW); buzzerUntil = 0; }
bool buzzerActive()  { return buzzerUntil != 0; }
void buzzerTick()    { if (buzzerUntil && (int32_t)(millis() - buzzerUntil) >= 0) buzzerOff(); }

// ---- door remote ----
enum GateReq : uint8_t { REQ_PRESS1 = 1, REQ_PRESS2, REQ_AUTO_ON, REQ_AUTO_OFF };

static QueueHandle_t     gateQueue  = nullptr;
static TaskHandle_t      gateTask   = nullptr;
static esp_timer_handle_t safetyTimer = nullptr;
static volatile bool     autoOn     = false;
static volatile uint32_t pulses     = 0;

static inline void releaseAll()
{
  gpio_set_level((gpio_num_t)REMOTE_SW1_PIN, 1);
  gpio_set_level((gpio_num_t)REMOTE_SW2_PIN, 1);
}

// Backup only: if the gate task were ever stalled while a button is held,
// this releases it no later than GATE_PULSE_MAX_MS.
static void safetyRelease(void *) { releaseAll(); }

static void pressFor(gpio_num_t pin, uint32_t ms)
{
  if (ms > GATE_PULSE_MAX_MS) ms = GATE_PULSE_MAX_MS;
  esp_timer_stop(safetyTimer);
  esp_timer_start_once(safetyTimer, (uint64_t)GATE_PULSE_MAX_MS * 1000ULL);
  gpio_set_level(pin, 0);
  vTaskDelay(pdMS_TO_TICKS(ms));
  gpio_set_level(pin, 1);
  esp_timer_stop(safetyTimer);
  pulses = pulses + 1;
}

static void gateTaskFn(void *)
{
  TickType_t lastRelease = 0;
  for (;;) {
    // while repeating, wake up for the next press, otherwise wait for a request
    TickType_t wait = portMAX_DELAY;
    if (autoOn) {
      TickType_t due = lastRelease + pdMS_TO_TICKS(GATE_PERIOD_MS);
      TickType_t now = xTaskGetTickCount();
      wait = (lastRelease == 0 || (int32_t)(due - now) <= 0) ? 0 : due - now;
    }
    uint8_t req = 0;
    if (xQueueReceive(gateQueue, &req, wait) == pdTRUE) {
      if (req == REQ_AUTO_ON)  { autoOn = true;  continue; }
      if (req == REQ_AUTO_OFF) { autoOn = false; releaseAll(); continue; }
      // single press, but never closer than one period to the last one
      TickType_t gap = xTaskGetTickCount() - lastRelease;
      if (lastRelease && gap < pdMS_TO_TICKS(GATE_PERIOD_MS))
        vTaskDelay(pdMS_TO_TICKS(GATE_PERIOD_MS) - gap);
      pressFor(req == REQ_PRESS2 ? (gpio_num_t)REMOTE_SW2_PIN : (gpio_num_t)REMOTE_SW1_PIN, GATE_PULSE_MS);
      lastRelease = xTaskGetTickCount();
      continue;
    }
    if (autoOn) {
      pressFor((gpio_num_t)REMOTE_SW1_PIN, GATE_PULSE_MS);
      lastRelease = xTaskGetTickCount();
    }
  }
}

void ioInit()
{
  // The remote buttons idle HIGH and fire LOW, the buzzer is active HIGH.
  pinMode(REMOTE_SW1_PIN, OUTPUT); pinMode(REMOTE_SW2_PIN, OUTPUT);
  releaseAll();
  pinMode(BUZZER_PIN, OUTPUT); digitalWrite(BUZZER_PIN, LOW);
  pinMode(BOARD_LED_PIN, OUTPUT); digitalWrite(BOARD_LED_PIN, LOW);
}

void gateInit()
{
  if (gateTask) return;
  esp_timer_create_args_t a = {};
  a.callback = &safetyRelease;
  a.name = "gate_safe";
  esp_timer_create(&a, &safetyTimer);
  gateQueue = xQueueCreate(8, sizeof(uint8_t));
  // core 1, priority 10: the Arduino loop on this core runs at 1
  xTaskCreatePinnedToCore(gateTaskFn, "gate", 3072, nullptr, 10, &gateTask, 1);
}

static void send(uint8_t r) { if (gateQueue) xQueueSend(gateQueue, &r, 0); }

void gateAutoStart(const char *why)
{
  if (autoOn) return;
  pulses = 0;
  send(REQ_AUTO_ON);
  logInfo(String("door remote repeating: ") + why);
}

void gateAutoStop()
{
  if (!autoOn) return;
  send(REQ_AUTO_OFF);
  logInfo("door remote stopped after " + String(pulses) + " presses");
}

bool gateAutoRunning()      { return autoOn; }
void gatePress(uint8_t b)   { send(b == 2 ? REQ_PRESS2 : REQ_PRESS1); logInfo("remote button " + String(b)); }
uint32_t gatePulseCount()   { return pulses; }
