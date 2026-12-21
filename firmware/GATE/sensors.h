// sensors.h: battery voltage
#pragma once
#include <Arduino.h>

void  sensorsInit();          // ADC setup
float readVbat();             // averaged, calibrated, in V
void  sensorsSample();        // updates vbat
