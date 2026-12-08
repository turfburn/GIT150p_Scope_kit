"""Target list for the handheld: load a Stellarium-style pipe CSV and rank by current altitude.

Format (header row first): IDs|Names|Type|RA(decimal hours)|Dec(degrees)|VMag|RMax|RMin|PosAngle
Coordinates are treated as J2000, which is also what CenterBox's "goto" expects.
"""
from __future__ import annotations

import math
from collections import namedtuple
from datetime import datetime, timezone

Target = namedtuple("Target", "name type ra_h dec_deg mag ids")

# STANDIN(D22): minimum altitude (deg) for a target to be listed. ~15 deg clears most horizon junk.
DEFAULT_MIN_ALT = 15.0
MAX_TARGETS = 120

# UNCERTAIN(D22): J2000 coordinates are used as if they were of-date. Precession since 2000 is
# ~0.3 deg by 2026, which shifts altitude by at most ~0.3 deg: fine for ranking/filtering,
# not for pointing (CenterBox converts J2000 -> JNow itself when slewing).


def load_targets(path):
    out = []
    with open(path, encoding="utf-8-sig", errors="replace") as f:
        lines = f.read().splitlines()
    for line in lines:
        if not line.strip():
            continue
        p = line.split("|")
        if len(p) < 5:
            continue
        try:
            ra = float(p[3])
            dec = float(p[4])
        except ValueError:
            continue  # header or malformed
        if not (0.0 <= ra < 24.0 + 1e-9 and -90.0 <= dec <= 90.0):
            continue
        name = p[1].strip()
        if not name:
            continue
        try:
            mag = float(p[5]) if len(p) > 5 and p[5].strip() else None
        except ValueError:
            mag = None
        out.append(Target(name, p[2].strip(), ra, dec, mag, p[0].strip()))
    return out


def julian_date(when_utc):
    if when_utc.tzinfo is None:
        when_utc = when_utc.replace(tzinfo=timezone.utc)
    return when_utc.timestamp() / 86400.0 + 2440587.5


def lst_deg(lon_deg_east, when_utc):
    d = julian_date(when_utc) - 2451545.0
    gmst = 280.46061837 + 360.98564736629 * d
    return (gmst + lon_deg_east) % 360.0


def altitude_deg(ra_h, dec_deg, lat_deg, lon_deg_east, when_utc):
    ha = math.radians(lst_deg(lon_deg_east, when_utc) - ra_h * 15.0)
    lat, dec = math.radians(lat_deg), math.radians(dec_deg)
    s = math.sin(lat) * math.sin(dec) + math.cos(lat) * math.cos(dec) * math.cos(ha)
    return math.degrees(math.asin(max(-1.0, min(1.0, s))))


def visible(targets, lat, lon, when=None, min_alt=DEFAULT_MIN_ALT, limit=MAX_TARGETS):
    """[(Target, alt_deg)] above min_alt, highest first, at most `limit`."""
    when = when or datetime.now(timezone.utc)
    rows = []
    for t in targets:
        a = altitude_deg(t.ra_h, t.dec_deg, lat, lon, when)
        if a >= min_alt:
            rows.append((t, a))
    rows.sort(key=lambda r: -r[1])
    return rows[:limit]
