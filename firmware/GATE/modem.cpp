// modem.cpp
#include "modem.h"
#include "config.h"
#include "settings.h"
#include "log.h"
#include "io.h"

void handleSmsCommand(const String &from, const String &body);   // commands.cpp

// ---- outbox in RTC memory, survives deep sleep ----
RTC_DATA_ATTR static char    outbox[OUTBOX_SLOTS][161];
RTC_DATA_ATTR static uint8_t outboxN = 0;

static int  pending[8];
static int  pendingN = 0;

// Called from the long blocking waits. The door remote has its own task,
// only the buzzer timer needs attention here.
static void serviceFast() { buzzerTick(); vTaskDelay(1); }

// ============================================================
//  helpers
// ============================================================
static String digitsOnly(const String &s)
{
  String o;
  for (unsigned i = 0; i < s.length(); i++) if (isDigit(s[i])) o += s[i];
  return o;
}

// Compares the last nine digits so +49, 0049 and 0 all match.
bool sameNumber(const String &a, const String &b)
{
  String da = digitsOnly(a), db = digitsOnly(b);
  if (da.length() < 6 || db.length() < 6) return false;
  unsigned n = min((unsigned)9, min(da.length(), db.length()));
  return da.substring(da.length() - n) == db.substring(db.length() - n);
}

static String field(const String &s, int idx)
{
  int st = 0;
  for (int c = 0; c < idx; c++) { st = s.indexOf(',', st); if (st < 0) return ""; st++; }
  int e = s.indexOf(',', st); if (e < 0) e = s.length();
  return s.substring(st, e);
}

static String quoted(const String &s, int idx)
{
  int p = 0;
  for (int c = 0; c <= idx; c++) {
    int a = s.indexOf('"', p); if (a < 0) return "";
    int b = s.indexOf('"', a + 1); if (b < 0) return "";
    if (c == idx) return s.substring(a + 1, b);
    p = b + 1;
  }
  return "";
}

static void queueSms(int idx)
{
  for (int i = 0; i < pendingN; i++) if (pending[i] == idx) return;
  if (pendingN < 8) pending[pendingN++] = idx;
}

int pendingSmsCount() { return pendingN; }

static void scanUrcLine(const String &l)
{
  if (l.startsWith("+CMTI:")) {
    int c = l.indexOf(',');
    if (c > 0) { int i = l.substring(c + 1).toInt(); if (i > 0) queueSms(i); }
  }
}

static void scanUrcBlock(const String &b)
{
  int st = 0;
  while (st < (int)b.length()) {
    int nl = b.indexOf('\n', st); if (nl < 0) nl = b.length();
    String l = b.substring(st, nl); l.trim();
    if (l.length()) scanUrcLine(l);
    st = nl + 1;
  }
}

// ============================================================
//  AT layer, core 1 only
// ============================================================
void pumpModem()
{
  if (!modemUp) return;
  static String line;
  while (SerialAT.available()) {
    char c = SerialAT.read();
    if (c == '\n') { line.trim(); if (line.length()) scanUrcLine(line); line = ""; }
    else if (c != '\r') { line += c; if (line.length() > 220) line = ""; }
  }
}

String atSend(const String &cmd, uint32_t timeout)
{
  if (!modemUp) return "";
  pumpModem();
  SerialAT.print(cmd); SerialAT.print("\r\n");
  String r; r.reserve(256);
  uint32_t t0 = millis();
  while (millis() - t0 < timeout) {
    while (SerialAT.available()) r += (char)SerialAT.read();
    if (r.endsWith("OK\r\n") || r.endsWith("ERROR\r\n") ||
        r.indexOf("+CME ERROR") >= 0 || r.indexOf("+CMS ERROR") >= 0) break;
    delay(5);
  }
  scanUrcBlock(r);
  return r;
}

bool atOk(const String &c, uint32_t t) { return atSend(c, t).indexOf("OK") >= 0; }

String atValue(const String &cmd, const char *tag, uint32_t t)
{
  String r = atSend(cmd, t);
  int p = r.indexOf(tag); if (p < 0) return "";
  p += strlen(tag);
  int e = r.indexOf('\r', p); if (e < 0) e = r.length();
  String v = r.substring(p, e); v.trim();
  return v;
}

// ============================================================
//  power and registration
// ============================================================
static void modemPowerOn()
{
  pinMode(MODEM_RESET_PIN, OUTPUT); digitalWrite(MODEM_RESET_PIN, HIGH);
  pinMode(MODEM_PWRKEY_PIN, OUTPUT);
  digitalWrite(MODEM_PWRKEY_PIN, LOW);  delay(100);
  digitalWrite(MODEM_PWRKEY_PIN, HIGH); delay(100);   // A7670 wants a 100 ms pulse
  digitalWrite(MODEM_PWRKEY_PIN, LOW);
}

static bool waitForModem(uint32_t timeout = 25000)
{
  uint32_t t0 = millis();
  while (millis() - t0 < timeout) {
    if (atSend("AT", 1000).indexOf("OK") >= 0) return true;
    serviceFast(); delay(400);
  }
  return false;
}

static void fullFunction()
{
  for (int i = 0; i < 3; i++) {
    String f = atValue("AT+CFUN?", "+CFUN:", 5000);
    if (f.length() && f.toInt() == 1) return;
    logWarn("modem in flight mode, switching the radio on");
    atOk("AT+CFUN=1", 15000); delay(4000);
  }
}

// Exactly one PIN attempt, so the card never runs into the PUK.
static bool waitSimReady(uint32_t timeout = 40000)
{
  bool pinTried = false;
  uint32_t t0 = millis();
  fullFunction();
  while (millis() - t0 < timeout) {
    String r = atSend("AT+CPIN?", 5000);
    if (r.indexOf("+CPIN: READY") >= 0) { fullFunction(); return true; }
    if (r.indexOf("SIM PUK") >= 0) { logErr("SIM locked with PUK"); return false; }
    if (r.indexOf("SIM PIN") >= 0) {
      if (!cfg.simPin.length()) { logErr("SIM wants a PIN, set it in the settings"); return false; }
      if (pinTried) { logErr("PIN not accepted, no second try"); return false; }
      pinTried = true;
      if (atSend("AT+CPIN=\"" + cfg.simPin + "\"", 12000).indexOf("ERROR") >= 0) { logErr("PIN rejected"); return false; }
      delay(4000); continue;
    }
    serviceFast(); delay(1500);
  }
  logErr("SIM never became ready");
  return false;
}

static int regState(const char *cmd, const char *tag)
{
  String v = atValue(cmd, tag, 3000);
  int c = v.indexOf(','); if (c < 0) return -1;
  return v.substring(c + 1).toInt();
}

// The A7670E is LTE only, CEREG is what counts.
bool networkRegistered()
{
  int e = regState("AT+CEREG?", "+CEREG:"); if (e == 1 || e == 5) return true;
  int g = regState("AT+CGREG?", "+CGREG:"); if (g == 1 || g == 5) return true;
  int c = regState("AT+CREG?", "+CREG:");   return c == 1 || c == 5;
}

void modemRefreshSignal()
{
  if (!modemUp) return;
  String csq = atValue("AT+CSQ", "+CSQ:", 2000);
  if (csq.length()) netRssi = csq.toInt();
  netRegistered = networkRegistered();
  digitalWrite(BOARD_LED_PIN, netRegistered ? HIGH : LOW);
}

static void noteNoNet()
{
  rtcNoNetCount++;
  rtcNoNetTotal++;
  if (!rtcCovBad && rtcNoNetCount >= COV_FAILS_BAD) {
    rtcCovBad = true;
    rtcCovBadSinceMin = totalMin();
    logWarn("no coverage here, no more tries until the bike moves");
  }
}

bool modemBegin()
{
  if (modemUp && netRegistered) return true;

  logInfo("powering up the modem");
  pinMode(MODEM_DTR_PIN, OUTPUT); digitalWrite(MODEM_DTR_PIN, LOW);
  pinMode(MODEM_RING_PIN, INPUT);
  if (!modemUp) {
    SerialAT.setRxBufferSize(2048);
    SerialAT.begin(MODEM_BAUDRATE, SERIAL_8N1, MODEM_RX_PIN, MODEM_TX_PIN);
    modemUp = true;
    modemPowerOn();
    if (!waitForModem()) { logErr("modem does not answer"); modemEnd(); return false; }
    atOk("ATE0");
    atOk("AT+CMEE=2");
  }

  if (!simReady) simReady = waitSimReady();
  if (!simReady) return false;

  logInfo("waiting for the network, up to " + String(NET_TIMEOUT_MS / 1000) + " s");
  bool interrupted = false;
  uint32_t t0 = millis();
  while (millis() - t0 < NET_TIMEOUT_MS) {
    if (networkRegistered()) { netRegistered = true; break; }
    if (ignitionInterrupt()) { interrupted = true; break; }
    serviceFast(); delay(1500);
  }

  if (!netRegistered) {
    if (!interrupted) noteNoNet();
    logWarn("no network");
    return false;
  }

  rtcNoNetCount = 0;
  rtcLastNetMin = totalMin();
  modemRefreshSignal();
  netOperator = quoted(atValue("AT+COPS?", "+COPS:", 5000), 0);
  logOk("registered, " + String(-113 + 2 * netRssi) + " dBm " + netOperator);
  if (rtcCovBad) { rtcCovBad = false; logOk("coverage is back"); }

  atOk("AT+CMGF=1");
  atOk("AT+CSCS=\"GSM\"");
  if (!atOk("AT+CPMS=\"ME\",\"ME\",\"ME\"")) atOk("AT+CPMS=\"SM\",\"SM\",\"SM\"");
  atOk("AT+CNMI=2,1,0,0,0");

  outboxFlush();
  return true;
}

void modemEnd()
{
  if (!modemUp) return;
  if (gnssActive) gnssPower(false);
  logInfo("modem off");
  atOk("AT+CPOF", 8000);
  delay(2500);
  SerialAT.end();
  pinMode(MODEM_TX_PIN, INPUT);              // do not feed a powered-down modem
  pinMode(MODEM_RX_PIN, INPUT);
  pinMode(MODEM_DTR_PIN, INPUT);
  digitalWrite(MODEM_PWRKEY_PIN, LOW);
  digitalWrite(BOARD_LED_PIN, LOW);
  modemUp = false; netRegistered = false; simReady = false;
}

// ============================================================
//  coverage and outbox
// ============================================================
// While the bike is being ridden the modem is on, so the moment the key
// goes off tells us what the parking spot looks like. An underground
// garage shows up as no registration or a very weak signal.
void coverageAtParking()
{
  if (!modemUp || !simReady) return;          // no SIM (PIN missing): nothing known about coverage
  modemRefreshSignal();
  bool weak = !netRegistered || netRssi == 99 || netRssi <= COV_MIN_CSQ;
  if (weak && !rtcCovBad) {
    rtcCovBad = true;
    rtcCovBadSinceMin = totalMin();
    logWarn("parked with poor coverage (CSQ " + String(netRssi) + "), modem stays off while parked");
  } else if (!weak && rtcCovBad) {
    rtcCovBad = false;
  }
  rtcNoNetCount = weak ? COV_FAILS_BAD : 0;
}

String coverageText()
{
  if (!rtcCovBad) return "ok";
  return "bad since " + String(totalMin() - rtcCovBadSinceMin) + " min";
}

uint8_t outboxCount() { return outboxN; }

static void outboxAdd(const String &text)
{
  String t = text.substring(0, 160);
  // the same kind of message only once, the newest wins
  String kind = t.substring(0, t.indexOf('\n') > 0 ? t.indexOf('\n') : min((int)t.length(), 20));
  for (uint8_t i = 0; i < outboxN; i++) {
    if (String(outbox[i]).startsWith(kind)) { strlcpy(outbox[i], t.c_str(), sizeof(outbox[i])); return; }
  }
  if (outboxN >= OUTBOX_SLOTS) {               // drop the oldest
    for (uint8_t i = 1; i < OUTBOX_SLOTS; i++) memcpy(outbox[i - 1], outbox[i], sizeof(outbox[i]));
    outboxN--;
  }
  strlcpy(outbox[outboxN++], t.c_str(), sizeof(outbox[0]));
  logSms("kept for later, " + String(outboxN) + " in the outbox");
}

static bool sendSmsPart(const String &number, const String &text);

void outboxFlush()
{
  if (!outboxN || !modemUp || !netRegistered) return;
  logSms("sending " + String(outboxN) + " kept message(s)");
  while (outboxN) {
    String t = String("(delayed) ") + outbox[0];
    if (!sendSmsPart(cfg.admin, t.substring(0, 160))) break;
    for (uint8_t i = 1; i < outboxN; i++) memcpy(outbox[i - 1], outbox[i], sizeof(outbox[i]));
    outboxN--;
  }
}

// ============================================================
//  SMS
// ============================================================
static bool sendSmsPart(const String &number, const String &text)
{
  if (!number.length() || !modemUp || !netRegistered) return false;
  logSms("sending to admin (" + String(text.length()) + " chars)");
  atOk("AT+CMGF=1");
  SerialAT.print("AT+CMGS=\""); SerialAT.print(number); SerialAT.print("\"\r\n");

  bool prompt = false; String pre; uint32_t t0 = millis();
  while (millis() - t0 < 8000 && !prompt) {
    while (SerialAT.available()) { char c = SerialAT.read(); pre += c; if (c == '>') { prompt = true; break; } }
    delay(5);
  }
  if (!prompt) { logErr("no send prompt: " + oneLine(pre)); SerialAT.write(0x1B); return false; }

  SerialAT.print(text); SerialAT.write(0x1A);
  String r; t0 = millis();
  while (millis() - t0 < 60000) {
    while (SerialAT.available()) r += (char)SerialAT.read();
    if (r.indexOf("+CMGS:") >= 0 || r.indexOf("ERROR") >= 0) break;
    serviceFast(); delay(10);
  }
  scanUrcBlock(r);
  bool ok = r.indexOf("+CMGS:") >= 0;
  if (ok) { rtcSmsSentTotal++; logOk("SMS sent"); }
  else logErr("send failed: " + oneLine(r));
  return ok;
}

bool sendSms(const String &number, const String &text)
{
  if (text.length() <= SMS_PART_LEN + 10) return sendSmsPart(number, text);

  String parts[SMS_MAX_PARTS];
  uint8_t n = 0;
  String cur;
  int pos = 0;
  while (pos < (int)text.length() && n < SMS_MAX_PARTS) {
    int nl = text.indexOf('\n', pos); if (nl < 0) nl = text.length();
    String line = text.substring(pos, nl);
    pos = nl + 1;
    while (line.length() > SMS_PART_LEN && n < SMS_MAX_PARTS) {
      if (cur.length()) { parts[n++] = cur; cur = ""; if (n >= SMS_MAX_PARTS) break; }
      parts[n++] = line.substring(0, SMS_PART_LEN);
      line = line.substring(SMS_PART_LEN);
    }
    if (n >= SMS_MAX_PARTS) break;
    if (cur.length() + line.length() + 1 > SMS_PART_LEN) { parts[n++] = cur; cur = ""; }
    if (cur.length()) cur += "\n";
    cur += line;
  }
  if (cur.length() && n < SMS_MAX_PARTS) parts[n++] = cur;
  bool all = true;
  for (uint8_t i = 0; i < n; i++) {
    String body = (n > 1) ? String(i + 1) + "/" + String(n) + " " + parts[i] : parts[i];
    if (!sendSmsPart(number, body)) all = false;
    if (i + 1 < n) delay(1500);
  }
  return all;
}

// Sends to the admin number when possible, otherwise keeps it in the
// outbox. With known bad coverage the modem is not even powered up.
bool sendOrQueue(const String &text)
{
  if (modemUp && netRegistered) {
    if (sendSms(cfg.admin, text)) return true;
    outboxAdd(text);
    return false;
  }
  if (rtcCovBad || !modemBegin()) { outboxAdd(text); return false; }
  if (sendSms(cfg.admin, text)) return true;
  outboxAdd(text);
  return false;
}

static void readAndHandle(int index)
{
  String r = atSend("AT+CMGR=" + String(index), 6000);
  int h = r.indexOf("+CMGR:");
  if (h < 0) { atOk("AT+CMGD=" + String(index)); return; }
  int le = r.indexOf('\n', h); if (le < 0) return;
  String sender = quoted(r.substring(h, le), 1);
  int be = r.lastIndexOf("\r\nOK"); if (be < le) be = r.length();
  String body = r.substring(le + 1, be); body.trim();
  atOk("AT+CMGD=" + String(index));
  rtcSmsHandled++;
  rtcLastSmsMin = totalMin();
  if (sender.length() && body.length()) handleSmsCommand(sender, body);
}

int pollUnread(bool all)
{
  if (!modemUp || !netRegistered) return 0;
  String r = atSend(all ? "AT+CMGL=\"ALL\"" : "AT+CMGL=\"REC UNREAD\"", 12000);
  if (!r.length() || r.indexOf("ERROR") >= 0) return 0;
  int p = 0, n = 0;
  while ((p = r.indexOf("+CMGL:", p)) >= 0) {
    int i = r.substring(p + 6).toInt();
    if (i > 0) { queueSms(i); n++; }
    p += 6;
  }
  return n;
}

void processPendingSms(uint32_t maxMs)
{
  uint32_t t0 = millis();
  while (pendingN > 0 && millis() - t0 < maxMs) {
    int idx = pending[0];
    for (int i = 1; i < pendingN; i++) pending[i - 1] = pending[i];
    pendingN--;
    readAndHandle(idx);
  }
}

// Stays awake long enough for the network to deliver messages that were
// stored while the modem was off (10 to 30 s after attach).
void collectSms(uint32_t maxMs)
{
  if (!modemUp || !netRegistered) return;
  uint32_t t0 = millis(), lastFind = millis(), lastPoll = 0;
  if (pollUnread(true)) lastFind = millis();
  while (millis() - t0 < maxMs) {
    pumpModem();
    if (pendingN > 0) { processPendingSms(60000); lastFind = millis(); }
    if (millis() - lastPoll > 5000) { lastPoll = millis(); if (pollUnread(false)) lastFind = millis(); }
    if (millis() - t0 > SMS_MIN_LISTEN && millis() - lastFind > SMS_QUIET_MS) break;
    if (ignitionInterrupt()) break;
    serviceFast(); delay(50);
  }
}

// ============================================================
//  prepaid balance over USSD
// ============================================================
static int32_t parseBalanceCent(const String &txt)
{
  int32_t best = -1, first = -1;
  for (unsigned i = 0; i < txt.length(); i++) {
    if (!isDigit(txt[i])) continue;
    if (i > 0 && (isDigit(txt[i - 1]) || txt[i - 1] == ',' || txt[i - 1] == '.')) continue;
    unsigned j = i;
    while (j < txt.length() && isDigit(txt[j])) j++;
    if (j >= txt.length() || (txt[j] != ',' && txt[j] != '.')) continue;
    unsigned k = j + 1, digits = 0;
    while (k < txt.length() && isDigit(txt[k]) && digits < 2) { k++; digits++; }
    if (!digits) continue;
    int32_t cent = txt.substring(j + 1, k).toInt();
    if (digits == 1) cent *= 10;
    int32_t total = txt.substring(i, j).toInt() * 100 + cent;
    if (first < 0) first = total;
    String tail = txt.substring(k, min((unsigned)(k + 8), (unsigned)txt.length()));
    tail.toUpperCase();
    if (tail.indexOf("EUR") >= 0) { best = total; break; }
  }
  return best >= 0 ? best : first;
}

String balanceString()
{
  if (rtcBalanceCent < 0) return "unknown";
  char b[16];
  snprintf(b, sizeof(b), "%ld.%02ld EUR", (long)(rtcBalanceCent / 100), (long)(rtcBalanceCent % 100));
  return String(b);
}

String queryBalance(uint32_t timeout)
{
  if (!BAL_ENABLED || !modemUp || !netRegistered) return "";
  atOk("AT+CSCS=\"GSM\"");
  atOk("AT+CUSD=1", 3000);
  String buf = atSend(String("AT+CUSD=1,\"") + BAL_USSD + "\",15", 8000);
  uint32_t t0 = millis();
  while (millis() - t0 < timeout && buf.indexOf("+CUSD:") < 0) {
    while (SerialAT.available()) buf += (char)SerialAT.read();
    serviceFast(); delay(50);
  }
  int p = buf.indexOf("+CUSD:");
  if (p < 0) { logWarn("no USSD reply"); return ""; }
  String resp = quoted(buf.substring(p), 0);
  atOk("AT+CUSD=2", 3000);
  if (!resp.length()) return "";
  int32_t cent = parseBalanceCent(resp);
  if (cent >= 0) { rtcBalanceCent = cent; rtcBalCheckMin = totalMin(); logOk("credit " + balanceString()); }
  return resp;
}

void checkBalance(bool force)
{
  if (!BAL_ENABLED || !modemUp || !netRegistered) return;
  uint32_t now = totalMin();
  if (!force && rtcBalCheckMin && now - rtcBalCheckMin < BAL_CHECK_HOURS * 60) return;
  if (!queryBalance().length() || rtcBalanceCent < 0) return;
  if (rtcBalanceCent < (int32_t)(BAL_MIN_EUR * 100)) {
    if (rtcBalWarnMin && now - rtcBalWarnMin < BAL_WARN_HOURS * 60) return;
    if (sendSms(cfg.admin, "GATE: low prepaid credit\n" + balanceString() + " left on the SIM. Please top up."))
      rtcBalWarnMin = now;
  }
}

// ============================================================
//  GNSS
// ============================================================
static double nmeaToDeg(double ddmm)
{
  double d = floor(fabs(ddmm) / 100.0);
  double v = d + (fabs(ddmm) - d * 100.0) / 60.0;
  return ddmm < 0 ? -v : v;
}

bool gnssPower(bool on)
{
  if (!modemUp) return false;
  if (!on) { gnssActive = false; atOk("AT+CGNSSPWR=0", 5000); logGps("GNSS off"); return true; }
  String r = atSend("AT+CGNSSPWR=1", 5000);
  if (r.indexOf("OK") < 0 && r.indexOf("READY") < 0) { logErr("GNSS start rejected"); return false; }
  uint32_t t0 = millis(); String buf;
  while (millis() - t0 < 15000) {
    while (SerialAT.available()) buf += (char)SerialAT.read();
    if (buf.indexOf("READY") >= 0) break;
    serviceFast(); delay(20);
  }
  scanUrcBlock(buf);
  gnssActive = true;
  atOk("AT+CGNSSMODE=3", 3000);                // GPS + GLONASS + BeiDou
  logGps("GNSS on");
  return true;
}

bool queryGnss(GpsFix &f)
{
  String r = atSend("AT+CGNSSINFO", 3000);
  int p = r.indexOf("+CGNSSINFO:"); if (p < 0) return false;
  int e = r.indexOf('\r', p); if (e < 0) e = r.length();
  String d = r.substring(p + 11, e); d.trim();
  if (!field(d, 0).length()) return false;
  double rl = field(d, 5).toDouble(), ro = field(d, 7).toDouble();
  if (rl == 0 && ro == 0) return false;
  // some firmware builds report ddmm.mmmm, others decimal degrees
  f.lat = fabs(rl) > 90.0 ? nmeaToDeg(rl) : rl;
  f.lon = fabs(ro) > 180.0 ? nmeaToDeg(ro) : ro;
  if (field(d, 6) == "S") f.lat = -fabs(f.lat);
  if (field(d, 8) == "W") f.lon = -fabs(f.lon);
  f.sats = field(d, 1).toInt() + field(d, 2).toInt() + field(d, 3).toInt() + field(d, 4).toInt();
  f.alt = field(d, 11).toFloat();
  f.speedKmh = field(d, 12).toFloat() * 1.852f;
  f.hdop = field(d, 15).toFloat();
  String dt = field(d, 9), tm = field(d, 10);
  f.utc = (dt.length() >= 6 && tm.length() >= 6)
        ? dt.substring(0, 2) + "." + dt.substring(2, 4) + ".20" + dt.substring(4, 6) + " " +
          tm.substring(0, 2) + ":" + tm.substring(2, 4) + ":" + tm.substring(4, 6)
        : String();
  f.valid = true; f.fromRtc = false; f.stamp = millis();
  return true;
}

void storeFix(const GpsFix &f) { rtcFixValid = true; rtcLat = f.lat; rtcLon = f.lon; rtcSats = f.sats; }

bool waitForFix(uint32_t timeoutMs)
{
  if (!gnssActive && !gnssPower(true)) return false;
  logGps("waiting for a fix, up to " + String(timeoutMs / 1000) + " s");
  uint32_t t0 = millis();
  GpsFix f;
  while (millis() - t0 < timeoutMs) {
    if (queryGnss(f)) {
      lastFix = f; storeFix(f);
      logOk("fix after " + String((millis() - t0) / 1000) + " s, " + String(f.sats) + " satellites");
      return true;
    }
    pumpModem();
    for (int i = 0; i < 20; i++) {
      if (ignitionInterrupt()) return false;
      serviceFast(); delay(100);
    }
  }
  logWarn("no fix within the time window");
  return false;
}

String mapsLink(const GpsFix &f)
{
  return "https://maps.google.com/?q=" + String(f.lat, 6) + "," + String(f.lon, 6);
}
