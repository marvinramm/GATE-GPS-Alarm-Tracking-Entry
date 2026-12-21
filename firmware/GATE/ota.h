// ota.h: firmware update shared by the web upload and BLE
#pragma once
#include <Arduino.h>

// size 0 = unknown (web upload). Returns false with a message on error.
bool   otaBegin(size_t size, const char *source, String &err);
bool   otaWrite(const uint8_t *data, size_t len, String &err);
bool   otaEnd(String &err);          // verifies, the caller restarts
void   otaAbort();
bool   otaActive();
size_t otaWritten();
