// sensors.cpp
#include "sensors.h"
#include "config.h"
#include "state.h"
#include "log.h"
#include <Wire.h>

static SemaphoreHandle_t i2cMux = nullptr;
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

static uint8_t crc8(const uint8_t *d, int n)
{
  uint8_t c = 0xFF;
  for (int i = 0; i < n; i++) {
    c ^= d[i];
    for (int b = 0; b < 8; b++) c = (c & 0x80) ? (uint8_t)((c << 1) ^ 0x31) : (uint8_t)(c << 1);
  }
  return c;
}

static bool shtCmd(uint16_t cmd)
{
  Wire.beginTransmission(SHT31_ADDR);
  Wire.write((uint8_t)(cmd >> 8)); Wire.write((uint8_t)cmd);
  return Wire.endTransmission() == 0;
}

static bool shtRead(float &t, float &rh)
{
  if (!shtCmd(0x2400)) return false;          // single shot, high repeatability
  delay(20);
  if (Wire.requestFrom((int)SHT31_ADDR, 6) != 6) return false;
  uint8_t d[6];
  for (int i = 0; i < 6; i++) d[i] = Wire.read();
  if (crc8(d, 2) != d[2] || crc8(d + 3, 2) != d[5]) return false;
  t  = -45.0f + 175.0f * (((uint16_t)d[0] << 8 | d[1]) / 65535.0f);
  rh = 100.0f * (((uint16_t)d[3] << 8 | d[4]) / 65535.0f);
  return true;
}

void sensorsInit()
{
  i2cMux = xSemaphoreCreateMutex();
  adcMux = xSemaphoreCreateMutex();
  analogReadResolution(12);
  analogSetPinAttenuation(VBAT_PIN, ADC_11db);

  Wire.begin(I2C_SDA_PIN, I2C_SCL_PIN, 100000);
  shtCmd(0x30A2); delay(5);                   // soft reset
  float t, h;
  sht31Ok = shtRead(t, h);
  if (sht31Ok) { temperature = t; humidity = h; }
  else Wire.end();                            // rev 2 has no sensor, free the pins
  vbat = readVbat();
}

void sensorsSample()
{
  float v = readVbat();
  if (v > BATT_SANE_MIN) vbat = v;
  if (!sht31Ok) return;
  if (xSemaphoreTake(i2cMux, pdMS_TO_TICKS(200)) != pdTRUE) return;
  float t, h;
  if (shtRead(t, h)) { temperature = t; humidity = h; }
  xSemaphoreGive(i2cMux);
}
