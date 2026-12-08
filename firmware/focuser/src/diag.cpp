#include "diag.h"
#include <Arduino.h>
#include <Preferences.h>
#include <WiFi.h>
#include <esp_attr.h>
#include <esp_sleep.h>
#include <esp_system.h>
#include <cstring>
#include "config.h"
#include "hal_board.h"

namespace diag {

constexpr uint32_t MAGIC = 0x5C0FD1A6;
constexpr int RING = 48;               // events kept in RTC memory
constexpr int HIST = 16;               // boots kept in NVS
constexpr int BATT_HIST = 30;          // 1 Hz battery samples kept in RTC memory (last 30 s)
constexpr uint32_t ALIVE_MS = 10000;   // NVS "alive" write period (~360 writes/hour; NVS wear-levels)
constexpr uint32_t HEAP_LOW = 40000;   // log once when internal free heap falls below this

struct EvRec { uint32_t t_ms; int32_t val; uint8_t code; };

// RTC slow memory, not cleared on reset: survives panic, watchdog, brown-out, software reset and deep sleep.
// Lost (garbage) on a real power loss, which the magic check catches.
struct Rtc {
  uint32_t magic;
  uint32_t boot_no;
  uint32_t up_ms;
  uint16_t batt_mv, batt_min_mv;       // last reading; minimum this session
  uint16_t batt_1hz[BATT_HIST];
  uint8_t batt_head;
  uint32_t heap, heap_min;
  int8_t temp_c;
  uint8_t moving, inh, sta;
  uint8_t ev_head, ev_n;
  EvRec ev[RING];
  uint32_t magic2;
};
RTC_NOINIT_ATTR static Rtc rtc;

struct Alive {                          // NVS, rewritten every ALIVE_MS
  uint32_t boot_no, up_s;
  uint16_t batt_mv, batt_min_mv;
  uint8_t moving, last_ev;
  int8_t temp_c;
  uint8_t pad;
};

struct BootRec {                        // NVS history, one per boot
  uint32_t boot_no;
  uint8_t reason, wake, src;            // src: 0 nothing known, 1 RTC snapshot, 2 NVS alive record
  uint8_t last_ev;
  uint32_t prev_up_s;
  uint16_t prev_batt_mv, prev_batt_min_mv;
  uint8_t prev_moving, prev_inh;
  int8_t prev_temp_c;
  uint8_t pad;
  uint32_t prev_heap_min;
};

static Preferences nv;
static Rtc prev;                        // copy of last session's RTC block (valid when prev_ok)
static bool prev_ok = false;
static BootRec cur{};
static char toast[96] = "";
static bool hb_on = true;
static uint32_t last_hb = 0, last_alive = 0, last_1hz = 0;
static bool heap_warned = false;
static uint8_t last_sta = 0;

static const char *evName(uint8_t c) {
  static const char *n[EV_COUNT] = {"-", "boot", "move start", "move end", "TMC fault", "VM lost", "VM back",
                                    "stall", "jam", "BATT CUT-OFF", "batt sense lost", "deep sleep", "pod found",
                                    "pod lost", "wifi stations", "pad link", "az start", "az end", "heap low"};
  return c < EV_COUNT ? n[c] : "?";
}

static const char *reasonName(uint8_t r) {
  switch ((esp_reset_reason_t)r) {
    case ESP_RST_POWERON: return "POWER-ON (power was lost or switched off)";
    case ESP_RST_EXT: return "external reset pin";
    case ESP_RST_SW: return "software restart";
    case ESP_RST_PANIC: return "PANIC (firmware crash)";
    case ESP_RST_INT_WDT: return "INTERRUPT WATCHDOG (firmware hang)";
    case ESP_RST_TASK_WDT: return "TASK WATCHDOG (firmware hang)";
    case ESP_RST_WDT: return "WATCHDOG (other)";
    case ESP_RST_DEEPSLEEP: return "woke from deep sleep (battery cut-off)";
    case ESP_RST_BROWNOUT: return "BROWN-OUT (3.3 V sagged: supply/wiring)";
    case ESP_RST_SDIO: return "SDIO";
    case ESP_RST_USB: return "USB reset (flash/monitor)";
    case ESP_RST_JTAG: return "JTAG";
    default: return "unknown";
  }
}

static const char *reasonShort(uint8_t r) {
  switch ((esp_reset_reason_t)r) {
    case ESP_RST_POWERON: return "power lost";
    case ESP_RST_PANIC: return "crash";
    case ESP_RST_INT_WDT: case ESP_RST_TASK_WDT: case ESP_RST_WDT: return "watchdog";
    case ESP_RST_DEEPSLEEP: return "battery cut-off";
    case ESP_RST_BROWNOUT: return "brown-out";
    default: return "reset";
  }
}

static void push(uint8_t code, int32_t val) {
  rtc.ev[rtc.ev_head] = {millis(), val, code};
  rtc.ev_head = (uint8_t)((rtc.ev_head + 1) % RING);
  if (rtc.ev_n < RING) ++rtc.ev_n;
}

static uint8_t lastEv(const Rtc &r) {
  if (!r.ev_n) return EV_NONE;
  return r.ev[(r.ev_head + RING - 1) % RING].code;
}

static void writeAlive() {
  Alive a{rtc.boot_no, rtc.up_ms / 1000, rtc.batt_mv, rtc.batt_min_mv, rtc.moving, lastEv(rtc), rtc.temp_c, 0};
  nv.putBytes("alive", &a, sizeof a);
}

void begin() {
  nv.begin("diag", false);
  uint8_t reason = (uint8_t)esp_reset_reason();
  uint8_t wake = (uint8_t)esp_sleep_get_wakeup_cause();
  uint32_t boot_no = nv.getUInt("boots", 0) + 1;
  nv.putUInt("boots", boot_no);

  prev_ok = rtc.magic == MAGIC && rtc.magic2 == ~MAGIC && rtc.ev_head < RING && rtc.ev_n <= RING &&
            rtc.batt_head < BATT_HIST;
  if (prev_ok) prev = rtc;

  cur = {};
  cur.boot_no = boot_no;
  cur.reason = reason;
  cur.wake = wake;
  Alive a{};
  bool alive_ok = nv.getBytes("alive", &a, sizeof a) == sizeof a && a.boot_no == boot_no - 1;
  if (prev_ok) {
    cur.src = 1;
    cur.prev_up_s = prev.up_ms / 1000;
    cur.prev_batt_mv = prev.batt_mv;
    cur.prev_batt_min_mv = prev.batt_min_mv;
    cur.prev_moving = prev.moving;
    cur.prev_inh = prev.inh;
    cur.prev_temp_c = prev.temp_c;
    cur.prev_heap_min = prev.heap_min;
    cur.last_ev = lastEv(prev);
  } else if (alive_ok) {
    cur.src = 2;  // power loss: the last NVS alive record (up to ALIVE_MS old)
    cur.prev_up_s = a.up_s;
    cur.prev_batt_mv = a.batt_mv;
    cur.prev_batt_min_mv = a.batt_min_mv;
    cur.prev_moving = a.moving;
    cur.prev_temp_c = a.temp_c;
    cur.last_ev = a.last_ev;
  }
  BootRec hist[HIST];
  size_t n = nv.getBytes("hist", hist, sizeof hist);
  int cnt = (int)(n / sizeof(BootRec));
  if (cnt == HIST) memmove(hist, hist + 1, sizeof(BootRec) * (HIST - 1)), cnt = HIST - 1;
  hist[cnt++] = cur;
  nv.putBytes("hist", hist, sizeof(BootRec) * cnt);

  // Fresh RTC block for this session.
  memset(&rtc, 0, sizeof rtc);
  rtc.magic = MAGIC;
  rtc.magic2 = ~MAGIC;
  rtc.boot_no = boot_no;
  rtc.batt_min_mv = 0xFFFF;
  rtc.heap_min = 0xFFFFFFFF;
  push(EV_BOOT, reason);

  logf("[diag] boot #%lu: %s (wake cause %u)\n", (unsigned long)boot_no, reasonName(reason), wake);
  if (cur.src) {
    logf("[diag] last session: up %lu s, batt %.2f V (min %.2f V), %s, last event '%s'%s\n",
         (unsigned long)cur.prev_up_s, cur.prev_batt_mv / 1000.0, cur.prev_batt_min_mv / 1000.0,
         cur.prev_moving ? "MOTOR MOVING" : "idle", evName(cur.last_ev),
         cur.src == 2 ? " (from the 10 s alive record: power was lost)" : "");
  } else {
    logf("[diag] last session: nothing recorded\n");
  }
  if (prev_ok) {
    logf("[diag] last session's final events (time s, event, value):\n");
    for (int i = 0; i < prev.ev_n; ++i) {
      const EvRec &e = prev.ev[(prev.ev_head + RING - prev.ev_n + i) % RING];
      logf("[diag]   %8.1f  %s  %ld\n", e.t_ms / 1000.0, evName(e.code), (long)e.val);
    }
    logf("[diag] last session's battery, last %d s (V):", BATT_HIST);
    for (int i = 0; i < BATT_HIST; ++i) logf(" %.2f", prev.batt_1hz[(prev.batt_head + i) % BATT_HIST] / 1000.0);
    logf("\n");
  }

  // Toast: only the endings that aren't a normal switch-off. A switch-off and a power glitch look identical
  // (POWER-ON), so those stay in the history only.
  esp_reset_reason_t r = (esp_reset_reason_t)reason;
  if (r == ESP_RST_BROWNOUT || r == ESP_RST_PANIC || r == ESP_RST_INT_WDT || r == ESP_RST_TASK_WDT ||
      r == ESP_RST_WDT || r == ESP_RST_DEEPSLEEP) {
    snprintf(toast, sizeof toast, "Last shutdown: %s after %lu min%s", reasonShort(reason),
             (unsigned long)(cur.prev_up_s / 60), cur.prev_moving ? " (motor moving)" : "");
  } else if (r == ESP_RST_POWERON && (cur.last_ev == EV_POWER_DOWN || cur.last_ev == EV_BATT_CUTOFF)) {
    // The cut-off sleeps with no wake source, so the box comes back through a power cycle (POWER-ON) and only
    // the alive record (written just before the sleep) tells us it was the battery cut-off.
    snprintf(toast, sizeof toast, "Last shutdown: battery cut-off at %.2f V after %lu min",
             cur.prev_batt_mv / 1000.0, (unsigned long)(cur.prev_up_s / 60));
  } else if (r == ESP_RST_POWERON && cur.src == 2 && cur.prev_batt_min_mv != 0xFFFF &&
             cur.prev_batt_min_mv < cfg::BATT_WARN_V * 1000) {
    // Power lost after the pack had dipped below the warning level: the pack's own protection (5.8 V) or a sag.
    snprintf(toast, sizeof toast, "Last shutdown: power lost, battery had dipped to %.2f V",
             cur.prev_batt_min_mv / 1000.0);
  }
}

void event(Ev e, int32_t val) {
  push(e, val);
  logf("[diag] %.1f s %s %ld\n", millis() / 1000.0, evName(e), (long)val);
}

void tick(uint32_t now, const Live &l) {
  rtc.up_ms = now;
  uint16_t mv = (uint16_t)(l.batt_v > 0 ? l.batt_v * 1000.0f : 0);
  rtc.batt_mv = mv;
  if (mv > cfg::BATT_ABSENT_V * 1000 && mv < rtc.batt_min_mv) rtc.batt_min_mv = mv;  // ignore pack-off leak readings
  rtc.moving = l.moving;
  rtc.inh = l.inhibits;
  if (now - last_1hz >= 1000) {
    last_1hz = now;
    rtc.batt_1hz[rtc.batt_head] = mv;
    rtc.batt_head = (uint8_t)((rtc.batt_head + 1) % BATT_HIST);
    rtc.heap = ESP.getFreeHeap();
    if (rtc.heap < rtc.heap_min) rtc.heap_min = rtc.heap;
    rtc.temp_c = (int8_t)temperatureRead();
    uint8_t sta = (uint8_t)WiFi.softAPgetStationNum();
    rtc.sta = sta;
    if (sta != last_sta) { last_sta = sta; event(EV_WIFI_STA, sta); }
    if (rtc.heap < HEAP_LOW && !heap_warned) { heap_warned = true; event(EV_HEAP_LOW, (int32_t)rtc.heap); }
    if (hb_on) {
      logf("HB %lu s batt %.2f V min %.2f heap %lu min %lu psram %lu temp %d C sta %u %s inh 0x%02x\n",
           (unsigned long)(now / 1000), mv / 1000.0, rtc.batt_min_mv == 0xFFFF ? 0.0 : rtc.batt_min_mv / 1000.0,
           (unsigned long)rtc.heap, (unsigned long)rtc.heap_min, (unsigned long)ESP.getFreePsram(),
           (int)rtc.temp_c, sta, l.moving ? "MOVING" : "idle", l.inhibits);
    }
  }
  if (now - last_alive >= ALIVE_MS) { last_alive = now; writeAlive(); }
}

void beforeSleep() {
  push(EV_POWER_DOWN, rtc.batt_mv);
  writeAlive();
}

static void dump() {
  BootRec hist[HIST];
  int cnt = (int)(nv.getBytes("hist", hist, sizeof hist) / sizeof(BootRec));
  logf("[diag] boot history, oldest first (%d):\n", cnt);
  logf("[diag]  boot  reset reason                               prev up s  batt V  min V  temp  state  last event\n");
  for (int i = 0; i < cnt; ++i) {
    const BootRec &b = hist[i];
    if (!b.src) {
      logf("[diag] %5lu  %-42s  (no record of the session before)\n", (unsigned long)b.boot_no, reasonName(b.reason));
      continue;
    }
    logf("[diag] %5lu  %-42s  %9lu  %6.2f  %5.2f  %4d  %-6s %s%s\n", (unsigned long)b.boot_no, reasonName(b.reason),
         (unsigned long)b.prev_up_s, b.prev_batt_mv / 1000.0, b.prev_batt_min_mv / 1000.0, (int)b.prev_temp_c,
         b.prev_moving ? "MOVING" : "idle", evName(b.last_ev), b.src == 2 ? " (alive rec)" : "");
  }
  logf("[diag] this session: up %lu s, batt %.2f V (min %.2f), heap min %lu, events %u\n",
       (unsigned long)(rtc.up_ms / 1000), rtc.batt_mv / 1000.0,
       rtc.batt_min_mv == 0xFFFF ? 0.0 : rtc.batt_min_mv / 1000.0, (unsigned long)rtc.heap_min, rtc.ev_n);
}

void serialCommand(const char *arg) {
  if (arg && strcmp(arg, "clear") == 0) {
    nv.remove("hist");
    nv.remove("alive");
    logf("[diag] history cleared\n");
  } else if (arg && strncmp(arg, "hb", 2) == 0) {
    hb_on = strstr(arg, "off") == nullptr;
    logf("[diag] heartbeat %s\n", hb_on ? "on" : "off");
  } else {
    dump();
  }
}

const char *lastShutdownText() { return toast; }

}  // namespace diag
