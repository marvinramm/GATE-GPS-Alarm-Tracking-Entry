// radio.cpp
#include "radio.h"
#include "config.h"
#include "state.h"
#include "settings.h"
#include "commands.h"
#include "sensors.h"
#include "ota.h"
#include "log.h"
#include "modem.h"
#include "pages.h"
#include <WiFi.h>
#include <WebServer.h>
#include <BLE.h>
#include <esp_bt.h>

// Core 1 only sets these wishes, the background task on core 0 carries
// them out. That keeps every Wi-Fi, web and BLE call on one core.
static volatile bool wifiWanted = false, wifiOn = false;
static volatile bool bleWanted = false, bleOn = false;
static volatile bool restartPending = false;
static uint32_t restartAt = 0;
static uint32_t wifiLastSeen = 0;
static TaskHandle_t bgTask = nullptr;

void wifiStart()  { wifiWanted = true; }
void wifiStop()   { wifiWanted = false; }
bool wifiActive() { return wifiOn; }
void bleStart()   { bleWanted = true; }
void bleStop()    { bleWanted = false; }
bool bleActive()  { return bleOn; }

static void scheduleRestart(uint32_t ms) { restartAt = millis() + ms; restartPending = true; }

// ============================================================
//  web interface
// ============================================================
static WebServer server(80);
static String    webOtaError;
static bool      routesDone = false;

static String withReply(const String &json)
{
  String j = json.substring(0, json.length() - 1);
  return j + ",\"reply\":\"" + jsonEscape(commandLastReply().c_str()) + "\"}";
}

static String jsonLogFrom(uint32_t from)
{
  uint32_t head = logHead();
  uint32_t first = head > LOG_LINES ? head - LOG_LINES : 0;
  if (from < first) from = first;
  String j; j.reserve(2048);
  j = "{\"head\":" + String(head) + ",\"from\":" + String(from) + ",\"lines\":[";
  char buf[LOG_WIDTH];
  bool comma = false;
  uint32_t i = from;
  for (; i < head; i++) {
    if (!logGet(i, buf, sizeof(buf))) continue;
    if (comma) j += ',';
    j += '"' + jsonEscape(buf) + '"';
    comma = true;
    if (j.length() > 6000) { i++; break; }
  }
  return j + "],\"next\":" + String(i) + "}";
}

static void touch() { wifiLastSeen = millis(); }

static void setupRoutes()
{
  if (routesDone) return;
  routesDone = true;
  server.on("/", HTTP_GET, []() { touch(); server.send_P(200, "text/html", PAGE_MAIN); });
  server.on("/settings", HTTP_GET, []() { touch(); server.send_P(200, "text/html", PAGE_SET); });
  server.on("/control", HTTP_GET, []() { touch(); server.send_P(200, "text/html", PAGE_CTRL); });
  server.on("/log", HTTP_GET, []() { touch(); server.send_P(200, "text/html", PAGE_LOG); });
  server.on("/api/data", HTTP_GET, []() { touch(); server.send(200, "application/json", withReply(statusJson())); });
  server.on("/api/log", HTTP_GET, []() {
    touch();
    server.send(200, "application/json", jsonLogFrom(server.hasArg("from") ? server.arg("from").toInt() : 0));
  });
  server.on("/api/cmd", HTTP_POST, []() {
    touch();
    bool ok = commandSubmit(server.arg("c"), SRC_WEB);
    server.send(200, "application/json", ok ? "{\"ok\":true}" : "{\"ok\":false,\"msg\":\"busy\"}");
  });
  server.on("/api/settings", HTTP_GET, []() {
    touch();
    // settings and device information in one document for the page
    String s = settingsJson(), i = infoJson();
    String j = s.substring(0, s.length() - 1) + "," + i.substring(1, i.length() - 1) +
               ",\"cov\":\"" + String(rtcCovBad ? "bad" : "ok") + "\",\"lowBatt\":" +
               String(rtcLowBatt ? "true" : "false") + ",\"outbox\":" + String(outboxCount()) + "}";
    server.send(200, "application/json", j);
  });
  server.on("/api/settings", HTTP_POST, []() {
    touch();
    KVList kv;
    for (int i = 0; i < server.args(); i++) kv.push_back({server.argName(i), server.arg(i)});
    bool ok = settingsSubmit(kv, SRC_WEB);
    server.send(200, "application/json", ok ? "{\"ok\":true}" : "{\"ok\":false,\"msg\":\"busy\"}");
  });
  server.on("/api/update", HTTP_POST,
    []() {
      bool bad = webOtaError.length() > 0;
      server.sendHeader("Connection", "close");
      server.send(200, "application/json",
                  bad ? "{\"ok\":false,\"msg\":\"" + jsonEscape(webOtaError.c_str()) + "\"}" : String("{\"ok\":true}"));
      if (!bad) scheduleRestart(800);
    },
    []() {
      HTTPUpload &up = server.upload();
      touch();
      if (up.status == UPLOAD_FILE_START) {
        webOtaError = "";
        String n = up.filename; n.toLowerCase();
        if (n.indexOf("full") >= 0 || n.indexOf("merged") >= 0 || n.indexOf("bootloader") >= 0 ||
            n.indexOf("partition") >= 0 || !n.endsWith(".bin")) {
          webOtaError = "wrong file, use GATE_vX.Y.Z.bin";
          return;
        }
        String err;
        if (!otaBegin(0, "Wi-Fi", err)) webOtaError = err;
      } else if (up.status == UPLOAD_FILE_WRITE) {
        if (webOtaError.length()) return;
        String err;
        if (!otaWrite(up.buf, up.currentSize, err)) webOtaError = err;
      } else if (up.status == UPLOAD_FILE_END) {
        if (webOtaError.length()) return;
        String err;
        if (!otaEnd(err)) webOtaError = err;
      } else if (up.status == UPLOAD_FILE_ABORTED) {
        otaAbort();
        webOtaError = "upload aborted";
      }
    });
  server.on("/api/reboot", HTTP_POST, []() { server.send(200, "application/json", "{\"ok\":true}"); scheduleRestart(500); });
  server.onNotFound([]() { server.sendHeader("Location", "/"); server.send(302, "text/plain", ""); });
}

static void doWifiStart()
{
  WiFi.mode(WIFI_AP);
  WiFi.softAP(cfg.wifiSsid.c_str(), cfg.wifiPass.c_str());
  delay(100);
  setupRoutes();
  server.begin();
  wifiOn = true;
  touch();
  logOk("Wi-Fi access point " + cfg.wifiSsid + ", http://" + WiFi.softAPIP().toString());
}

static void doWifiStop()
{
  server.stop();
  WiFi.softAPdisconnect(true);
  WiFi.mode(WIFI_OFF);
  wifiOn = false;
  logInfo("Wi-Fi access point off");
}

// ============================================================
//  BLE
// ============================================================
static const BLEUUID SVC_UUID    ("47415445-0000-4c2b-9f1d-6a7e5a3b0001");
static const BLEUUID STATUS_UUID ("47415445-0000-4c2b-9f1d-6a7e5a3b0002");
static const BLEUUID CMD_UUID    ("47415445-0000-4c2b-9f1d-6a7e5a3b0003");
static const BLEUUID RESP_UUID   ("47415445-0000-4c2b-9f1d-6a7e5a3b0004");
static const BLEUUID SET_UUID    ("47415445-0000-4c2b-9f1d-6a7e5a3b0005");
static const BLEUUID INFO_UUID   ("47415445-0000-4c2b-9f1d-6a7e5a3b0006");
static const BLEUUID LOG_UUID    ("47415445-0000-4c2b-9f1d-6a7e5a3b0007");
static const BLEUUID OTAC_UUID   ("47415445-0000-4c2b-9f1d-6a7e5a3b0008");
static const BLEUUID OTAD_UUID   ("47415445-0000-4c2b-9f1d-6a7e5a3b0009");

static BLEServer bleServer;
static BLECharacteristic chStatus, chCmd, chResp, chSet, chInfo, chLog, chOtaC, chOtaD;
static volatile uint16_t bleConns = 0;
static volatile uint32_t logSent = 0;
static volatile bool logResync = false;
static uint32_t otaNextProgress = 0;
static uint16_t otaChunk = 20;
static SemaphoreHandle_t respMux = nullptr;
static bool bleBuilt = false;

bool bleConnected() { return bleConns > 0; }

// The library adds an open CCCD on its own. Adding it here with the
// authenticated permission means only paired phones can subscribe.
static void secureCccd(BLECharacteristic &c)
{
  BLEDescriptor d = c.createDescriptor(BLEUUID((uint16_t)0x2902), BLEPermission::ReadWriteAuthenticated, 2);
  uint8_t off[2] = {0, 0};
  if (d) d.setValue(off, 2);
}

static void notifyText(BLECharacteristic &c, const String &s)
{
  if (!bleOn || !bleConns || !c) return;
  c.setValue(s);
  c.notify();
}

void bleRespond(const String &cmd, bool ok, const String &msg)
{
  if (!bleOn) return;
  String j = "{\"cmd\":\"" + jsonEscape(cmd.c_str()) + "\",\"ok\":" + (ok ? "true" : "false") +
             ",\"msg\":\"" + jsonEscape(msg.c_str()) + "\"}";
  if (j.length() > 500) j = j.substring(0, 497) + "\"}";
  if (respMux) xSemaphoreTake(respMux, portMAX_DELAY);
  notifyText(chResp, j);
  if (respMux) xSemaphoreGive(respMux);
}

static void otaNotify(const String &j) { notifyText(chOtaC, j); }

void bleForgetAll()
{
  if (!bleOn) return;
  BLE.getSecurity().deleteAllBonds();
  logBle("all bonds deleted");
}

static bool doBleStart()
{
  BTStatus st = BLE.begin(bleName());
  if (!st) { logErr(String("BLE start failed: ") + st.toString()); return false; }
  BLE.setMTU(517);

  BLESecurity sec = BLE.getSecurity();
  sec.setStaticPassKey(cfg.blePin);
  sec.setIOCapability(BLEIOCapability::DisplayOnly);
  sec.setAuthenticationMode(true, true, true);     // bonding, MITM, secure connections
  sec.onAuthenticationComplete([](const BLEConnInfo &conn, bool ok) {
    logBle(String("pairing ") + (ok ? "ok" : "FAILED") + " with " + conn.getAddress().toString());
  });

  if (!bleBuilt) {
    bleServer = BLE.createServer();
    bleServer.onConnect([](BLEServer &, const BLEConnInfo &conn) {
      bleConns = bleConns + 1;
      logBle("connected " + conn.getAddress().toString());
    });
    bleServer.onDisconnect([](BLEServer &, const BLEConnInfo &, uint8_t reason) {
      if (bleConns) bleConns = bleConns - 1;
      if (otaActive()) otaAbort();
      logBle("disconnected, reason 0x" + String(reason, HEX));
    });
    bleServer.advertiseOnDisconnect(true);

    BLEService svc = bleServer.createService(SVC_UUID);
    const BLEPermission R = BLEPermission::ReadAuthenticated;
    const BLEPermission W = BLEPermission::WriteAuthenticated;
    const BLEPermission RW = BLEPermission::ReadWriteAuthenticated;

    // Every characteristic with a read permission must also carry the Read
    // property, the library silently drops it otherwise.
    chStatus = svc.createCharacteristic(STATUS_UUID, BLEProperty::Read | BLEProperty::Notify, R);
    secureCccd(chStatus);
    chStatus.onRead([](BLECharacteristic &c, const BLEConnInfo &) { c.setValue(statusJson()); });

    chCmd = svc.createCharacteristic(CMD_UUID, BLEProperty::Write, W);
    chCmd.onWrite([](BLECharacteristic &c, const BLEConnInfo &) { commandSubmit(c.getStringValue(), SRC_BLE); });

    chResp = svc.createCharacteristic(RESP_UUID, BLEProperty::Read | BLEProperty::Notify, R);
    chResp.setValue(String("{}"));
    secureCccd(chResp);

    chSet = svc.createCharacteristic(SET_UUID, BLEProperty::Read | BLEProperty::Write, RW);
    chSet.onRead([](BLECharacteristic &c, const BLEConnInfo &) { c.setValue(settingsJson()); });
    chSet.onWrite([](BLECharacteristic &c, const BLEConnInfo &) {
      KVList kv;
      if (!jsonFlatParse(c.getStringValue(), kv)) { bleRespond("SETTINGS", false, "invalid JSON"); return; }
      settingsSubmit(kv, SRC_BLE);
    });

    chInfo = svc.createCharacteristic(INFO_UUID, BLEProperty::Read, R);
    chInfo.onRead([](BLECharacteristic &c, const BLEConnInfo &) { c.setValue(infoJson()); });

    chLog = svc.createCharacteristic(LOG_UUID, BLEProperty::Read | BLEProperty::Notify, R);
    chLog.setValue(String(""));
    secureCccd(chLog);
    chLog.onSubscribe([](BLECharacteristic &, const BLEConnInfo &, uint16_t v) { if (v) logResync = true; });

    chOtaC = svc.createCharacteristic(OTAC_UUID, BLEProperty::Read | BLEProperty::Write | BLEProperty::Notify, RW);
    chOtaC.setValue(String("{}"));
    secureCccd(chOtaC);
    chOtaC.onWrite([](BLECharacteristic &c, const BLEConnInfo &conn) {
      String t = c.getStringValue(); t.trim();
      String err;
      if (t.startsWith("BEGIN")) {
        size_t size = t.substring(5).toInt();
        if (!size) { otaNotify("{\"ota\":\"error\",\"msg\":\"size missing\"}"); return; }
        if (otaActive()) otaAbort();
        if (!otaBegin(size, "BLE", err)) { otaNotify("{\"ota\":\"error\",\"msg\":\"" + jsonEscape(err.c_str()) + "\"}"); return; }
        uint16_t mtu = conn.getMTU();
        otaChunk = mtu > 23 ? mtu - 3 : 20;
        otaNextProgress = 65536;
        otaNotify("{\"ota\":\"ready\",\"chunk\":" + String(otaChunk) + "}");
      } else if (t == "END") {
        if (otaEnd(err)) { otaNotify("{\"ota\":\"done\"}"); scheduleRestart(1000); }
        else otaNotify("{\"ota\":\"error\",\"msg\":\"" + jsonEscape(err.c_str()) + "\"}");
      } else if (t == "ABORT") {
        otaAbort();
        otaNotify("{\"ota\":\"error\",\"msg\":\"aborted\"}");
      }
    });

    chOtaD = svc.createCharacteristic(OTAD_UUID, BLEProperty::Write, W);
    chOtaD.onWrite([](BLECharacteristic &c, const BLEConnInfo &) {
      size_t len = 0;
      const uint8_t *d = c.getValue(&len);
      String err;
      if (!otaActive()) return;
      if (!otaWrite(d, len, err)) { otaNotify("{\"ota\":\"error\",\"msg\":\"" + jsonEscape(err.c_str()) + "\"}"); return; }
      if (otaWritten() >= otaNextProgress) {
        otaNextProgress += 65536;
        otaNotify("{\"ota\":\"progress\",\"bytes\":" + String(otaWritten()) + "}");
      }
    });

    struct { BLECharacteristic *c; const char *n; } all[] = {
      {&chStatus, "STATUS"}, {&chCmd, "COMMAND"}, {&chResp, "RESPONSE"}, {&chSet, "SETTINGS"},
      {&chInfo, "INFO"}, {&chLog, "LOG"}, {&chOtaC, "OTA_CONTROL"}, {&chOtaD, "OTA_DATA"}};
    for (auto &a : all) if (!*a.c) logErr(String("BLE characteristic missing: ") + a.n);

    BTStatus st2 = bleServer.start();
    if (!st2) logErr(String("BLE server start failed: ") + st2.toString());
    bleBuilt = true;
  }

  BLEAdvertising adv = BLE.getAdvertising();
  adv.addServiceUUID(SVC_UUID);
  adv.setScanResponse(true);
  adv.start();
  bleOn = true;
  logOk("BLE advertising as " + bleName());
  return true;
}

static void doBleStop()
{
  bleOn = false;
  if (otaActive()) otaAbort();
  BLE.end(false);
  bleConns = 0;
  logInfo("BLE off");
}

// ============================================================
//  background task, core 0
// ============================================================
static void forwardLog()
{
  if (!chLog || !chLog.getSubscribedCount()) { logSent = logHead(); return; }
  uint32_t head = logHead();
  if (logResync) { logResync = false; logSent = head > 30 ? head - 30 : 0; }
  char buf[LOG_WIDTH];
  uint8_t n = 0;
  while (logSent < head && n < 8) {             // a few per round, keeps the link free
    if (logGet(logSent, buf, sizeof(buf))) { chLog.setValue((const uint8_t *)buf, strlen(buf)); chLog.notify(); n++; }
    logSent = logSent + 1;
  }
}

static void backgroundTask(void *)
{
  uint32_t lastSensor = 0, lastStatus = 0;
  for (;;) {
    if (wifiWanted && !wifiOn) doWifiStart();
    if (!wifiWanted && wifiOn) doWifiStop();
    if (bleWanted && !bleOn) { if (!doBleStart()) bleWanted = false; }
    if (!bleWanted && bleOn) doBleStop();

    if (wifiOn) {
      server.handleClient();
      if (WiFi.softAPgetStationNum() > 0) touch();
      else if (millis() - wifiLastSeen > RADIO_IDLE_OFF_MS && !otaActive()) {
        logInfo("no Wi-Fi client for 10 min");
        wifiWanted = false;
      }
    }

    if (millis() - lastSensor > 2000) { lastSensor = millis(); sensorsSample(); }

    if (bleOn && bleConns && !otaActive()) {
      if (millis() - lastStatus > 1000 && chStatus.getSubscribedCount()) {
        lastStatus = millis();
        chStatus.setValue(statusJson());
        chStatus.notify();
      }
      forwardLog();
    }

    if (restartPending && (int32_t)(millis() - restartAt) >= 0) {
      logWarn("restarting");
      delay(100);
      ESP.restart();
    }
    vTaskDelay(pdMS_TO_TICKS(10));
  }
}

void radioInit()
{
  if (bgTask) return;
  respMux = xSemaphoreCreateMutex();
  // GATE only uses BLE, the memory of classic Bluetooth goes back to the heap
  esp_bt_controller_mem_release(ESP_BT_MODE_CLASSIC_BT);
  xTaskCreatePinnedToCore(backgroundTask, "radio", 8192, nullptr, 1, &bgTask, 0);
}

void radioStopAll()
{
  wifiWanted = false;
  bleWanted = false;
  uint32_t t0 = millis();
  while ((wifiOn || bleOn) && millis() - t0 < 3000) delay(20);
}

bool radioHasClients()
{
  return (wifiOn && WiFi.softAPgetStationNum() > 0) || bleConns > 0 || otaActive();
}
