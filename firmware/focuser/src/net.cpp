#include "net.h"
#include <WebServer.h>
#include <WiFi.h>
#include <WiFiUdp.h>
#include "config.h"
#include "hal_board.h"

namespace net {

static WebServer http(cfg::ALPACA_PORT);
static WiFiUDP udp;
static WiFiServer padSrv(cfg::PAD_PORT);
static WiFiClient pad;
static std::string padBuf;
static uint32_t padGen = 0, padLastRx = 0, padLastKa = 0;
static bool padEnabled = false;  // Settings::pad_link (App sets it at boot and from Setup)
static bool padHostKa = false;  // host sends "ka" (newer CenterBox): silence detection armed
static AlpacaTarget *dev = nullptr;
static AlpacaServerInfo info;
static uint32_t server_tid = 0;
static bool sta_mode = false;
static char ipstr[16] = "";

static void handleAny() {
  const char *method = http.method() == HTTP_GET ? "GET" : http.method() == HTTP_PUT ? "PUT" : "OTHER";
  Params params;
  for (int i = 0; i < http.args(); ++i) {
    if (http.argName(i) == "plain") continue;  // raw body; form fields are parsed separately
    params.emplace_back(http.argName(i).c_str(), http.arg(i).c_str());
  }
  AlpacaResp r = alpaca_handle(method, http.uri().c_str(), params, *dev, info, server_tid);
  http.send(r.http, r.content_type, r.body.c_str());
}

void begin(const Settings &s, AlpacaTarget &d, const AlpacaServerInfo &i) {
  dev = &d;
  info = i;
  WiFi.persistent(false);
  if (s.sta_ssid[0]) {  // optional: join a named network first (bench / home)
    WiFi.mode(WIFI_STA);
    WiFi.begin(s.sta_ssid, s.sta_pass);
    uint32_t t0 = millis();
    while (WiFi.status() != WL_CONNECTED && millis() - t0 < 10000) delay(100);
    sta_mode = WiFi.status() == WL_CONNECTED;
  }
  if (!sta_mode) {
    WiFi.mode(WIFI_AP);
    WiFi.softAP(s.ap_ssid, s.ap_pass);
  }
  strlcpy(ipstr, (sta_mode ? WiFi.localIP() : WiFi.softAPIP()).toString().c_str(), sizeof ipstr);
  logf("[net] %s %s ip %s\n", sta_mode ? "joined" : "AP", sta_mode ? s.sta_ssid : s.ap_ssid, ipstr);
  http.onNotFound(handleAny);
  http.begin();
  udp.begin(cfg::ALPACA_DISCOVERY_PORT);
  padSrv.begin();
  padSrv.setNoDelay(true);
}

void poll() {
  http.handleClient();
  int n = udp.parsePacket();
  if (n > 0) {
    char buf[64];
    int len = udp.read(buf, sizeof buf);
    if (len > 0 && alpaca_is_discovery(buf, (size_t)len)) {
      std::string reply = alpaca_discovery_reply(cfg::ALPACA_PORT);
      udp.beginPacket(udp.remoteIP(), udp.remotePort());  // unicast back to the asker
      udp.write((const uint8_t *)reply.data(), reply.size());
      udp.endPacket();
    }
  }
  // Always take a new connection, replacing the old one: after a laptop Wi-Fi blip the old socket can look
  // connected for minutes while the host has already reconnected. (Two hosts at once would keep swapping;
  // the log shows it.)
  WiFiClient c = padSrv.accept();
  if (c && !padEnabled) {
    c.stop();
    logf("[pad] host refused: pad link off (Setup)\n");
  } else if (c) {
    bool replaced = pad && pad.connected();
    if (replaced) pad.stop();
    pad = c;
    padBuf.clear();
    padHostKa = false;
    padLastRx = millis();
    ++padGen;
    logf("[pad] host connected%s\n", replaced ? " (replaced the old connection)" : "");
  }
  if (padConnected()) {
    uint32_t now = millis();
    if (padHostKa && now - padLastRx > cfg::PAD_SILENCE_MS) {  // host gone without a FIN (sleep, out of range)
      logf("[pad] host silent %lu ms: dropping the link\n", (unsigned long)(now - padLastRx));
      pad.stop();
    } else if (now - padLastKa >= cfg::PAD_KA_MS) {
      padLastKa = now;
      padSend("ka");
    }
  }
}

int clients() { return sta_mode ? 0 : WiFi.softAPgetStationNum(); }
const char *ip() { return ipstr; }
bool padConnected() { return padEnabled && pad && pad.connected(); }
void setPadEnabled(bool on) {
  padEnabled = on;
  if (!on && pad && pad.connected()) {
    pad.stop();
    logf("[pad] link closed: pad link off\n");
  }
}
uint32_t padGeneration() { return padGen; }

void padSend(const std::string &line) {
  if (!padConnected() || line.empty()) return;
  pad.print(line.c_str());
  pad.print('\n');
}

bool padReadLine(std::string &line) {
  while (padConnected() && pad.available()) {
    char c = (char)pad.read();
    padLastRx = millis();
    if (c == '\r') continue;
    if (c == '\n') {
      if (padBuf == "ka") { padHostKa = true; padBuf.clear(); continue; }  // liveness only
      line.swap(padBuf);
      padBuf.clear();
      return true;
    }
    if (padBuf.size() < 200) padBuf += c;
  }
  return false;
}

}  // namespace net
