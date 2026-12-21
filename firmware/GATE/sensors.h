// sensors.h: battery voltage and the optional SHT31 (rev 1 only)
#pragma once
#include <Arduino.h>

void  sensorsInit();          // ADC setup, SHT31 detection
float readVbat();             // averaged, calibrated, in V
void  sensorsSample();        // updates vbat, temperature, humidity
