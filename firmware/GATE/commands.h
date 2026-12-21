// commands.h: one command set for SMS, the app and the web interface
#pragma once
#include <Arduino.h>
#include "settings.h"

enum CmdSrc : uint8_t { SRC_SMS, SRC_BLE, SRC_WEB };

void   commandsInit();
// Queues a command for the main loop (core 1), where the modem lives.
// Commands that only touch the door remote or the buzzer run at once.
// Returns false when another command is still running.
bool   commandSubmit(const String &cmd, CmdSrc src);
bool   settingsSubmit(const KVList &kv, CmdSrc src);
bool   commandBusy();
void   commandRun();                  // main loop, core 1
String commandLastReply();            // for the web interface

void   handleSmsCommand(const String &from, const String &body);

String statusJson();                  // live data, web and app
String infoJson();                    // device information
String statusText();                  // SMS
String positionText();
String alarmText();
