// sensors.cpp
#include "sensors.h"
#include "config.h"
#include "state.h"

static SemaphoreHandle_t adcMux = nullptr;

float readVbat()
{
  if (adcMux) xSemaphoreTake(adcMux, portMAX_DELAY);
  uint32_t sum = 0;
  for (uint8_t i = 0; i < ADC_AVG; i++) { sum += analogReadMilliVolts(VBAT_PIN); delayMicroseconds(200); }
  if (adcMux) xSemaphoreGive(adcMux);
  float mv = sum / (float)ADC_AVG;
  return (mv / 1000.0f) * ((R_TOP + R_BOTTOM) / R_BOTTOM) * VBAT_CAL + VBAT_OFFSET;
}

void sensorsInit()
{
  adcMux = xSemaphoreCreateMutex();
  analogReadResolution(12);
  analogSetPinAttenuation(VBAT_PIN, ADC_11db);
  vbat = readVbat();
}

void sensorsSample()
{
  float v = readVbat();
  if (v > BATT_SANE_MIN) vbat = v;
}
