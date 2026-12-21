// ota.cpp
#include "ota.h"
#include "log.h"
#include <Update.h>
#include <esp_ota_ops.h>

static volatile bool active = false;
static size_t written = 0, expected = 0;
static bool   firstChunk = true;

bool otaActive()     { return active; }
size_t otaWritten()  { return written; }

bool otaBegin(size_t size, const char *source, String &err)
{
  if (active) { err = "update already running"; return false; }
  const esp_partition_t *next = esp_ota_get_next_update_partition(nullptr);
  if (!next) { err = "no OTA partition, flash the full image over USB once"; return false; }
  if (size && size > next->size) { err = "image too large for the partition"; return false; }
  if (!Update.begin(size ? size : UPDATE_SIZE_UNKNOWN)) { err = "update could not start"; return false; }
  active = true; written = 0; expected = size; firstChunk = true;
  logWarn(String("firmware update started over ") + source +
          (size ? ", " + String(size / 1024) + " kB" : String("")));
  return true;
}

bool otaWrite(const uint8_t *data, size_t len, String &err)
{
  if (!active) { err = "no update running"; return false; }
  if (firstChunk && len) {
    firstChunk = false;
    // An application image starts with the magic byte 0xE9. The merged
    // image for an empty board starts with padding and would brick the
    // app partition, so it is refused here.
    if (data[0] != 0xE9) { otaAbort(); err = "not an application image (use GATE_vX.Y.Z.bin)"; return false; }
  }
  if (Update.write((uint8_t *)data, len) != len) { otaAbort(); err = "flash write failed"; return false; }
  written += len;
  if (expected && written > expected) { otaAbort(); err = "more data than announced"; return false; }
  return true;
}

bool otaEnd(String &err)
{
  if (!active) { err = "no update running"; return false; }
  if (expected && written != expected) { otaAbort(); err = "image incomplete"; return false; }
  bool ok = Update.end(true);
  active = false;
  if (!ok) { err = "image rejected, the old firmware stays"; logErr(err); return false; }
  logOk("firmware written, " + String(written / 1024) + " kB");
  return true;
}

void otaAbort()
{
  if (!active) return;
  Update.abort();
  active = false;
  logWarn("firmware update aborted");
}
