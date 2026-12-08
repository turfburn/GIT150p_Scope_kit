// LVGL 8.3 touch UI: night-vision red on black. Layout per docs/ui-design (480x272 landscape):
// 28 px status bar on top, 72 px nav column on the left, 400x240 page area, overlays on the top layer.
// Only app.h is used to talk to the firmware. Text uses "um"/"usteps" because the built-in
// Montserrat fonts have no micro sign (U+00B5), and a bullet (U+2022) because they have no
// middle dot (U+00B7).
#include "ui.h"

#include <lvgl.h>
#include <esp_heap_caps.h>
#include <cmath>
#include <cstdio>
#include <cstring>

#include "../app.h"
#include "../diag.h"
#include "../hal_board.h"
#include "config.h"
#include "pod.h"

namespace {

constexpr int W = 480, H = 272, BAR_H = 28, NAV_W = 72;
constexpr int PX = NAV_W + 4, PY = BAR_H + 4, PW = W - PX, PH = H - PY;  // page area 400 x 240
constexpr uint32_t HOLD_MS = 400;     // press longer than this = hold-to-drive
constexpr uint32_t UNLOCK_MS = 2000;  // hold the status bar this long to leave touch lock
constexpr uint32_t REFRESH_MS = 100;

#define BULLET "\xE2\x80\xA2"
#define DEGC "\xC2\xB0" "C"

const lv_color_t RED = lv_color_hex(0xFF2410);
const lv_color_t DIM = lv_color_hex(0x3D0500);
const lv_color_t FAINT = lv_color_hex(0x8A1608);  // disabled text / borders
const lv_color_t BLACK = lv_color_hex(0x000000);

// ---------- LVGL glue ----------
lv_disp_draw_buf_t draw_buf;
lv_disp_drv_t disp_drv;
lv_indev_drv_t indev_drv;

void flush_cb(lv_disp_drv_t *drv, const lv_area_t *a, lv_color_t *px) {
  // UNCERTAIN(D6): drawing straight to the panel (gfx is the bare NV3041A, not a canvas). If the
  // panel shows tearing or garbage, switch gfx to an Arduino_Canvas and call gfx->flush() here.
  const uint32_t w = a->x2 - a->x1 + 1, h = a->y2 - a->y1 + 1;
#if LV_COLOR_16_SWAP
  gfx->draw16bitBeRGBBitmap(a->x1, a->y1, (uint16_t *)&px->full, w, h);
#else
  gfx->draw16bitRGBBitmap(a->x1, a->y1, (uint16_t *)&px->full, w, h);
#endif
  lv_disp_flush_ready(drv);
}

void touch_cb(lv_indev_drv_t *, lv_indev_data_t *d) {
  uint16_t x = 0, y = 0;
  // UNCERTAIN(D6): touch_read() returns raw GT911 coordinates assumed 1:1 with the panel
  // (480x272, rotation 0). If taps land mirrored/offset, fix the mapping in hal_board.cpp.
  bool down = touch_read(x, y);
  d->state = down ? LV_INDEV_STATE_PR : LV_INDEV_STATE_REL;
  d->point.x = x < W ? x : W - 1;
  d->point.y = y < H ? y : H - 1;
}

// ---------- styles ----------
lv_style_t st_btn, st_btn_pr, st_btn_chk, st_btn_dis, st_box, st_plain, st_slider_knob, st_sb;

void init_styles() {
  lv_style_init(&st_btn);
  lv_style_set_bg_color(&st_btn, DIM);
  lv_style_set_bg_opa(&st_btn, LV_OPA_COVER);
  lv_style_set_border_color(&st_btn, RED);
  lv_style_set_border_width(&st_btn, 2);
  lv_style_set_radius(&st_btn, 8);
  lv_style_set_text_color(&st_btn, RED);

  lv_style_init(&st_btn_pr);  // pressed: inverted
  lv_style_set_bg_color(&st_btn_pr, RED);
  lv_style_set_text_color(&st_btn_pr, BLACK);

  lv_style_init(&st_btn_chk);  // checked / highlighted: inverted
  lv_style_set_bg_color(&st_btn_chk, RED);
  lv_style_set_bg_opa(&st_btn_chk, LV_OPA_COVER);
  lv_style_set_text_color(&st_btn_chk, BLACK);

  lv_style_init(&st_btn_dis);
  lv_style_set_bg_color(&st_btn_dis, BLACK);
  lv_style_set_border_color(&st_btn_dis, FAINT);
  lv_style_set_text_color(&st_btn_dis, FAINT);

  lv_style_init(&st_box);  // bordered label / chip
  lv_style_set_bg_color(&st_box, DIM);
  lv_style_set_bg_opa(&st_box, LV_OPA_COVER);
  lv_style_set_border_color(&st_box, RED);
  lv_style_set_border_width(&st_box, 1);
  lv_style_set_radius(&st_box, 4);
  lv_style_set_text_color(&st_box, RED);

  lv_style_init(&st_plain);  // transparent container
  lv_style_set_bg_opa(&st_plain, LV_OPA_TRANSP);
  lv_style_set_border_width(&st_plain, 0);
  lv_style_set_pad_all(&st_plain, 0);
  lv_style_set_radius(&st_plain, 0);
  lv_style_set_text_color(&st_plain, RED);

  lv_style_init(&st_slider_knob);
  lv_style_set_bg_color(&st_slider_knob, RED);
  lv_style_set_bg_opa(&st_slider_knob, LV_OPA_COVER);
  lv_style_set_pad_all(&st_slider_knob, 9);

  lv_style_init(&st_sb);  // always-on scrollbar, bright enough to notice (was FAINT, 5 px, only while dragging)
  lv_style_set_bg_color(&st_sb, RED);
  lv_style_set_bg_opa(&st_sb, LV_OPA_70);
  lv_style_set_width(&st_sb, 6);
  lv_style_set_radius(&st_sb, 3);
  lv_style_set_pad_right(&st_sb, 0);
}

// ---------- widget helpers ----------
void set_text(lv_obj_t *l, const char *s) {  // only touch the label if the text changed
  if (strcmp(lv_label_get_text(l), s) != 0) lv_label_set_text(l, s);
}
void set_checked(lv_obj_t *o, bool on) {
  if (on == lv_obj_has_state(o, LV_STATE_CHECKED)) return;
  if (on) lv_obj_add_state(o, LV_STATE_CHECKED); else lv_obj_clear_state(o, LV_STATE_CHECKED);
}
void set_enabled(lv_obj_t *o, bool on) {
  if (on == !lv_obj_has_state(o, LV_STATE_DISABLED)) return;
  if (on) lv_obj_clear_state(o, LV_STATE_DISABLED); else lv_obj_add_state(o, LV_STATE_DISABLED);
}
void set_hidden(lv_obj_t *o, bool hide) {
  if (hide == lv_obj_has_flag(o, LV_OBJ_FLAG_HIDDEN)) return;
  if (hide) lv_obj_add_flag(o, LV_OBJ_FLAG_HIDDEN); else lv_obj_clear_flag(o, LV_OBJ_FLAG_HIDDEN);
}

lv_obj_t *make_label(lv_obj_t *p, const char *t, const lv_font_t *f, int x, int y) {
  lv_obj_t *l = lv_label_create(p);
  lv_label_set_text(l, t);
  lv_obj_set_style_text_font(l, f, 0);
  lv_obj_set_style_text_color(l, RED, 0);
  lv_obj_set_pos(l, x, y);
  return l;
}

lv_obj_t *make_box(lv_obj_t *p, int x, int y, int w, int h) {  // transparent container
  lv_obj_t *o = lv_obj_create(p);
  lv_obj_remove_style_all(o);
  lv_obj_add_style(o, &st_plain, 0);
  lv_obj_set_pos(o, x, y);
  lv_obj_set_size(o, w, h);
  lv_obj_clear_flag(o, LV_OBJ_FLAG_SCROLLABLE);
  return o;
}

// Button with a main label (child 0) and an optional small subtitle (child 1).
lv_obj_t *make_btn(lv_obj_t *p, int x, int y, int w, int h, const char *text, const char *sub,
                   const lv_font_t *f = &lv_font_montserrat_20) {
  lv_obj_t *b = lv_btn_create(p);
  lv_obj_remove_style_all(b);
  lv_obj_add_style(b, &st_btn, 0);
  lv_obj_add_style(b, &st_btn_pr, LV_STATE_PRESSED);
  lv_obj_add_style(b, &st_btn_chk, LV_STATE_CHECKED);
  lv_obj_add_style(b, &st_btn_dis, LV_STATE_DISABLED);
  lv_obj_set_pos(b, x, y);
  lv_obj_set_size(b, w, h);
  lv_obj_t *l = lv_label_create(b);
  lv_label_set_text(l, text);
  lv_obj_set_style_text_font(l, f, 0);
  lv_obj_align(l, LV_ALIGN_CENTER, 0, sub ? -9 : 0);
  lv_obj_t *s = lv_label_create(b);
  lv_label_set_text(s, sub ? sub : "");
  lv_obj_set_style_text_font(s, &lv_font_montserrat_14, 0);
  lv_obj_align(s, LV_ALIGN_CENTER, 0, 13);
  if (!sub) lv_obj_add_flag(s, LV_OBJ_FLAG_HIDDEN);
  return b;
}
void set_sub(lv_obj_t *b, const char *s) {
  lv_obj_t *l = lv_obj_get_child(b, 1);
  if (strcmp(lv_label_get_text(l), s) == 0) return;
  lv_label_set_text(l, s);
  lv_obj_align(l, LV_ALIGN_CENTER, 0, 13);
}
void set_main(lv_obj_t *b, const char *s) { set_text(lv_obj_get_child(b, 0), s); }

// ---------- UI state ----------
enum Page { P_FOCUS, P_ACTIONS, P_PAD, P_TARGETS, P_SETUP, P_COUNT };
lv_obj_t *page[P_COUNT], *nav_btn[P_COUNT];
int cur_page = P_FOCUS;

// status bar
lv_obj_t *bar, *l_state, *c_unset, *c_slow, *c_stall, *l_lock, *dot_link, *dot_pad, *l_link, *l_temp, *l_batt;
uint32_t unlock_t0 = 0;
bool unlock_armed = false;
// focus page
lv_obj_t *l_pos, *l_usteps, *l_stall_warn, *b_in, *b_out, *b_cam, *b_vis, *b_step[3], *b_stop;
// actions page
lv_obj_t *b_af, *b_bah, *b_save_lg, *b_go_lg, *b_go_cam, *b_go_vis, *b_settle;
// pad page
lv_obj_t *b_pad[4];  // 0 N/UP, 1 S/DOWN, 2 W/LEFT, 3 E/RIGHT
lv_obj_t *b_pad_stop, *b_pad_mode, *b_rate_m, *b_rate_p, *l_pad_info, *l_pad_bottom, *l_pad_bottom2;
bool pad_focus_mode = false;
// targets page
lv_obj_t *b_tgt_refresh, *b_tgt_filter, *l_tgt_status, *tgt_list, *b_tgt_goto, *l_tgt_msg;
lv_obj_t *tgt_sel_row = nullptr;
int tgt_sel_id = -1;
char tgt_sel_name[48] = "";
char tgt_filter[24] = "";  // "" = ALL
uint32_t tgt_built_gen = 0xFFFFFFFFu;
bool tgt_dirty = true;
int tgt_shown = 0;
// setup page
lv_obj_t *sl_bright, *l_bright, *l_over, *l_cur, *l_kstep, *b_lock, *b_podled, *b_usb, *b_padlink, *l_wifi;
// Pad-link-only widgets (hidden while Settings::pad_link is off: the laptop-only setup)
lv_obj_t *l_af_note, *gb_gpad;
lv_obj_t *l_geo[8], *l_geo_hint;
bool setup_dirty = false, geo_changed = false;
void show_page(int i);
// overlays
lv_obj_t *btn_boot_keep;  // hidden when the saved position is suspect (a move was cut short)
lv_obj_t *ov_boot, *l_boot, *ov_cut, *ov_confirm, *ov_tgt, *l_tgt_q, *banner, *l_banner, *toast, *l_toast;
char last_refusal[48] = "";
// scroll hints: an up / down arrow at the right edge of a scrolling area while more content lies that way
struct ScrollHint { lv_obj_t *scroller, *up, *down; };
ScrollHint hint_setup, hint_tgt;
// glove mode: two full-screen pages with ~20 mm targets, no nav column, no scrolling (not saved; off at boot)
lv_obj_t *g_focus, *g_pad, *gl_pos, *gb_in, *gb_out, *gb_step, *gb_stop, *gb_rate_m, *gb_rate_p, *gb_pstop;
lv_obj_t *gb_pad[4];
bool glove = false;
int glove_page = 0;  // 0 focus, 1 pad
lv_obj_t *b_glove;   // Setup button
uint32_t toast_until = 0;

// ---------- hold-to-drive for IN / OUT (Focus screen and Pad FOCUS mode) ----------
bool g_held = false;  // a hold-drive is active (single touch, so one flag is enough)

void drive_event(int dir, lv_event_code_t code) {
  switch (code) {
    case LV_EVENT_PRESSED: g_held = false; break;
    case LV_EVENT_LONG_PRESSED:  // indev long_press_time = HOLD_MS
      g_held = true;
      app.holdStart(dir);
      break;
    case LV_EVENT_RELEASED:
      if (g_held) { app.holdEnd(); g_held = false; } else app.jogTap(dir);
      break;
    case LV_EVENT_PRESS_LOST:
      if (g_held) { app.holdEnd(); g_held = false; }
      break;
    default: break;
  }
}
void drive_cb(lv_event_t *e) {
  drive_event((int)(intptr_t)lv_event_get_user_data(e), lv_event_get_code(e));
}

void step_cb(lv_event_t *e) { app.setJogIndex((int)(intptr_t)lv_event_get_user_data(e)); }
void stop_cb(lv_event_t *) { app.stop(); }

// Preset: tap = go to (if set), long press = store here.
bool preset_long = false;
void preset_cb(lv_event_t *e) {
  const Preset p = (Preset)(intptr_t)lv_event_get_user_data(e);
  switch (lv_event_get_code(e)) {
    case LV_EVENT_PRESSED: preset_long = false; break;
    case LV_EVENT_LONG_PRESSED: preset_long = true; app.storePreset(p); break;
    case LV_EVENT_RELEASED:
      if (!preset_long && app.presetSet(p)) app.gotoPreset(p);
      break;
    default: break;
  }
}

// ---------- pages ----------
void build_focus(lv_obj_t *p) {
  l_pos = make_label(p, "0.000", &lv_font_montserrat_48, 0, 0);
  l_usteps = make_label(p, "mm\n0 usteps", &lv_font_montserrat_14, 0, 0);
  lv_obj_set_style_text_align(l_usteps, LV_TEXT_ALIGN_RIGHT, 0);
  lv_obj_align(l_usteps, LV_ALIGN_TOP_RIGHT, 0, 8);

  l_stall_warn = lv_label_create(p);  // replaces the big readout while a stall is latched
  lv_obj_add_style(l_stall_warn, &st_btn_chk, 0);
  lv_obj_set_style_pad_all(l_stall_warn, 4, 0);
  lv_obj_set_style_text_font(l_stall_warn, &lv_font_montserrat_14, 0);
  lv_obj_set_width(l_stall_warn, 400);
  lv_label_set_text(l_stall_warn, "STALL - position may be lost.\nRe-zero at the bottom stop in SETUP.");
  lv_obj_set_pos(l_stall_warn, 0, 4);
  lv_obj_add_flag(l_stall_warn, LV_OBJ_FLAG_HIDDEN);

  b_in = make_btn(p, 0, 56, 197, 60, "IN", nullptr, &lv_font_montserrat_28);
  b_out = make_btn(p, 203, 56, 197, 60, "OUT", "ends inward", &lv_font_montserrat_28);
  lv_obj_add_event_cb(b_in, drive_cb, LV_EVENT_ALL, (void *)(intptr_t)-1);
  lv_obj_add_event_cb(b_out, drive_cb, LV_EVENT_ALL, (void *)(intptr_t)1);

  b_cam = make_btn(p, 0, 120, 197, 56, "CAMERA", "not set");
  b_vis = make_btn(p, 203, 120, 197, 56, "VISUAL", "not set");
  lv_obj_add_event_cb(b_cam, preset_cb, LV_EVENT_ALL, (void *)(intptr_t)Preset::Camera);
  lv_obj_add_event_cb(b_vis, preset_cb, LV_EVENT_ALL, (void *)(intptr_t)Preset::Visual);

  static const char *names[3] = {"5 um", "50 um", "500 um"};
  for (int i = 0; i < 3; i++) {
    b_step[i] = make_btn(p, i * 86, 182, 80, 56, names[i], nullptr);
    lv_obj_add_event_cb(b_step[i], step_cb, LV_EVENT_CLICKED, (void *)(intptr_t)i);
  }
  b_stop = make_btn(p, 258, 182, 142, 56, "STOP", nullptr, &lv_font_montserrat_28);
  lv_obj_add_style(b_stop, &st_btn_chk, 0);  // always solid so it stands out
  lv_obj_add_event_cb(b_stop, stop_cb, LV_EVENT_CLICKED, nullptr);
}

void af_cb(lv_event_t *e) { app.requestAutofocus((bool)(intptr_t)lv_event_get_user_data(e)); }  // UNCERTAIN(D19/D20)
void save_lg_cb(lv_event_t *) { app.storePreset(Preset::LastGood); }
void go_cb(lv_event_t *e) {
  const Preset pr = (Preset)(intptr_t)lv_event_get_user_data(e);
  if (app.presetSet(pr)) app.gotoPreset(pr);
}
void settle_cb(lv_event_t *) { app.settle(); }

void build_actions(lv_obj_t *p) {
  b_af = make_btn(p, 0, 0, 197, 52, "AUTOFOCUS", "via SharpCap");
  b_bah = make_btn(p, 203, 0, 197, 52, "BAHTINOV", "via SharpCap");
  lv_obj_add_event_cb(b_af, af_cb, LV_EVENT_CLICKED, (void *)(intptr_t)0);
  lv_obj_add_event_cb(b_bah, af_cb, LV_EVENT_CLICKED, (void *)(intptr_t)1);
  lv_obj_t *n = make_label(p, "Runs in SharpCap on the laptop (D19/D20 unverified)", &lv_font_montserrat_14, 0, 55);
  lv_obj_set_width(n, 400);
  lv_label_set_long_mode(n, LV_LABEL_LONG_DOT);
  l_af_note = n;
  b_save_lg = make_btn(p, 0, 76, 197, 52, "SAVE LAST GOOD", "store current position",
                       &lv_font_montserrat_14);
  b_go_lg = make_btn(p, 203, 76, 197, 52, "GO TO LAST GOOD", "not set", &lv_font_montserrat_14);
  lv_obj_add_event_cb(b_save_lg, save_lg_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_add_event_cb(b_go_lg, go_cb, LV_EVENT_CLICKED, (void *)(intptr_t)Preset::LastGood);
  b_go_cam = make_btn(p, 0, 132, 197, 52, "GO TO CAMERA", "not set");
  b_go_vis = make_btn(p, 203, 132, 197, 52, "GO TO VISUAL", "not set");
  lv_obj_add_event_cb(b_go_cam, go_cb, LV_EVENT_CLICKED, (void *)(intptr_t)Preset::Camera);
  lv_obj_add_event_cb(b_go_vis, go_cb, LV_EVENT_CLICKED, (void *)(intptr_t)Preset::Visual);
  b_settle = make_btn(p, 0, 188, 197, 52, "SETTLE INWARD", "out, then back in");
  lv_obj_add_event_cb(b_settle, settle_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_t *s = make_btn(p, 203, 188, 197, 52, "STOP", nullptr, &lv_font_montserrat_28);
  lv_obj_add_style(s, &st_btn_chk, 0);
  lv_obj_add_event_cb(s, stop_cb, LV_EVENT_CLICKED, nullptr);
}

// Pad arrows: index 0 N/UP, 1 S/DOWN, 2 W/LEFT, 3 E/RIGHT.
void pad_cb(lv_event_t *e) {
  const int idx = (int)(intptr_t)lv_event_get_user_data(e);
  const lv_event_code_t c = lv_event_get_code(e);
  if (!pad_focus_mode) {
    static const char dirs[4] = {'N', 'S', 'W', 'E'};
    if (c == LV_EVENT_PRESSED) app.padPress(dirs[idx]);
    else if (c == LV_EVENT_RELEASED || c == LV_EVENT_PRESS_LOST) app.padRelease();
    return;
  }
  if (idx < 2) {  // UP = OUT, DOWN = IN: same tap/hold behaviour as the Focus screen
    drive_event(idx == 0 ? 1 : -1, c);
  } else if (c == LV_EVENT_CLICKED) {  // LEFT = finer, RIGHT = coarser
    const int j = (int)app.settings().jog_index + (idx == 2 ? -1 : 1);
    app.setJogIndex(j < 0 ? 0 : (j > 2 ? 2 : j));
  }
}
void pad_mode_cb(lv_event_t *) { pad_focus_mode = !pad_focus_mode; }
void rate_cb(lv_event_t *e) { app.padRate((int)(intptr_t)lv_event_get_user_data(e)); }

void build_pad(lv_obj_t *p) {
  static const int px[4] = {102, 102, 0, 204}, py[4] = {0, 124, 62, 62};
  static const char *txt[4] = {LV_SYMBOL_UP, LV_SYMBOL_DOWN, LV_SYMBOL_LEFT, LV_SYMBOL_RIGHT};
  for (int i = 0; i < 4; i++) {
    b_pad[i] = make_btn(p, px[i], py[i], 96, 56, txt[i], "", &lv_font_montserrat_20);
    lv_obj_add_event_cb(b_pad[i], pad_cb, LV_EVENT_ALL, (void *)(intptr_t)i);
  }
  b_pad_stop = make_btn(p, 102, 62, 96, 56, "STOP", nullptr);
  lv_obj_add_style(b_pad_stop, &st_btn_chk, 0);
  lv_obj_add_event_cb(b_pad_stop, stop_cb, LV_EVENT_CLICKED, nullptr);

  b_pad_mode = make_btn(p, 310, 0, 90, 56, "ALT-AZ", "tap: mode");
  lv_obj_add_event_cb(b_pad_mode, pad_mode_cb, LV_EVENT_CLICKED, nullptr);
  l_pad_info = make_label(p, "RATE -", &lv_font_montserrat_14, 310, 66);
  b_rate_m = make_btn(p, 310, 92, 42, 56, "-", nullptr, &lv_font_montserrat_28);
  b_rate_p = make_btn(p, 358, 92, 42, 56, "+", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b_rate_m, rate_cb, LV_EVENT_CLICKED, (void *)(intptr_t)-1);
  lv_obj_add_event_cb(b_rate_p, rate_cb, LV_EVENT_CLICKED, (void *)(intptr_t)1);

  l_pad_bottom = make_label(p, "", &lv_font_montserrat_20, 0, 190);
  l_pad_bottom2 = make_label(p, "", &lv_font_montserrat_14, 0, 218);
  lv_obj_set_width(l_pad_bottom, 400);
  lv_obj_set_width(l_pad_bottom2, 400);
  lv_label_set_long_mode(l_pad_bottom2, LV_LABEL_LONG_DOT);
}

// ---------- scroll hints ----------
lv_obj_t *hint_arrow(lv_obj_t *scroller, const char *sym, lv_align_t al, int x_ofs) {
  lv_obj_t *l = lv_label_create(scroller);
  lv_obj_add_flag(l, LV_OBJ_FLAG_FLOATING);  // stays put while the content scrolls, ignored by layout
  lv_obj_clear_flag(l, LV_OBJ_FLAG_CLICKABLE);
  lv_label_set_text(l, sym);
  lv_obj_set_style_text_font(l, &lv_font_montserrat_14, 0);
  lv_obj_set_style_text_color(l, BLACK, 0);
  lv_obj_set_style_bg_color(l, RED, 0);
  lv_obj_set_style_bg_opa(l, LV_OPA_COVER, 0);
  lv_obj_set_style_radius(l, 3, 0);
  lv_obj_set_style_pad_all(l, 1, 0);
  lv_obj_align(l, al, x_ofs, 0);  // x_ofs from the content area's right edge: lands just left of the scrollbar
  lv_obj_add_flag(l, LV_OBJ_FLAG_HIDDEN);
  return l;
}
void add_scroll_hint(ScrollHint &h, lv_obj_t *scroller, int x_ofs) {
  lv_obj_set_scrollbar_mode(scroller, LV_SCROLLBAR_MODE_ON);
  h.scroller = scroller;
  h.up = hint_arrow(scroller, LV_SYMBOL_UP, LV_ALIGN_TOP_RIGHT, x_ofs);
  h.down = hint_arrow(scroller, LV_SYMBOL_DOWN, LV_ALIGN_BOTTOM_RIGHT, x_ofs);
}
void refresh_scroll_hint(const ScrollHint &h) {
  set_hidden(h.up, lv_obj_get_scroll_top(h.scroller) <= 2);
  set_hidden(h.down, lv_obj_get_scroll_bottom(h.scroller) <= 2);
}

// ---------- glove mode ----------
// Two full-screen pages under the status bar with targets of ~76-100 px (15-20 mm at ~5 px/mm), for
// gloved use in the cold. Actions fire on release (or on hold), never on press, so a fat or bouncy touch
// doesn't double-fire. NOTE: the GT911 is capacitive; plain gloves don't register at all, so this needs
// conductive-fingertip gloves.
void show_glove(bool on, int pg) {
  if (!on) {  // leaving: make sure nothing is still driving
    if (g_held) { app.holdEnd(); g_held = false; }
    app.padRelease();
  }
  glove = on;
  glove_page = pg;
  set_hidden(g_focus, !(on && pg == 0));
  set_hidden(g_pad, !(on && pg == 1));
}
void glove_on_cb(lv_event_t *) { show_glove(true, 0); }
void glove_exit_cb(lv_event_t *) { show_glove(false, 0); }  // LONG_PRESSED: hold to leave
void glove_page_cb(lv_event_t *e) { show_glove(true, (int)(intptr_t)lv_event_get_user_data(e)); }
void glove_step_cb(lv_event_t *) { app.setJogIndex(((int)app.settings().jog_index + 1) % 3); }
void glove_pad_cb(lv_event_t *e) {  // 0 N, 1 S, 2 W, 3 E: press = move, release = stop
  static const char dirs[4] = {'N', 'S', 'W', 'E'};
  const lv_event_code_t c = lv_event_get_code(e);
  if (c == LV_EVENT_PRESSED) app.padPress(dirs[(int)(intptr_t)lv_event_get_user_data(e)]);
  else if (c == LV_EVENT_RELEASED || c == LV_EVENT_PRESS_LOST) app.padRelease();
}

lv_obj_t *glove_page_box() {
  lv_obj_t *g = make_box(lv_scr_act(), 0, BAR_H, W, H - BAR_H);  // 480 x 244, covers nav + page area
  lv_obj_set_style_bg_color(g, BLACK, 0);
  lv_obj_set_style_bg_opa(g, LV_OPA_COVER, 0);
  lv_obj_add_flag(g, LV_OBJ_FLAG_CLICKABLE);  // swallow touches between buttons
  lv_obj_add_flag(g, LV_OBJ_FLAG_HIDDEN);
  return g;
}

void build_glove() {
  // Focus: position on top; IN / STOP / OUT 100 px tall; STEP / PAD / EXIT 90 px tall.
  g_focus = glove_page_box();
  gl_pos = make_label(g_focus, "0.000 mm", &lv_font_montserrat_28, 8, 6);
  gb_in = make_btn(g_focus, 4, 44, 180, 100, "IN", nullptr, &lv_font_montserrat_48);
  gb_stop = make_btn(g_focus, 190, 44, 100, 100, "STOP", nullptr, &lv_font_montserrat_28);
  gb_out = make_btn(g_focus, 296, 44, 180, 100, "OUT", nullptr, &lv_font_montserrat_48);
  lv_obj_add_style(gb_stop, &st_btn_chk, 0);
  lv_obj_add_event_cb(gb_in, drive_cb, LV_EVENT_ALL, (void *)(intptr_t)-1);
  lv_obj_add_event_cb(gb_out, drive_cb, LV_EVENT_ALL, (void *)(intptr_t)1);
  lv_obj_add_event_cb(gb_stop, stop_cb, LV_EVENT_CLICKED, nullptr);
  gb_step = make_btn(g_focus, 4, 150, 180, 90, "STEP", "50 um", &lv_font_montserrat_28);
  lv_obj_add_event_cb(gb_step, glove_step_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_t *b = make_btn(g_focus, 190, 150, 100, 90, "PAD", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, glove_page_cb, LV_EVENT_CLICKED, (void *)(intptr_t)1);
  gb_gpad = b;
  b = make_btn(g_focus, 296, 150, 180, 90, "EXIT", "hold", &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, glove_exit_cb, LV_EVENT_LONG_PRESSED, nullptr);

  // Pad: 3 x 3 grid of 76 px rows. Mount moves only; FOCUS goes back.
  g_pad = glove_page_box();
  static const int gx[3] = {4, 162, 324}, gw[3] = {152, 156, 152}, gy[3] = {4, 84, 164};
  gb_rate_m = make_btn(g_pad, gx[0], gy[0], gw[0], 76, "RATE -", "", &lv_font_montserrat_28);
  gb_pad[0] = make_btn(g_pad, gx[1], gy[0], gw[1], 76, LV_SYMBOL_UP, "N", &lv_font_montserrat_28);
  gb_rate_p = make_btn(g_pad, gx[2], gy[0], gw[2], 76, "RATE +", "", &lv_font_montserrat_28);
  gb_pad[2] = make_btn(g_pad, gx[0], gy[1], gw[0], 76, LV_SYMBOL_LEFT, "W", &lv_font_montserrat_28);
  gb_pstop = make_btn(g_pad, gx[1], gy[1], gw[1], 76, "STOP", "", &lv_font_montserrat_28);
  gb_pad[3] = make_btn(g_pad, gx[2], gy[1], gw[2], 76, LV_SYMBOL_RIGHT, "E", &lv_font_montserrat_28);
  b = make_btn(g_pad, gx[0], gy[2], gw[0], 76, "FOCUS", nullptr, &lv_font_montserrat_28);
  gb_pad[1] = make_btn(g_pad, gx[1], gy[2], gw[1], 76, LV_SYMBOL_DOWN, "S", &lv_font_montserrat_28);
  lv_obj_t *x = make_btn(g_pad, gx[2], gy[2], gw[2], 76, "EXIT", "hold", &lv_font_montserrat_28);
  lv_obj_add_style(gb_pstop, &st_btn_chk, 0);
  for (int i = 0; i < 4; i++) lv_obj_add_event_cb(gb_pad[i], glove_pad_cb, LV_EVENT_ALL, (void *)(intptr_t)i);
  lv_obj_add_event_cb(gb_pstop, stop_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_add_event_cb(gb_rate_m, rate_cb, LV_EVENT_CLICKED, (void *)(intptr_t)-1);
  lv_obj_add_event_cb(gb_rate_p, rate_cb, LV_EVENT_CLICKED, (void *)(intptr_t)1);
  lv_obj_add_event_cb(b, glove_page_cb, LV_EVENT_CLICKED, (void *)(intptr_t)0);
  lv_obj_add_event_cb(x, glove_exit_cb, LV_EVENT_LONG_PRESSED, nullptr);
}

void refresh_glove(const AppStatus &s) {
  char b[40];
  if (glove_page == 0) {
    if (s.stall) snprintf(b, sizeof b, "STALL - re-zero (exit glove mode)");
    else snprintf(b, sizeof b, "%.3f mm", s.pos_mm);
    set_text(gl_pos, b);
    snprintf(b, sizeof b, "%.0f um", app.jogStepUm());
    set_sub(gb_step, b);
    return;
  }
  for (int i = 0; i < 4; i++) set_enabled(gb_pad[i], s.pad_host);
  set_enabled(gb_rate_m, s.pad_host);
  set_enabled(gb_rate_p, s.pad_host);
  if (s.pad_rate > 0) snprintf(b, sizeof b, "rate %d", s.pad_rate);
  else snprintf(b, sizeof b, "rate -");
  set_sub(gb_rate_m, b);
  set_sub(gb_rate_p, b);
  set_sub(gb_pstop, s.pad_host ? (s.mount_ok ? "mount OK" : "mount not ready") : "no laptop");
}

// ---------- targets page ----------
void tgt_row_cb(lv_event_t *e) {
  lv_obj_t *row = lv_event_get_target(e);
  if (tgt_sel_row && tgt_sel_row != row) set_checked(tgt_sel_row, false);
  tgt_sel_row = row;
  set_checked(row, true);
  tgt_sel_id = (int)(intptr_t)lv_event_get_user_data(e);
  const char *nm = lv_label_get_text(lv_obj_get_child(row, 0));
  strncpy(tgt_sel_name, nm, sizeof tgt_sel_name - 1);
  tgt_sel_name[sizeof tgt_sel_name - 1] = 0;
}
void tgt_refresh_cb(lv_event_t *) { app.requestTargets(); }
void tgt_filter_cb(lv_event_t *) {  // cycle ALL -> each distinct type in list order -> ALL
  const auto &v = app.targets();
  std::vector<std::string> types;
  for (const PadTarget &t : v) {
    bool seen = false;
    for (const std::string &x : types) if (x == t.type) { seen = true; break; }
    if (!seen) types.push_back(t.type);
  }
  if (!tgt_filter[0]) {
    if (!types.empty()) strncpy(tgt_filter, types[0].c_str(), sizeof tgt_filter - 1);
  } else {
    size_t i = 0;
    while (i < types.size() && types[i] != tgt_filter) i++;
    if (i + 1 < types.size()) strncpy(tgt_filter, types[i + 1].c_str(), sizeof tgt_filter - 1);
    else tgt_filter[0] = 0;
  }
  tgt_filter[sizeof tgt_filter - 1] = 0;
  tgt_dirty = true;
}
void tgt_goto_cb(lv_event_t *) {
  if (tgt_sel_id < 0) return;
  char b[96];
  snprintf(b, sizeof b, "Slew to %s?\nThe mount will move.", tgt_sel_name);
  set_text(l_tgt_q, b);
  set_hidden(ov_tgt, false);
}
void tgt_go_cb(lv_event_t *) {
  set_hidden(ov_tgt, true);
  if (tgt_sel_id >= 0) app.gotoTarget(tgt_sel_id);
}
void tgt_cancel_cb(lv_event_t *) { set_hidden(ov_tgt, true); }

lv_obj_t *row_label(lv_obj_t *row, const char *t, const lv_font_t *f, int x, int y, int w) {
  lv_obj_t *l = lv_label_create(row);
  lv_label_set_long_mode(l, LV_LABEL_LONG_DOT);
  lv_obj_set_width(l, w);
  lv_obj_set_style_text_font(l, f, 0);
  lv_label_set_text(l, t);
  lv_obj_set_pos(l, x, y);
  return l;
}

void build_targets(lv_obj_t *p) {
  b_tgt_refresh = make_btn(p, 0, 0, 120, 48, "REFRESH", nullptr, &lv_font_montserrat_14);
  b_tgt_filter = make_btn(p, 126, 0, 120, 48, "ALL", "type filter", &lv_font_montserrat_14);
  lv_obj_add_event_cb(b_tgt_refresh, tgt_refresh_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_add_event_cb(b_tgt_filter, tgt_filter_cb, LV_EVENT_CLICKED, nullptr);
  l_tgt_status = make_label(p, "", &lv_font_montserrat_14, 254, 16);
  lv_obj_set_width(l_tgt_status, 146);
  lv_label_set_long_mode(l_tgt_status, LV_LABEL_LONG_DOT);

  tgt_list = lv_obj_create(p);
  lv_obj_remove_style_all(tgt_list);
  lv_obj_add_style(tgt_list, &st_plain, 0);
  lv_obj_add_style(tgt_list, &st_sb, LV_PART_SCROLLBAR);
  lv_obj_set_pos(tgt_list, 0, 52);
  lv_obj_set_size(tgt_list, 400, 136);
  lv_obj_set_flex_flow(tgt_list, LV_FLEX_FLOW_COLUMN);  // rows 370 px wide
  lv_obj_set_style_pad_row(tgt_list, 2, 0);
  lv_obj_set_scroll_dir(tgt_list, LV_DIR_VER);
  lv_obj_set_style_pad_right(tgt_list, 30, 0);  // gutter for the scrollbar and the more-arrows
  add_scroll_hint(hint_tgt, tgt_list, 24);  // content is 370 wide: arrow at x ~380-394

  l_tgt_msg = make_label(p, "", &lv_font_montserrat_14, 0, 194);
  lv_obj_set_width(l_tgt_msg, 270);
  lv_label_set_long_mode(l_tgt_msg, LV_LABEL_LONG_WRAP);
  lv_obj_set_height(l_tgt_msg, 44);
  b_tgt_goto = make_btn(p, 280, 192, 120, 48, "GOTO", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b_tgt_goto, tgt_goto_cb, LV_EVENT_CLICKED, nullptr);
}

void rebuild_targets() {
  const auto &v = app.targets();
  if (tgt_filter[0]) {  // drop a filter whose type is gone from the new list
    bool found = false;
    for (const PadTarget &t : v) if (t.type == tgt_filter) { found = true; break; }
    if (!found) tgt_filter[0] = 0;
  }
  lv_obj_clean(tgt_list);  // also deletes the scroll-hint arrows (children of the list): make them again.
  add_scroll_hint(hint_tgt, tgt_list, 24);  // 11-22: they were left dangling -> crash on the TARGETS page
  tgt_sel_row = nullptr;
  bool sel_found = false;
  int n = 0;
  char b[40];
  for (const PadTarget &t : v) {
    if (tgt_filter[0] && t.type != tgt_filter) continue;
    if (n >= 120) break;
    lv_obj_t *row = lv_obj_create(tgt_list);
    lv_obj_remove_style_all(row);
    lv_obj_add_style(row, &st_box, 0);
    lv_obj_add_style(row, &st_btn_chk, LV_STATE_CHECKED);
    lv_obj_set_size(row, LV_PCT(100), 44);
    lv_obj_clear_flag(row, LV_OBJ_FLAG_SCROLLABLE);
    lv_obj_add_flag(row, LV_OBJ_FLAG_CLICKABLE);
    row_label(row, t.name.c_str(), &lv_font_montserrat_20, 6, 2, 272);
    row_label(row, t.type.c_str(), &lv_font_montserrat_14, 6, 25, 272);
    char alt[16], mag[16];
    if (t.alt <= -99) snprintf(alt, sizeof alt, "alt ?"); else snprintf(alt, sizeof alt, "alt %d", t.alt);
    if (t.mag >= 98.5f) mag[0] = 0; else snprintf(mag, sizeof mag, "mag %.1f", (double)t.mag);
    snprintf(b, sizeof b, "%s\n%s", alt, mag);
    row_label(row, b, &lv_font_montserrat_14, 284, 5, 82);
    lv_obj_add_event_cb(row, tgt_row_cb, LV_EVENT_CLICKED, (void *)(intptr_t)t.id);
    if (t.id == tgt_sel_id) {
      sel_found = true;
      tgt_sel_row = row;
      set_checked(row, true);
    }
    n++;
  }
  if (!sel_found) { tgt_sel_id = -1; tgt_sel_name[0] = 0; }
  tgt_shown = n;
  tgt_built_gen = app.status().targets_gen;
  tgt_dirty = false;
  set_main(b_tgt_filter, tgt_filter[0] ? tgt_filter : "ALL");
  lv_obj_scroll_to_y(tgt_list, 0, LV_ANIM_OFF);
}

void refresh_targets(const AppStatus &s) {
  if (tgt_dirty || s.targets_gen != tgt_built_gen) rebuild_targets();
  char b[24];
  if (!s.pad_host) set_text(l_tgt_status, "No laptop");
  else if (s.targets_loading) set_text(l_tgt_status, "Loading...");
  else {
    snprintf(b, sizeof b, "%d up", tgt_shown);
    set_text(l_tgt_status, b);
  }
  set_enabled(b_tgt_refresh, s.pad_host && !s.targets_loading);
  set_enabled(b_tgt_goto, s.pad_host && tgt_sel_id >= 0);
  set_text(l_tgt_msg, s.host_msg);
}

void setup_release_cb(lv_event_t *) {  // persist after the last +/- of a burst
  if (setup_dirty) { app.saveSettings(); setup_dirty = false; }
}
bool is_step_event(lv_event_code_t c) {  // tap, or auto-repeat while held
  return c == LV_EVENT_SHORT_CLICKED || c == LV_EVENT_LONG_PRESSED_REPEAT;
}
void over_cb(lv_event_t *e) {
  if (!is_step_event(lv_event_get_code(e))) return;
  const float v = app.settings().overshoot_um + 10 * (int)(intptr_t)lv_event_get_user_data(e);
  app.settings().overshoot_um = v < (float)cfg::OVERSHOOT_UM_MIN ? (float)cfg::OVERSHOOT_UM_MIN
                                : (v > (float)cfg::OVERSHOOT_UM_MAX ? (float)cfg::OVERSHOOT_UM_MAX : v);
  setup_dirty = true;
}
void cur_cb(lv_event_t *e) {
  if (!is_step_event(lv_event_get_code(e))) return;
  int v = (int)app.settings().run_ma + 25 * (int)(intptr_t)lv_event_get_user_data(e);
  v = v < (int)cfg::RUN_MA_MIN ? (int)cfg::RUN_MA_MIN : (v > (int)cfg::RUN_MA_MAX ? (int)cfg::RUN_MA_MAX : v);
  app.settings().run_ma = (uint16_t)v;
  setup_dirty = true;
}
void kstep_cb(lv_event_t *e) {  // pod knob FOCUS-mode step (saved by setKnobUm)
  if (lv_event_get_code(e) == LV_EVENT_CLICKED) app.setKnobUm((int)(intptr_t)lv_event_get_user_data(e));
}
// Geometry rows: user data = field * 2 + (dir > 0). Values are clamped here to the UI range; the sanitize in
// saveSettings() may clamp further (limit gaps), and the refresh re-reads the setting to show the result.
void geo_cb(lv_event_t *e) {
  if (!is_step_event(lv_event_get_code(e))) return;
  const int ud = (int)(intptr_t)lv_event_get_user_data(e);
  const int f = ud >> 1, dir = (ud & 1) ? 1 : -1;
  Settings &s = app.settings();
  auto stepf = [&](float &v, float step, float lo, float hi) {
    float n = (floorf(v / step + 0.5f) + (float)dir) * step;
    v = n < lo ? lo : (n > hi ? hi : n);
  };
  switch (f) {
    case 0: stepf(s.mm_per_turn, 0.001f, (float)cfg::MM_PER_TURN_MIN, (float)cfg::MM_PER_TURN_MAX); break;
    case 1: stepf(s.stop_bottom_mm, 0.05f, -5.0f, 5.0f); break;
    case 2: stepf(s.stop_top_mm, 0.05f, 0.0f, 30.0f); break;  // v2.7b top stop is 16.6
    case 3: stepf(s.soft_min_mm, 0.05f, -5.0f, 15.0f); break;
    case 4: stepf(s.soft_max_mm, 0.05f, -5.0f, 30.0f); break;  // sanitize clamps it under the top stop
    case 5: stepf(s.approach_mm, 0.05f, 0.0f, 2.0f); break;
    case 6: {
      const int v = (int)s.approach_ma + 25 * dir;
      const int hi = (int)s.run_ma < 100 ? 100 : (int)s.run_ma;
      s.approach_ma = (uint16_t)(v < 100 ? 100 : (v > hi ? hi : v));
      break;
    }
    case 7: {
      const int v = (int)s.stall_sg + dir;
      s.stall_sg = (uint8_t)(v < 0 ? 0 : (v > 255 ? 255 : v));
      break;
    }
    default: return;
  }
  geo_changed = true;
  setup_dirty = true;
}
void stall_chip_cb(lv_event_t *) { show_page(P_SETUP); }
void bright_cb(lv_event_t *e) {
  lv_obj_t *s = lv_event_get_target(e);
  if (lv_event_get_code(e) == LV_EVENT_VALUE_CHANGED) {
    char b[24];
    snprintf(b, sizeof b, "Brightness %d%%", (int)lv_slider_get_value(s));
    set_text(l_bright, b);
  } else if (lv_event_get_code(e) == LV_EVENT_RELEASED) {
    app.setBacklight((uint8_t)lv_slider_get_value(s));
  }
}
void lock_cb(lv_event_t *) { app.setTouchLock(!app.settings().touch_lock); }
void podled_cb(lv_event_t *) { app.setPodLed((uint8_t)((pod_led_level(app.settings()) + 1) % 3)); }  // off-dim-bright
void usb_cb(lv_event_t *) { app.setUsbMode(app.settings().usb_mode == USB_MOONLITE ? USB_LOGS : USB_MOONLITE); }
void padlink_cb(lv_event_t *) { app.setPadLink(!app.settings().pad_link); }
void show_confirm_cb(lv_event_t *) { set_hidden(ov_confirm, false); }
void autozero_cb(lv_event_t *) { app.autoZero(); }

// +/- row: label on the left, two 70x56 buttons on the right.
void pm_row(lv_obj_t *p, int y, lv_obj_t **label, lv_event_cb_t cb) {
  *label = make_label(p, "", &lv_font_montserrat_20, 0, y + 16);
  lv_obj_t *m = make_btn(p, 230, y, 70, 56, "-", nullptr, &lv_font_montserrat_28);
  lv_obj_t *pl = make_btn(p, 310, y, 70, 56, "+", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(m, cb, LV_EVENT_ALL, (void *)(intptr_t)-1);
  lv_obj_add_event_cb(pl, cb, LV_EVENT_ALL, (void *)(intptr_t)1);
  lv_obj_add_event_cb(m, setup_release_cb, LV_EVENT_RELEASED, nullptr);
  lv_obj_add_event_cb(pl, setup_release_cb, LV_EVENT_RELEASED, nullptr);
}

void geo_row(lv_obj_t *p, int y, int field) {
  lv_obj_t *l = make_label(p, "", &lv_font_montserrat_20, 0, y + 16);
  lv_obj_set_width(l, 224);
  lv_label_set_long_mode(l, LV_LABEL_LONG_DOT);
  l_geo[field] = l;
  lv_obj_t *m = make_btn(p, 230, y, 70, 56, "-", nullptr, &lv_font_montserrat_28);
  lv_obj_t *pl = make_btn(p, 310, y, 70, 56, "+", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(m, geo_cb, LV_EVENT_ALL, (void *)(intptr_t)(field * 2));
  lv_obj_add_event_cb(pl, geo_cb, LV_EVENT_ALL, (void *)(intptr_t)(field * 2 + 1));
  lv_obj_add_event_cb(m, setup_release_cb, LV_EVENT_RELEASED, nullptr);
  lv_obj_add_event_cb(pl, setup_release_cb, LV_EVENT_RELEASED, nullptr);
}

void build_setup(lv_obj_t *p) {
  // The Setup page scrolls vertically; rows are 56 px tall.
  lv_obj_add_flag(p, LV_OBJ_FLAG_SCROLLABLE);
  lv_obj_set_scroll_dir(p, LV_DIR_VER);
  lv_obj_add_style(p, &st_sb, LV_PART_SCROLLBAR);
  add_scroll_hint(hint_setup, p, -6);  // rows end at x 380; arrows and scrollbar use the 20 px gutter
  int y = 0;

  l_bright = make_label(p, "Brightness", &lv_font_montserrat_20, 0, y);
  sl_bright = lv_slider_create(p);
  lv_obj_set_pos(sl_bright, 12, y + 40);
  lv_obj_set_size(sl_bright, 352, 12);
  lv_slider_set_range(sl_bright, 2, 100);
  lv_obj_set_style_bg_color(sl_bright, DIM, LV_PART_MAIN);
  lv_obj_set_style_bg_opa(sl_bright, LV_OPA_COVER, LV_PART_MAIN);
  lv_obj_set_style_bg_color(sl_bright, RED, LV_PART_INDICATOR);
  lv_obj_set_style_bg_opa(sl_bright, LV_OPA_COVER, LV_PART_INDICATOR);
  lv_obj_add_style(sl_bright, &st_slider_knob, LV_PART_KNOB);
  lv_obj_add_event_cb(sl_bright, bright_cb, LV_EVENT_ALL, nullptr);
  y += 60;

  pm_row(p, y, &l_over, over_cb);
  y += 60;
  pm_row(p, y, &l_cur, cur_cb);
  y += 60;
  pm_row(p, y, &l_kstep, kstep_cb);
  y += 60;

  b_lock = make_btn(p, 0, y, 380, 56, "TOUCH LOCK: OFF", "hold the top bar 2 s to unlock");
  lv_obj_add_event_cb(b_lock, lock_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  b_podled = make_btn(p, 0, y, 380, 56, "POD LIGHTS: DIM", "tap: off / dim / bright");
  lv_obj_add_event_cb(b_podled, podled_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  b_usb = make_btn(p, 0, y, 380, 56, "USB: LOGS", "tap: logs / Moonlite (SharpCap over the cable)");
  lv_obj_add_event_cb(b_usb, usb_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  b_padlink = make_btn(p, 0, y, 380, 56, "PAD LINK: OFF", "Wi-Fi slews, targets, box AF (needs a laptop relay)");
  lv_obj_add_event_cb(b_padlink, padlink_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  lv_obj_t *rz = make_btn(p, 0, y, 380, 56, "RE-ZERO AT BOTTOM STOP", nullptr);
  lv_obj_add_event_cb(rz, show_confirm_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  lv_obj_t *az = make_btn(p, 0, y, 380, 56, "AUTO-ZERO", "hold 1 s: drives in to the stop");
  lv_obj_add_event_cb(az, autozero_cb, LV_EVENT_LONG_PRESSED, nullptr);
  y += 60;

  b_glove = make_btn(p, 0, y, 380, 56, "GLOVE MODE", "or hold the top bar 2 s");
  lv_obj_add_event_cb(b_glove, glove_on_cb, LV_EVENT_CLICKED, nullptr);
  y += 60;

  l_wifi = make_label(p, "", &lv_font_montserrat_14, 0, y);
  y += 40;
  char fw[40];
  snprintf(fw, sizeof fw, "Firmware %s", cfg::FW_VERSION);
  make_label(p, fw, &lv_font_montserrat_14, 0, y);
  y += 26;

  lv_obj_t *w = lv_label_create(p);  // fixed warning, inverted so it can't be missed
  lv_obj_add_style(w, &st_btn_chk, 0);
  lv_obj_set_style_pad_all(w, 6, 0);
  lv_obj_set_style_text_font(w, &lv_font_montserrat_14, 0);
  lv_obj_set_width(w, 380);
  lv_label_set_text(w, "Never plug/unplug the motor with the pack switched on");
  lv_obj_set_pos(w, 0, y);
  y += 50;

  make_label(p, "Geometry", &lv_font_montserrat_20, 0, y);
  y += 30;
  for (int f = 0; f < 8; f++) {
    geo_row(p, y, f);
    y += 60;
    if (f == 0) {
      make_label(p, "From teeth 1.056; measure a long move", &lv_font_montserrat_14, 0, y - 2);
      y += 22;
    } else if (f == 7) {
      make_label(p, "log only until bench data (D18)", &lv_font_montserrat_14, 0, y - 2);
      y += 22;
    }
  }
  l_geo_hint = lv_label_create(p);
  lv_obj_add_style(l_geo_hint, &st_btn_chk, 0);
  lv_obj_set_style_pad_all(l_geo_hint, 6, 0);
  lv_obj_set_style_text_font(l_geo_hint, &lv_font_montserrat_14, 0);
  lv_obj_set_width(l_geo_hint, 380);
  lv_label_set_text(l_geo_hint, "Re-zero at the bottom stop after changing mm/turn or the bottom stop");
  lv_obj_set_pos(l_geo_hint, 0, y);
  lv_obj_add_flag(l_geo_hint, LV_OBJ_FLAG_HIDDEN);
  y += 60;
  make_box(p, 0, y, 1, 4);  // bottom spacer so the last row can scroll clear
}

// ---------- overlays ----------
lv_obj_t *make_overlay(const char *text, lv_obj_t **label_out = nullptr) {
  lv_obj_t *o = lv_obj_create(lv_layer_top());
  lv_obj_remove_style_all(o);
  lv_obj_set_size(o, W, H);
  lv_obj_set_style_bg_color(o, BLACK, 0);
  lv_obj_set_style_bg_opa(o, LV_OPA_COVER, 0);
  lv_obj_set_style_text_color(o, RED, 0);
  lv_obj_clear_flag(o, LV_OBJ_FLAG_SCROLLABLE);
  lv_obj_add_flag(o, LV_OBJ_FLAG_CLICKABLE);  // swallow touches meant for the screens below
  lv_obj_add_flag(o, LV_OBJ_FLAG_HIDDEN);
  lv_obj_t *l = lv_label_create(o);
  lv_label_set_text(l, text);
  lv_obj_set_style_text_font(l, &lv_font_montserrat_28, 0);
  lv_obj_set_style_text_align(l, LV_TEXT_ALIGN_CENTER, 0);
  lv_obj_set_width(l, 440);
  lv_obj_align(l, LV_ALIGN_TOP_MID, 0, 16);
  if (label_out) *label_out = l;
  return o;
}
void boot_keep_cb(lv_event_t *) { app.bootKeep(); }
void boot_rezero_cb(lv_event_t *) { app.bootRezero(); }
void confirm_yes_cb(lv_event_t *) { set_hidden(ov_confirm, true); app.rezeroHere(); }
void confirm_no_cb(lv_event_t *) { set_hidden(ov_confirm, true); }

void build_overlays() {
  // Driver fault / not responding banner (not modal) under the status bar.
  banner = lv_obj_create(lv_layer_top());
  lv_obj_remove_style_all(banner);
  lv_obj_add_style(banner, &st_btn_chk, 0);
  lv_obj_set_pos(banner, 0, BAR_H);
  lv_obj_set_size(banner, W, 24);
  lv_obj_clear_flag(banner, (lv_obj_flag_t)(LV_OBJ_FLAG_CLICKABLE | LV_OBJ_FLAG_SCROLLABLE));
  lv_obj_add_flag(banner, LV_OBJ_FLAG_HIDDEN);
  l_banner = make_label(banner, "", &lv_font_montserrat_14, 6, 3);
  lv_obj_set_style_text_color(l_banner, BLACK, 0);

  // Toast for refused moves.
  toast = lv_obj_create(lv_layer_top());
  lv_obj_remove_style_all(toast);
  lv_obj_add_style(toast, &st_box, 0);
  lv_obj_set_size(toast, 380, 36);
  lv_obj_align(toast, LV_ALIGN_BOTTOM_MID, 0, -10);
  lv_obj_clear_flag(toast, (lv_obj_flag_t)(LV_OBJ_FLAG_CLICKABLE | LV_OBJ_FLAG_SCROLLABLE));
  lv_obj_add_flag(toast, LV_OBJ_FLAG_HIDDEN);
  l_toast = make_label(toast, "", &lv_font_montserrat_14, 0, 0);
  lv_obj_set_width(l_toast, 364);
  lv_obj_set_style_text_align(l_toast, LV_TEXT_ALIGN_CENTER, 0);
  lv_label_set_long_mode(l_toast, LV_LABEL_LONG_DOT);
  lv_obj_align(l_toast, LV_ALIGN_CENTER, 0, 0);

  // Re-zero confirmation (from Setup).
  ov_confirm = make_overlay("Re-zero here?");
  lv_obj_t *l = make_label(ov_confirm, "Turn the knob to the bottom stop first.\nThe motor is off.",
                           &lv_font_montserrat_20, 40, 80);
  lv_obj_set_style_text_align(l, LV_TEXT_ALIGN_CENTER, 0);
  lv_obj_set_width(l, 400);
  lv_obj_t *b = make_btn(ov_confirm, 40, 160, 190, 70, "RE-ZERO", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, confirm_yes_cb, LV_EVENT_CLICKED, nullptr);
  b = make_btn(ov_confirm, 250, 160, 190, 70, "CANCEL", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, confirm_no_cb, LV_EVENT_CLICKED, nullptr);

  // Goto-target confirmation (from Targets).
  ov_tgt = make_overlay("", &l_tgt_q);
  lv_obj_set_style_text_font(l_tgt_q, &lv_font_montserrat_20, 0);
  b = make_btn(ov_tgt, 40, 160, 190, 70, "GO", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, tgt_go_cb, LV_EVENT_CLICKED, nullptr);
  b = make_btn(ov_tgt, 250, 160, 190, 70, "CANCEL", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, tgt_cancel_cb, LV_EVENT_CLICKED, nullptr);

  // Boot prompt: stays until answered.
  ov_boot = make_overlay("", &l_boot);
  lv_obj_set_style_text_font(l_boot, &lv_font_montserrat_20, 0);
  b = make_btn(ov_boot, 20, 110, 215, 70, "AUTO-ZERO", "drives to the stop");
  lv_obj_add_event_cb(b, autozero_cb, LV_EVENT_CLICKED, nullptr);
  b = make_btn(ov_boot, 245, 110, 215, 70, "RE-ZERO", "knob at bottom stop");
  lv_obj_add_event_cb(b, boot_rezero_cb, LV_EVENT_CLICKED, nullptr);
  b = btn_boot_keep = make_btn(ov_boot, 20, 190, 440, 70, "KEEP", nullptr, &lv_font_montserrat_28);
  lv_obj_add_event_cb(b, boot_keep_cb, LV_EVENT_CLICKED, nullptr);

  // Battery cut-off: no buttons, no dismiss.
  ov_cut = make_overlay("BATTERY CUT-OFF\nSleeping in a few seconds.\nSwitch off and swap the pack.");
  lv_obj_align(lv_obj_get_child(ov_cut, 0), LV_ALIGN_CENTER, 0, 0);
}

// ---------- status bar ----------
void bar_cb(lv_event_t *e) {  // holding the bar for 2 s leaves touch lock, else toggles glove mode
  switch (lv_event_get_code(e)) {
    case LV_EVENT_PRESSED: unlock_t0 = millis(); unlock_armed = true; break;
    case LV_EVENT_PRESSING:
      if (unlock_armed && millis() - unlock_t0 >= UNLOCK_MS) {
        unlock_armed = false;
        if (app.settings().touch_lock) app.setTouchLock(false);  // locked: the hold unlocks
        else show_glove(!glove, 0);                               // otherwise it toggles glove mode
      }
      break;
    case LV_EVENT_RELEASED: case LV_EVENT_PRESS_LOST: unlock_armed = false; break;
    default: break;
  }
}

lv_obj_t *make_dot(lv_obj_t *p, int x) {
  lv_obj_t *d = lv_obj_create(p);
  lv_obj_remove_style_all(d);
  lv_obj_set_size(d, 10, 10);
  lv_obj_set_pos(d, x, 9);
  lv_obj_set_style_radius(d, LV_RADIUS_CIRCLE, 0);
  lv_obj_set_style_border_color(d, RED, 0);
  lv_obj_set_style_border_width(d, 1, 0);
  lv_obj_set_style_bg_opa(d, LV_OPA_COVER, 0);
  lv_obj_set_style_bg_color(d, BLACK, 0);
  lv_obj_clear_flag(d, LV_OBJ_FLAG_CLICKABLE);
  return d;
}

void build_bar() {
  bar = lv_obj_create(lv_scr_act());
  lv_obj_remove_style_all(bar);
  lv_obj_set_size(bar, W, BAR_H);
  lv_obj_set_pos(bar, 0, 0);
  lv_obj_set_style_border_color(bar, RED, 0);
  lv_obj_set_style_border_width(bar, 1, 0);
  lv_obj_set_style_border_side(bar, LV_BORDER_SIDE_BOTTOM, 0);
  lv_obj_set_style_text_color(bar, RED, 0);
  lv_obj_set_style_text_font(bar, &lv_font_montserrat_14, 0);
  lv_obj_clear_flag(bar, LV_OBJ_FLAG_SCROLLABLE);
  lv_obj_add_flag(bar, LV_OBJ_FLAG_CLICKABLE);
  lv_obj_add_event_cb(bar, bar_cb, LV_EVENT_ALL, nullptr);

  l_state = make_label(bar, "IDLE", &lv_font_montserrat_14, 6, 6);
  c_unset = lv_label_create(bar);
  lv_obj_add_style(c_unset, &st_box, 0);
  lv_obj_set_style_text_font(c_unset, &lv_font_montserrat_14, 0);
  lv_obj_set_style_pad_hor(c_unset, 4, 0);
  lv_label_set_text(c_unset, "UNSETTLED");
  lv_obj_set_pos(c_unset, 122, 3);
  lv_obj_add_flag(c_unset, LV_OBJ_FLAG_HIDDEN);
  c_slow = lv_label_create(bar);
  lv_obj_add_style(c_slow, &st_box, 0);
  lv_obj_set_style_text_font(c_slow, &lv_font_montserrat_14, 0);
  lv_obj_set_style_pad_hor(c_slow, 4, 0);
  lv_label_set_text(c_slow, "SLOW");
  lv_obj_set_pos(c_slow, 122, 3);
  lv_obj_add_flag(c_slow, LV_OBJ_FLAG_HIDDEN);
  l_lock = make_label(bar, LV_SYMBOL_EYE_CLOSE, &lv_font_montserrat_14, 204, 6);
  lv_obj_add_flag(l_lock, LV_OBJ_FLAG_HIDDEN);

  dot_link = make_dot(bar, 228);
  dot_pad = make_dot(bar, 242);
  // Design label is "WI-FI · ASCOM"; U+00B7 is missing from the fonts, so a bullet is used.
  l_link = make_label(bar, "WI-FI " BULLET " ASCOM", &lv_font_montserrat_14, 258, 6);
  l_temp = make_label(bar, "--.-" DEGC, &lv_font_montserrat_14, 374, 6);  // board die sensor (AppStatus::temp_c)
  l_batt = make_label(bar, "--", &lv_font_montserrat_14, 420, 6);
  lv_obj_set_width(l_batt, 56);
  lv_obj_set_style_text_align(l_batt, LV_TEXT_ALIGN_RIGHT, 0);

  c_stall = lv_label_create(bar);  // last child = on top; covers the middle of the bar
  lv_obj_add_style(c_stall, &st_btn_chk, 0);
  lv_obj_set_style_text_font(c_stall, &lv_font_montserrat_14, 0);
  lv_obj_set_style_pad_hor(c_stall, 6, 0);
  lv_obj_set_style_pad_ver(c_stall, 2, 0);
  lv_label_set_text(c_stall, "RE-ZERO");
  // 11-22: short, in the chip slot left of the link dots (the long "POSITION LOST - re-zero" covered the
  // dots and WI-FI / ASCOM). Tap: Setup page (RE-ZERO / AUTO-ZERO).
  lv_obj_set_pos(c_stall, 122, 3);
  lv_obj_add_flag(c_stall, LV_OBJ_FLAG_CLICKABLE);
  lv_obj_add_event_cb(c_stall, stall_chip_cb, LV_EVENT_CLICKED, nullptr);
  lv_obj_add_flag(c_stall, LV_OBJ_FLAG_HIDDEN);
}

// ---------- button pod: hand-control screen + knob menu (docs/design/button_pod.md) ----------
// Any pod key or knob detent shows the hand-control screen: what is held, what the mount / focuser is doing, what
// the knob is set to. It goes back after HAND_MS without pod input (or on a tap). Holding the knob push opens the
// knob menu: turn = move the highlight, click = select (edit a value / arm an action), click again = deselect
// (done / do it), turn while armed = cancel. Hold again, EXIT, a tap or MENU_MS idle closes it.
constexpr uint32_t HAND_MS = 10000, MENU_MS = 30000;  // STANDIN(D28)
lv_obj_t *g_hand, *hb_dir[4], *hb_stop, *hl_slew, *hl_pos, *hb_in, *hb_out, *hl_step, *hb_knob, *hl_foot;
lv_obj_t *g_menu, *ml_head, *m_list;
bool hand = false, menu = false;
uint32_t hand_until = 0, menu_until = 0;

enum MenuItem { M_AF, M_BAH, M_GO_CAM, M_GO_VIS, M_GO_LG, M_SAVE_LG, M_KNOB, M_KSTEP, M_STEP, M_LIGHTS, M_BRIGHT,
                M_LOCK, M_EXIT, M_N };
const char *const M_TITLE[M_N] = {"Autofocus",       "Bahtinov focus", "Go to Camera", "Go to Visual",
                                  "Go to Last Good", "Save Last Good", "Knob mode",    "Knob focus step",
                                  "Focus step",      "Pod lights",     "Brightness",   "Touch lock",
                                  "Exit menu"};
lv_obj_t *m_row[M_N];
int m_sel = 0;
enum MenuMode { MM_BROWSE, MM_EDIT, MM_ARMED };
MenuMode m_mode = MM_BROWSE;
bool m_bright_dirty = false;

bool menu_is_value(int i) { return i >= M_KNOB && i <= M_LOCK; }

void show_toast(const char *t, uint32_t now, uint32_t ms = 2000) {
  set_text(l_toast, t);
  set_hidden(toast, false);
  toast_until = now + ms;
}

void hand_show(bool on) {
  hand = on;
  set_hidden(g_hand, !on);
}
void menu_show(bool on) {
  if (!on && m_bright_dirty) { app.saveSettings(); m_bright_dirty = false; }  // brightness edits save once
  menu = on;
  m_mode = MM_BROWSE;
  app.setPodMenu(on);
  set_hidden(g_menu, !on);
  if (on) hand_show(false);
}
void hand_tap_cb(lv_event_t *) { hand_show(false); }
void menu_tap_cb(lv_event_t *) { menu_show(false); }

lv_obj_t *pod_box() {  // like the glove pages: covers nav + pages, status bar stays visible
  lv_obj_t *g = make_box(lv_scr_act(), 0, BAR_H, W, H - BAR_H);
  lv_obj_set_style_bg_color(g, BLACK, 0);
  lv_obj_set_style_bg_opa(g, LV_OPA_COVER, 0);
  lv_obj_add_flag(g, LV_OBJ_FLAG_CLICKABLE);
  lv_obj_add_flag(g, LV_OBJ_FLAG_HIDDEN);
  return g;
}
lv_obj_t *indicator(lv_obj_t *p, int x, int y, int w, int h, const char *t, const lv_font_t *f) {
  lv_obj_t *b = make_btn(p, x, y, w, h, t, nullptr, f);
  lv_obj_clear_flag(b, LV_OBJ_FLAG_CLICKABLE);  // display only: a tap goes to the screen (close)
  return b;
}

void build_pod_screens() {
  g_hand = pod_box();
  lv_obj_add_event_cb(g_hand, hand_tap_cb, LV_EVENT_CLICKED, nullptr);
  // Left: the slew cross with STOP in the middle; a key lights while held.
  hb_dir[0] = indicator(g_hand, 84, 6, 72, 54, "N", &lv_font_montserrat_28);
  hb_dir[2] = indicator(g_hand, 8, 64, 72, 54, "W", &lv_font_montserrat_28);
  hb_stop = indicator(g_hand, 84, 64, 72, 54, "STOP", &lv_font_montserrat_20);
  hb_dir[3] = indicator(g_hand, 160, 64, 72, 54, "E", &lv_font_montserrat_28);
  hb_dir[1] = indicator(g_hand, 84, 122, 72, 54, "S", &lv_font_montserrat_28);
  hl_slew = make_label(g_hand, "", &lv_font_montserrat_20, 8, 184);
  lv_obj_set_width(hl_slew, 228);
  lv_label_set_long_mode(hl_slew, LV_LABEL_LONG_DOT);
  // Right: focus position, IN / OUT, step, knob.
  hl_pos = make_label(g_hand, "", &lv_font_montserrat_48, 244, 0);
  make_label(g_hand, "mm", &lv_font_montserrat_20, 440, 24);
  hb_in = indicator(g_hand, 244, 58, 110, 48, "IN", &lv_font_montserrat_28);
  hb_out = indicator(g_hand, 362, 58, 110, 48, "OUT", &lv_font_montserrat_28);
  hl_step = make_label(g_hand, "", &lv_font_montserrat_20, 244, 112);
  hb_knob = make_btn(g_hand, 244, 140, 228, 64, "", "push: switch  hold: menu", &lv_font_montserrat_20);
  lv_obj_clear_flag(hb_knob, LV_OBJ_FLAG_CLICKABLE);
  hl_foot = make_label(g_hand, "", &lv_font_montserrat_14, 8, 216);
  lv_obj_set_width(hl_foot, 464);
  lv_label_set_long_mode(hl_foot, LV_LABEL_LONG_DOT);

  g_menu = pod_box();
  lv_obj_add_event_cb(g_menu, menu_tap_cb, LV_EVENT_CLICKED, nullptr);
  ml_head = make_label(g_menu, "", &lv_font_montserrat_14, 8, 4);
  lv_obj_set_width(ml_head, 464);
  m_list = make_box(g_menu, 0, 24, W, H - BAR_H - 24);
  lv_obj_add_flag(m_list, LV_OBJ_FLAG_SCROLLABLE);
  lv_obj_set_scroll_dir(m_list, LV_DIR_VER);
  lv_obj_clear_flag(m_list, LV_OBJ_FLAG_CLICKABLE);  // taps fall through to g_menu (close)
  lv_obj_add_style(m_list, &st_sb, LV_PART_SCROLLBAR);
  for (int i = 0; i < M_N; i++) {
    lv_obj_t *r = make_btn(m_list, 4, i * 44, 460, 40, M_TITLE[i], "", &lv_font_montserrat_20);
    lv_obj_clear_flag(r, LV_OBJ_FLAG_CLICKABLE);
    lv_obj_align(lv_obj_get_child(r, 0), LV_ALIGN_LEFT_MID, 12, 0);
    lv_obj_t *v = lv_obj_get_child(r, 1);
    lv_obj_set_style_text_font(v, &lv_font_montserrat_20, 0);
    lv_obj_clear_flag(v, LV_OBJ_FLAG_HIDDEN);
    m_row[i] = r;
  }
}

void set_value(lv_obj_t *row, const char *t) {  // right-aligned value on a menu row
  lv_obj_t *v = lv_obj_get_child(row, 1);
  set_text(v, t);
  lv_obj_align(v, LV_ALIGN_RIGHT_MID, -12, 0);
}

Preset menu_preset(int i) { return i == M_GO_CAM ? Preset::Camera : i == M_GO_VIS ? Preset::Visual : Preset::LastGood; }

void menu_value_text(int i, const AppStatus &s, char *b, size_t n) {
  Settings &cs = app.settings();
  static const char *const LV[3] = {"OFF", "DIM", "BRIGHT"};
  switch (i) {
    case M_AF: case M_BAH: snprintf(b, n, "%s", !s.pad_link ? "pad link off" : s.pad_host ? "via SharpCap" : "no laptop"); break;
    case M_GO_CAM: case M_GO_VIS: case M_GO_LG:
      if (app.presetSet(menu_preset(i))) snprintf(b, n, "%.3f mm", app.presetMm(menu_preset(i)));
      else snprintf(b, n, "not set");
      break;
    case M_SAVE_LG: snprintf(b, n, "here: %.3f mm", s.pos_mm); break;
    case M_KNOB: snprintf(b, n, "%s", cs.knob_drive ? "FOCUS" : "RATE / STEP"); break;
    case M_KSTEP: snprintf(b, n, "%u um", (unsigned)knob_focus_um(cs)); break;
    case M_STEP: snprintf(b, n, "%g um", app.jogStepUm()); break;
    case M_LIGHTS: snprintf(b, n, "%s", LV[pod_led_level(cs)]); break;
    case M_BRIGHT: snprintf(b, n, "%d%%", (int)cs.backlight_pct); break;
    case M_LOCK: snprintf(b, n, "%s", cs.touch_lock ? "ON" : "OFF"); break;
    default: b[0] = 0; break;
  }
}

// One knob detent while editing a value.
void menu_edit(int i, int d) {
  Settings &cs = app.settings();
  switch (i) {
    case M_KNOB: app.setKnobDrive(d > 0); break;  // turn + = FOCUS, - = RATE / STEP
    case M_KSTEP: app.setKnobUm(d); break;
    case M_STEP: app.setJogIndex((int)cs.jog_index + d); break;
    case M_LIGHTS: app.setPodLed((uint8_t)constrain((int)pod_led_level(cs) + d, 0, 2)); break;
    case M_BRIGHT:  // live; saved when deselected / menu closed (no flash write per click)
      cs.backlight_pct = (uint8_t)constrain((int)cs.backlight_pct + 5 * d, 2, 100);
      backlight_set(cs.backlight_pct);
      m_bright_dirty = true;
      break;
    case M_LOCK: if ((d > 0) != cs.touch_lock) app.setTouchLock(d > 0); break;
    default: break;
  }
}

// An armed action, confirmed by the second click.
void menu_do(int i, uint32_t now) {
  const AppStatus &s = app.status();
  switch (i) {
    case M_AF: case M_BAH:
      if (!s.pad_link) { show_toast("Pad link off: start autofocus in SharpCap", now); return; }
      if (!s.pad_host) { show_toast("No laptop link: autofocus runs in SharpCap", now); return; }
      app.requestAutofocus(i == M_BAH);
      show_toast(i == M_BAH ? "Bahtinov focus sent to SharpCap" : "Autofocus sent to SharpCap", now);
      return;
    case M_GO_CAM: case M_GO_VIS: case M_GO_LG:
      if (!app.presetSet(menu_preset(i))) { show_toast("That position isn't set", now); return; }
      app.gotoPreset(menu_preset(i), Source::Pod);  // a refusal shows as its own toast
      return;
    case M_SAVE_LG:
      app.storePreset(Preset::LastGood);
      show_toast("Last Good saved", now);
      return;
    default: return;
  }
}

void menu_event(char e, uint32_t now) {
  if (e == 'L') { menu_show(!menu); return; }
  if (!menu) return;  // a click / turn queued just as the menu closed
  menu_until = now + MENU_MS;
  const int d = e == '+' ? 1 : e == '-' ? -1 : 0;
  switch (m_mode) {
    case MM_BROWSE:
      if (d) {
        m_sel = constrain(m_sel + d, 0, M_N - 1);
        lv_obj_scroll_to_view(m_row[m_sel], LV_ANIM_OFF);
      } else if (m_sel == M_EXIT) {
        menu_show(false);
      } else {
        m_mode = menu_is_value(m_sel) ? MM_EDIT : MM_ARMED;
      }
      break;
    case MM_EDIT:
      if (d) {
        menu_edit(m_sel, d);
      } else {
        m_mode = MM_BROWSE;
        if (m_bright_dirty) { app.saveSettings(); m_bright_dirty = false; }
      }
      break;
    case MM_ARMED:
      if (!d) menu_do(m_sel, now);
      m_mode = MM_BROWSE;  // done, or a turn cancels
      break;
  }
}

void refresh_menu(const AppStatus &s) {
  char b[48], v[32];
  static const char *const HEAD[3] = {"TURN: move   CLICK: select   HOLD: close", "TURN: change   CLICK: done",
                                      "CLICK: do it   TURN: cancel"};
  set_text(ml_head, HEAD[m_mode]);
  for (int i = 0; i < M_N; i++) {
    set_checked(m_row[i], i == m_sel);
    if (i == m_sel && m_mode == MM_ARMED) {
      set_value(m_row[i], "click = GO");
    } else if (i == m_sel && m_mode == MM_EDIT) {
      menu_value_text(i, s, v, sizeof v);
      snprintf(b, sizeof b, LV_SYMBOL_LEFT " %s " LV_SYMBOL_RIGHT, v);
      set_value(m_row[i], b);
    } else {
      menu_value_text(i, s, b, sizeof b);
      set_value(m_row[i], b);
    }
  }
}

void refresh_hand(const AppStatus &s) {
  char b[64];
  static const uint8_t DK[4] = {pod::N, pod::S, pod::W, pod::E};
  static const char DC[4] = {'N', 'S', 'W', 'E'};
  for (int i = 0; i < 4; i++) set_checked(hb_dir[i], (s.pod_keys & pod::pmask(DK[i])) || s.pod_slew == DC[i]);
  set_checked(hb_stop, s.pod_keys & pod::pmask(pod::STOP));
  if (s.pod_slew) snprintf(b, sizeof b, "SLEWING %c", s.pod_slew);
  else if (!s.pad_link) snprintf(b, sizeof b, "Slews off (pad link)");
  else if (!s.pad_host) snprintf(b, sizeof b, "No laptop: no slews");
  else if (s.pad_rate > 0) snprintf(b, sizeof b, "Mount rate %d", s.pad_rate);
  else snprintf(b, sizeof b, "Mount ready");
  set_text(hl_slew, b);
  if (s.stall) snprintf(b, sizeof b, "STALL");
  else snprintf(b, sizeof b, "%.3f", s.pos_mm);
  set_text(hl_pos, b);
  set_checked(hb_in, s.pod_keys & pod::pmask(pod::IN));
  set_checked(hb_out, s.pod_keys & pod::pmask(pod::OUT));
  snprintf(b, sizeof b, "Step %g um%s", app.jogStepUm(), s.moving ? "   MOVING" : "");
  set_text(hl_step, b);
  const bool drive = app.settings().knob_drive != 0;
  if (drive) snprintf(b, sizeof b, "KNOB: FOCUS %u um", (unsigned)knob_focus_um(app.settings()));
  else if (s.pod_knob_focus) snprintf(b, sizeof b, "KNOB: STEP %g um", app.jogStepUm());
  else if (s.pad_rate > 0) snprintf(b, sizeof b, "KNOB: RATE %d", s.pad_rate);
  else snprintf(b, sizeof b, "KNOB: MOUNT RATE");
  set_main(hb_knob, b);
  set_sub(hb_knob, drive ? "turn: focus  hold: menu" : "push: switch  hold: menu");
  set_checked(hb_knob, s.pod_keys & pod::pmask(pod::PUSH));
  if (s.pod_stuck) snprintf(b, sizeof b, "POD KEY STUCK - release it   |   tap to close");
  else if (s.remote_lock) snprintf(b, sizeof b, "SharpCap is moving the focuser   |   tap to close");
  else snprintf(b, sizeof b, "%s   |   tap to close",
                !s.pad_link ? "Pad link off" : s.pad_host ? "Laptop linked" : "No laptop link");
  set_text(hl_foot, b);
}

// Called every refresh: knob menu events, the show / hide timers.
void pod_ui_tick(const AppStatus &s, uint32_t now) {
  for (char e; (e = app.podMenuPop()) != 0;) menu_event(e, now);
  static uint32_t act_seen = 0;
  if (s.pod_act != act_seen) {
    act_seen = s.pod_act;
    if (menu) {
      menu_until = now + MENU_MS;
    } else {
      hand_show(true);
      hand_until = now + HAND_MS;
    }
  }
  if (hand && (s.pod_keys || s.pod_slew)) hand_until = now + HAND_MS;  // a held key / running slew keeps it up
  if (!s.pod) {  // pod gone: nothing to show
    if (menu) menu_show(false);
    if (hand) hand_show(false);
  }
  if (menu && (int32_t)(now - menu_until) >= 0) menu_show(false);
  if (hand && (int32_t)(now - hand_until) >= 0) hand_show(false);
  if (menu) refresh_menu(s);
  else if (hand) refresh_hand(s);
}

// ---------- navigation ----------
void show_page(int i) {
  cur_page = i;
  for (int k = 0; k < P_COUNT; k++) {
    set_hidden(page[k], k != i);
    set_checked(nav_btn[k], k == i);
  }
  if (i == P_TARGETS && app.status().pad_host && app.targets().empty() && !app.status().targets_loading)
    app.requestTargets();
}
void nav_cb(lv_event_t *e) { show_page((int)(intptr_t)lv_event_get_user_data(e)); }

void build_screen() {
  lv_obj_t *scr = lv_scr_act();
  lv_obj_set_style_bg_color(scr, BLACK, 0);
  lv_obj_set_style_bg_opa(scr, LV_OPA_COVER, 0);
  lv_obj_set_style_text_color(scr, RED, 0);
  lv_obj_set_style_text_font(scr, &lv_font_montserrat_20, 0);
  lv_obj_clear_flag(scr, LV_OBJ_FLAG_SCROLLABLE);
  build_bar();

  static const char *nav[P_COUNT] = {"FOCUS", "ACTIONS", "PAD", "TARGETS", "SETUP"};
  for (int i = 0; i < P_COUNT; i++) {
    nav_btn[i] = make_btn(scr, 0, BAR_H + i * 49, NAV_W, 48, nav[i], nullptr, &lv_font_montserrat_14);
    lv_obj_add_event_cb(nav_btn[i], nav_cb, LV_EVENT_CLICKED, (void *)(intptr_t)i);
    page[i] = make_box(scr, PX, PY, PW, PH);
  }
  build_focus(page[P_FOCUS]);
  build_actions(page[P_ACTIONS]);
  build_pad(page[P_PAD]);
  build_targets(page[P_TARGETS]);
  build_setup(page[P_SETUP]);
  build_glove();  // after the pages so it draws over them; overlays stay above (top layer)
  build_pod_screens();  // over glove mode too
  build_overlays();
  show_page(P_FOCUS);
}

// ---------- refresh from app.status() ----------
const char *state_text(const AppStatus &s) {
  if (s.batt == BattState::Cutoff || (s.inhibits & INH_BATTERY)) return "LOCKED " BULLET " BATT";
  if (s.inhibits & INH_BOOT) return "LOCKED " BULLET " ZERO?";
  if (s.inhibits & INH_NO_DRIVER) return "LOCKED " BULLET " DRIVER";
  if (s.inhibits & INH_DRIVER_FAULT) return "LOCKED " BULLET " FAULT";
  if (s.inhibits & INH_TOUCH_LOCK) return "LOCKED " BULLET " TOUCH";
  if (s.autozero) return "AUTO-ZERO";
  if (s.settling) return "SETTLING";
  if (s.moving) return "MOVING";
  return "IDLE";
}

void sub_for(lv_obj_t *b, Preset p) {
  char t[24];
  if (app.presetSet(p)) snprintf(t, sizeof t, "%.3f mm", app.presetMm(p));
  else snprintf(t, sizeof t, "not set");
  set_sub(b, t);
}

void refresh_pad(const AppStatus &s) {
  char b[64];
  if (!s.pad_link) pad_focus_mode = true;  // laptop-only: the pad page is a focus pad
  set_hidden(b_pad_mode, !s.pad_link);
  set_main(b_pad_mode, pad_focus_mode ? "FOCUS" : "ALT-AZ");
  set_hidden(b_rate_m, pad_focus_mode);
  set_hidden(b_rate_p, pad_focus_mode);
  if (pad_focus_mode) {
    static const char *fs[4] = {"OUT", "IN", "FINER", "COARSER"};
    for (int i = 0; i < 4; i++) {
      set_sub(b_pad[i], fs[i]);
      set_enabled(b_pad[i], true);
    }
    snprintf(b, sizeof b, "%.3f mm", s.pos_mm);
    set_text(l_pad_info, b);
    snprintf(b, sizeof b, "Step %.0f um", app.jogStepUm());
    set_text(l_pad_bottom, b);
    set_text(l_pad_bottom2, "UP/DOWN: hold to drive. OUT ends inward.");
  } else {
    static const char *dn[4] = {"N", "S", "W", "E"};
    for (int i = 0; i < 4; i++) {
      set_sub(b_pad[i], dn[i]);
      set_enabled(b_pad[i], s.pad_host);  // whole grid off without the laptop
    }
    set_enabled(b_rate_m, s.pad_host);
    set_enabled(b_rate_p, s.pad_host);
    if (s.pad_rate > 0) snprintf(b, sizeof b, "RATE %d", s.pad_rate);
    else snprintf(b, sizeof b, "RATE -");
    set_text(l_pad_info, b);
    set_text(l_pad_bottom, s.pad_host ? (s.mount_ok ? "Mount OK" : "Mount not ready") : "No laptop");
    set_text(l_pad_bottom2, s.host_msg);
  }
}

void refresh(uint32_t now) {
  const AppStatus &s = app.status();
  Settings &cs = app.settings();
  char b[80];

  // status bar
  set_text(l_state, state_text(s));
  const bool zero_chip = s.stall || s.pos_suspect;  // takes the chip slot: the other chips wait
  set_hidden(c_unset, !s.unsettled || zero_chip);
  set_hidden(c_slow, !s.approach || zero_chip);
  lv_obj_set_x(c_unset, s.approach ? 170 : 122);
  set_hidden(c_stall, !zero_chip);
  set_text(c_stall, s.stall ? "STALL" : "RE-ZERO");  // <= ~80 px: must end before the lock icon (204)
  set_hidden(l_lock, !cs.touch_lock);
  lv_obj_set_style_bg_color(dot_link, (s.alpaca_connected || s.wifi_clients > 0 || s.usb_host) ? RED : BLACK, 0);
  lv_obj_set_style_bg_color(dot_pad, s.pad_host ? RED : BLACK, 0);
  set_hidden(dot_pad, !s.pad_link);
  // Laptop-only setup (pad link off): hide everything that needs the Wi-Fi pad link. The code stays.
  set_hidden(nav_btn[P_TARGETS], !s.pad_link);
  {  // SETUP moves up into the TARGETS slot (set only on change: a set re-lays out the object)
    const int y = BAR_H + (s.pad_link ? P_SETUP : P_SETUP - 1) * 49;
    if (lv_obj_get_y(nav_btn[P_SETUP]) != y) lv_obj_set_y(nav_btn[P_SETUP], y);
  }
  set_hidden(gb_gpad, !s.pad_link);
  set_hidden(b_af, !s.pad_link);
  set_hidden(b_bah, !s.pad_link);
  set_hidden(l_af_note, !s.pad_link);
  if (!s.pad_link && cur_page == P_TARGETS) show_page(P_FOCUS);
  if (!s.pad_link && glove && glove_page == 1) show_glove(true, 0);
  if (s.batt == BattState::Absent || s.batt_pct < 0) snprintf(b, sizeof b, "--");
  else snprintf(b, sizeof b, "%.1f V %d%%", (double)s.batt_v, s.batt_pct);
  set_text(l_batt, b);
  set_hidden(l_batt, s.batt == BattState::Warn && ((now / 500) & 1));  // blink on warning
  if (std::isnan(s.temp_c)) snprintf(b, sizeof b, "--.-" DEGC);
  else snprintf(b, sizeof b, "%.1f" DEGC, (double)s.temp_c);
  set_text(l_temp, b);

  pod_ui_tick(s, now);

  // active page only (glove mode covers the pages)
  if (glove) refresh_glove(s);
  else switch (cur_page) {
    case P_FOCUS:
      snprintf(b, sizeof b, "%.3f", s.pos_mm);
      set_text(l_pos, b);
      snprintf(b, sizeof b, "mm\n%ld usteps", (long)s.pos_us);
      set_text(l_usteps, b);
      set_hidden(l_stall_warn, !s.stall);
      set_hidden(l_pos, s.stall);
      set_hidden(l_usteps, s.stall);
      for (int i = 0; i < 3; i++) set_checked(b_step[i], (int)cs.jog_index == i);
      sub_for(b_cam, Preset::Camera);
      sub_for(b_vis, Preset::Visual);
      break;
    case P_ACTIONS:
      set_enabled(b_af, s.pad_host);
      set_enabled(b_bah, s.pad_host);
      set_sub(b_af, s.pad_host ? "via SharpCap" : "No laptop");
      set_sub(b_bah, s.pad_host ? "via SharpCap" : "No laptop");
      sub_for(b_go_lg, Preset::LastGood);
      sub_for(b_go_cam, Preset::Camera);
      sub_for(b_go_vis, Preset::Visual);
      set_checked(b_settle, s.unsettled);
      break;
    case P_PAD:
      refresh_pad(s);
      break;
    case P_TARGETS:
      refresh_targets(s);
      refresh_scroll_hint(hint_tgt);
      break;
    case P_SETUP:
      snprintf(b, sizeof b, "Overshoot %d um", (int)(cs.overshoot_um + 0.5f));
      set_text(l_over, b);
      snprintf(b, sizeof b, "Run current %u mA", (unsigned)cs.run_ma);
      set_text(l_cur, b);
      snprintf(b, sizeof b, "Pod knob focus %u um", (unsigned)knob_focus_um(cs));
      set_text(l_kstep, b);
      snprintf(b, sizeof b, "mm/turn %.3f", (double)cs.mm_per_turn);
      set_text(l_geo[0], b);
      snprintf(b, sizeof b, "Bottom stop %.2f", (double)cs.stop_bottom_mm);
      set_text(l_geo[1], b);
      snprintf(b, sizeof b, "Top stop %.2f", (double)cs.stop_top_mm);
      set_text(l_geo[2], b);
      snprintf(b, sizeof b, "Soft min %.2f", (double)cs.soft_min_mm);
      set_text(l_geo[3], b);
      snprintf(b, sizeof b, "Soft max %.2f", (double)cs.soft_max_mm);
      set_text(l_geo[4], b);
      if (cs.approach_mm <= 0.001f) snprintf(b, sizeof b, "Approach off");
      else snprintf(b, sizeof b, "Approach %.2f mm", (double)cs.approach_mm);
      set_text(l_geo[5], b);
      snprintf(b, sizeof b, "Appr. current %u mA", (unsigned)cs.approach_ma);
      set_text(l_geo[6], b);
      if (cs.stall_sg == 0) snprintf(b, sizeof b, "StallGuard off");
      else snprintf(b, sizeof b, "StallGuard %u", (unsigned)cs.stall_sg);
      set_text(l_geo[7], b);
      set_hidden(l_geo_hint, !geo_changed);
      refresh_scroll_hint(hint_setup);
      set_main(b_lock, cs.touch_lock ? "TOUCH LOCK: ON" : "TOUCH LOCK: OFF");
      set_checked(b_lock, cs.touch_lock);
      {
        static const char *const lv[3] = {"POD LIGHTS: OFF", "POD LIGHTS: DIM", "POD LIGHTS: BRIGHT"};
        set_main(b_podled, lv[pod_led_level(cs)]);
      }
      set_main(b_usb, cs.usb_mode == USB_MOONLITE ? "USB: MOONLITE" : "USB: LOGS");
      set_checked(b_usb, cs.usb_mode == USB_MOONLITE);
      set_main(b_padlink, cs.pad_link ? "PAD LINK: ON" : "PAD LINK: OFF");
      set_checked(b_padlink, cs.pad_link != 0);
      snprintf(b, sizeof b, "Wi-Fi: %s\nIP: %s", cs.ap_ssid, s.ip[0] ? s.ip : "--");
      set_text(l_wifi, b);
      if (!lv_obj_has_state(sl_bright, LV_STATE_PRESSED)) {  // don't fight the finger
        if (lv_slider_get_value(sl_bright) != (int)cs.backlight_pct)
          lv_slider_set_value(sl_bright, cs.backlight_pct, LV_ANIM_OFF);
        snprintf(b, sizeof b, "Brightness %d%%", (int)cs.backlight_pct);
        set_text(l_bright, b);
      }
      break;
  }

  // overlays
  if (s.boot_prompt) {
    if (s.pos_suspect)
      snprintf(b, sizeof b, "Last session stopped mid-move\n(%.3f mm is not reliable).\nTurn the knob to the bottom stop.", s.pos_mm);
    else
      snprintf(b, sizeof b, "Position from last session:\n%.3f mm.\nWas the hand knob used?", s.pos_mm);
    set_text(l_boot, b);
    set_hidden(btn_boot_keep, s.pos_suspect);
  }
  set_hidden(ov_boot, !s.boot_prompt);
  set_hidden(ov_cut, s.batt != BattState::Cutoff);
  const bool fault = s.fault && s.fault[0];
  set_hidden(banner, !(fault || !s.driver_ok || s.pod_stuck));
  if (fault) snprintf(b, sizeof b, "DRIVER FAULT: %s", s.fault);
  else if (!s.driver_ok) snprintf(b, sizeof b, "DRIVER NOT RESPONDING");
  else snprintf(b, sizeof b, "POD KEY STUCK - its action was stopped; release it");
  set_text(l_banner, b);

  // Button pod: say when it comes and goes, and what the knob just set.
  static bool pod_seen = false;
  static uint32_t pod_gen_seen = 0;
  const char *pod_msg = nullptr;
  if (s.pod != pod_seen) {
    pod_seen = s.pod;
    pod_msg = s.pod ? "Button pod connected" : "Button pod disconnected";
  } else if (s.pod_gen != pod_gen_seen && !hand && !menu) {  // the hand screen already shows it
    if (s.pod_knob_focus) snprintf(b, sizeof b, "Knob: focus step %g um", app.jogStepUm());
    else if (s.pad_rate > 0) snprintf(b, sizeof b, "Knob: mount rate %d", s.pad_rate);
    else snprintf(b, sizeof b, "Knob: mount rate");
    pod_msg = b;
  }
  pod_gen_seen = s.pod_gen;
  // The host answers "RATE n" a moment after the knob's rate+/-: refresh the knob toast when it arrives.
  static int rate_seen = 0;
  if (!pod_msg && s.pad_rate != rate_seen && toast_until && !s.pod_knob_focus && s.pad_rate > 0) {
    snprintf(b, sizeof b, "Knob: mount rate %d", s.pad_rate);
    pod_msg = b;
  }
  rate_seen = s.pad_rate;
  if (pod_msg) {
    set_text(l_toast, pod_msg);
    set_hidden(toast, false);
    toast_until = now + 1500;
  }

  if (strcmp(last_refusal, s.last_refusal) != 0) {  // show each new refusal for 2 s
    strncpy(last_refusal, s.last_refusal, sizeof last_refusal - 1);
    if (last_refusal[0]) {
      set_text(l_toast, last_refusal);
      set_hidden(toast, false);
      toast_until = now + 2000;
    }
  }
  if (toast_until && (int32_t)(now - toast_until) >= 0) {
    toast_until = 0;
    set_hidden(toast, true);
  }
}

}  // namespace

void ui_begin() {
  lv_init();
  const size_t px = (size_t)W * 40;  // 40-line partial buffers, two of them
  auto alloc = [&]() {
    void *p = heap_caps_malloc(px * sizeof(lv_color_t), MALLOC_CAP_INTERNAL | MALLOC_CAP_8BIT);
    if (!p) p = heap_caps_malloc(px * sizeof(lv_color_t), MALLOC_CAP_SPIRAM);
    return (lv_color_t *)p;
  };
  lv_color_t *b1 = alloc(), *b2 = alloc();
  lv_disp_draw_buf_init(&draw_buf, b1, b2, px);
  lv_disp_drv_init(&disp_drv);
  disp_drv.hor_res = W;
  disp_drv.ver_res = H;
  disp_drv.flush_cb = flush_cb;
  disp_drv.draw_buf = &draw_buf;
  lv_disp_drv_register(&disp_drv);

  lv_indev_drv_init(&indev_drv);
  indev_drv.type = LV_INDEV_TYPE_POINTER;
  indev_drv.read_cb = touch_cb;
  indev_drv.long_press_time = HOLD_MS;
  indev_drv.long_press_repeat_time = 120;
  lv_indev_drv_register(&indev_drv);

  init_styles();
  build_screen();
  refresh(millis());
}

void ui_tick(uint32_t now) {
  static uint32_t last = 0;
  lv_timer_handler();
  if (now - last >= REFRESH_MS) {
    last = now;
    refresh(now);
    // Shutdown hunt (11-27): say once, after boot, if the last session ended in a crash / brown-out / cut-off.
    static bool told = false;
    if (!told && now > 3000) {
      told = true;
      if (*diag::lastShutdownText()) show_toast(diag::lastShutdownText(), now, 10000);
    }
  }
}
