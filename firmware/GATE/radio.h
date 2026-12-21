// radio.h: Wi-Fi access point with web interface, BLE for the app.
// Everything here runs on core 0. Core 1 belongs to the main loop and
// the door remote task.
#pragma once
#include <Arduino.h>

void radioInit();               // background task on core 0
void radioStopAll();            // before deep sleep
bool radioHasClients();         // a phone is connected (Wi-Fi or BLE)

void wifiStart();
void wifiStop();
bool wifiActive();

void bleStart();
void bleStop();
bool bleActive();
bool bleConnected();
void bleRespond(const String &cmd, bool ok, const String &msg);
void bleForgetAll();
