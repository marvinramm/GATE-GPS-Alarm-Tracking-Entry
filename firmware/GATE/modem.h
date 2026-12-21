// modem.h: A7670E over AT commands - power, network, SMS, USSD, GNSS
#pragma once
#include <Arduino.h>
#include "state.h"

void   pumpModem();                        // reads URCs, queues new SMS
String atSend(const String &cmd, uint32_t timeout = 3000);
bool   atOk(const String &cmd, uint32_t timeout = 3000);
String atValue(const String &cmd, const char *tag, uint32_t timeout = 3000);

// Powers up and registers. Updates the coverage state. False means no
// network (or the key was turned during the wait).
bool   modemBegin();
void   modemEnd();
bool   networkRegistered();
void   modemRefreshSignal();               // CSQ + registration

// SMS. sendSms splits long texts. Without a network the text goes to the
// outbox in RTC memory and is sent with the next successful registration.
bool   sendSms(const String &number, const String &text);
bool   sendOrQueue(const String &text);    // to the admin number
void   collectSms(uint32_t maxMs);         // listen for stored messages
void   processPendingSms(uint32_t maxMs);
int    pollUnread(bool all = false);
int    pendingSmsCount();

// prepaid balance
String queryBalance(uint32_t timeout = 30000);
String balanceString();
void   checkBalance(bool force = false);

// GNSS
bool   gnssPower(bool on);
bool   queryGnss(GpsFix &f);
bool   waitForFix(uint32_t timeoutMs);
void   storeFix(const GpsFix &f);
String mapsLink(const GpsFix &f);

// outbox and coverage
uint8_t outboxCount();
void   outboxFlush();
void   coverageAtParking();                // called when the key goes off
String coverageText();
bool   sameNumber(const String &a, const String &b);
