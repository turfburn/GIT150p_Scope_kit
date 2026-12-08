#include "hal_store.h"
#include <Preferences.h>

static Preferences prefs;

namespace store {

void begin() { prefs.begin("focuser", false); }

Settings loadSettings() {
  Settings s;
  size_t n = prefs.getBytes("settings", &s, sizeof s);
  if (n != sizeof s || !settings_valid(s)) s = settings_defaults();
  if (settings_sanitize(s)) settings_seal(s);
  return s;
}

void saveSettings(Settings &s) {
  settings_sanitize(s);
  settings_seal(s);
  prefs.putBytes("settings", &s, sizeof s);
}

bool loadPosition(int32_t &pos, bool &trusted) {
  if (!prefs.isKey("pos")) return false;
  pos = prefs.getInt("pos", 0);
  trusted = prefs.getUChar("trust", 1) != 0;  // no key (older firmware) = trusted
  return true;
}

void savePosition(int32_t pos, bool trusted) {
  prefs.putInt("pos", pos);
  prefs.putUChar("trust", trusted ? 1 : 0);
}

void markMoving() { prefs.putUChar("trust", 0); }

}  // namespace store
