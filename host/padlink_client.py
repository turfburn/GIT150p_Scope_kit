"""Pad link client: talks to the focuser handheld's PAD screen over TCP.

Drop-in input module for CenterBox (copy next to inputs.py). Style mirrors
inputs.SerialButtons: a daemon thread with a reconnect loop.

Protocol (newline-terminated ASCII; the box is the TCP server, default 192.168.4.1:4031):
  box -> host : hello focuser <ver> | move N|S|E|W | stop | abort | rate+ | rate- | hb
                | af | afb | targets | goto <id> | ka
  host -> box : RATE n (1..4) | MOUNT ok|none | MSG <text> | ka
                | TGT <id>|<name>|<type>|<mag>|<alt> ... TGTEND <n>

Safety: while an arrow is held the box sends "hb" every 200 ms. If we are moving and
hear nothing (hb or move) for WATCHDOG_S, or the socket drops, we submit("stop").
"ka" is link liveness only, never a heartbeat for a move.

Keepalive: both sides send "ka" every KA_S. Once a side has seen the other's "ka", it drops the link after
SILENCE_S of silence and reconnects (a half-open TCP socket after a box reboot or a Wi-Fi blip otherwise
looks alive forever). Feature-detected, so old firmware / old hosts still work.

Finding the box: the configured host first (192.168.4.1 when the box runs its own AP), then Alpaca discovery
(UDP 32227 broadcast), checked by the box's management description ("ScopeFocuser"). That also covers the
box joining a home network (DHCP address). host="auto" skips the fixed address.
"""
from __future__ import annotations

import json
import logging
import os
import socket
import threading
import time
import urllib.request
from datetime import datetime, timezone

try:
    import targets as _targets
except ImportError:  # copied next to centerbox.py without targets.py
    _targets = None

log = logging.getLogger("centerbox")

# STANDIN(D5): ~2x, 16x, 64x sidereal and a fast slew, deg/s. Read real AxisRates from the mount.
DEFAULT_RATES_DEG_S = (0.0083, 0.067, 0.27, 1.0)

# UNCERTAIN(D5): N/S/E/W -> (ASCOM axis, sign). Axis 0 = primary (az), 1 = secondary (alt).
# Signs and which axis is which depend on mount mode and pad orientation; verify on the mount.
# Matches CenterBox's existing lx200_moves (E=(0,-1), W=(0,+1)) so the pad and the phone agree.
DEFAULT_AXIS_MAP = {"N": (1, +1), "S": (1, -1), "E": (0, -1), "W": (0, +1)}

WATCHDOG_S = 0.5
KA_S = 1.0          # STANDIN(D4): keepalive period, both directions
SILENCE_S = 3.0     # STANDIN(D4): drop the link after this long without a byte (once "ka" was seen)
DOWN_NOTE_S = 300.0  # while the box is unreachable, log a reminder this often (not every retry: the web page
                     # shows only the last 15 log lines, and a retry line every few seconds pushed out the rest)
DISCOVERY_PORT = 32227
BOX_SERVER_NAME = "ScopeFocuser"


def _local_broadcasts():
    """255.255.255.255 plus a /24 directed broadcast per local IPv4 (Windows sends the limited broadcast on
    one adapter only, so a laptop on Ethernet + the box's Wi-Fi needs the directed one)."""
    out = ["255.255.255.255"]
    try:
        for ip in socket.gethostbyname_ex(socket.gethostname())[2]:
            if not ip.startswith("127."):
                out.append(ip.rsplit(".", 1)[0] + ".255")
    except OSError:
        pass
    return list(dict.fromkeys(out))


def discover_boxes(timeout: float = 1.0) -> list:
    """Alpaca discovery; returns IPs of ScopeFocuser boxes (other Alpaca devices are filtered out)."""
    found = []
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        s.settimeout(0.2)
        for b in _local_broadcasts():
            try:
                s.sendto(b"alpacadiscovery1", (b, DISCOVERY_PORT))
            except OSError:
                pass
        end = time.monotonic() + timeout
        replies = {}
        while time.monotonic() < end:
            try:
                data, (ip, _) = s.recvfrom(512)
                replies[ip] = int(json.loads(data.decode(errors="ignore")).get("AlpacaPort", 80))
            except (socket.timeout, ValueError, AttributeError):
                pass
    finally:
        s.close()
    for ip, port in replies.items():
        try:
            with urllib.request.urlopen(f"http://{ip}:{port}/management/v1/description", timeout=1.0) as r:
                v = json.loads(r.read().decode(errors="ignore")).get("Value") or {}
            if v.get("ServerName") == BOX_SERVER_NAME:
                found.append(ip)
        except Exception:
            pass
    return found

# STANDIN(D19): SharpCap AF bridge (host/sharpcap_bridge) address.
BRIDGE_HOST, BRIDGE_PORT = "127.0.0.1", 4032


def _default_targets_csv():
    here = os.path.dirname(os.path.abspath(__file__))
    cands = [os.path.join(here, "..", "astro-kit", "ladder_targets.csv"),  # repo layout
             os.path.join(here, "..", "ladder_targets.csv"),               # inside astro-kit/centerbox
             os.path.join(here, "ladder_targets.csv")]
    for c in cands:
        if os.path.exists(c):
            return os.path.normpath(c)
    return os.path.normpath(cands[0])


def _clean(text) -> str:
    return " ".join(str(text).replace("|", " ").split())


class PadLink(threading.Thread):
    def __init__(self, box, host: str = "192.168.4.1", port: int = 4031,
                 rates_deg_s=DEFAULT_RATES_DEG_S, axis_map=None,
                 watchdog_s: float = WATCHDOG_S, backoff_s=(1.0, 2.0, 5.0),
                 targets_csv=None, site_lat=None, site_lon=None, min_alt=None,
                 bridge_host: str = BRIDGE_HOST, bridge_port: int = BRIDGE_PORT,
                 centerbox_autofocus: bool = False):
        super().__init__(daemon=True, name="padlink")
        self.box, self.host, self.port = box, host, int(port)
        self.rates = tuple(float(r) for r in rates_deg_s)
        if not self.rates:
            raise ValueError("rates_deg_s must not be empty")
        am = dict(DEFAULT_AXIS_MAP)
        for k, v in (axis_map or {}).items():
            am[str(k).upper()] = (int(v[0]), int(v[1]))
        self.axis_map = am
        self.watchdog_s = watchdog_s
        self.backoff_s = tuple(backoff_s)
        self.idx = min(1, len(self.rates) - 1)
        self.moving = None          # direction letter while a move is active, else None
        self._last_ev = 0.0         # monotonic time of last move/hb
        self._last_rx = 0.0         # monotonic time of the last byte from the box (any line)
        self._last_ka_tx = 0.0
        self._box_ka = False        # box sends "ka" (newer firmware): silence detection armed
        self.connected_host = None
        self._down_since = None     # monotonic time the link went down (None while connected)
        self._last_down_note = 0.0
        self._last_msg = None
        self._last_msg_check = 0.0
        self.sock = None
        self._halt = threading.Event()
        self._send_lock = threading.Lock()
        self.targets_csv = targets_csv or _default_targets_csv()
        self.site_lat = None if site_lat is None else float(site_lat)
        self.site_lon = None if site_lon is None else float(site_lon)
        self.min_alt = (_targets.DEFAULT_MIN_ALT if _targets else 15.0) if min_alt is None else float(min_alt)
        self.bridge = (bridge_host, int(bridge_port))
        # CenterBox's "autofocus" command is only a placeholder that overwrites the status message
        # with "not set up yet", hiding the bridge reply. Off by default.
        self.centerbox_autofocus = centerbox_autofocus
        self._all_targets = None
        self.tgt_map = {}           # id -> Target for the last list sent

    def close(self) -> None:
        self._halt.set()
        s = self.sock
        if s:
            try:
                s.close()
            except Exception:
                pass

    # ------------------------------------------------------------ helpers
    def _send(self, text: str) -> None:
        s = self.sock
        if s is None:
            return
        try:
            with self._send_lock:
                s.sendall((text + "\n").encode())
        except Exception:
            try:
                s.close()
            except Exception:
                pass

    def _send_rate(self) -> None:
        self._send(f"RATE {self.idx + 1}")

    def _start_move(self, d: str) -> None:
        axis, sign = self.axis_map[d]
        self.box.submit("move", axis=axis, rate=sign * self.rates[self.idx])
        self.moving = d
        self._last_ev = time.monotonic()

    def _stop_move(self) -> None:
        self.box.submit("move", axis=0, rate=0.0)
        self.box.submit("move", axis=1, rate=0.0)
        self.moving = None

    def _hard_stop(self, why: str) -> None:
        if self.moving is not None:
            log.warning("Pad link: %s while moving; stopping", why)
            self.box.submit("stop")
            self.moving = None

    # ------------------------------------------------------------ line handling
    def handle_line(self, line: str) -> None:
        line = line.strip()
        if not line:
            return
        word, _, arg = line.partition(" ")
        word = word.lower()
        if word == "hello":
            log.info("Pad connected: %s", line)
            self._send_rate()
            self._send("MOUNT ok" if getattr(self.box, "mount", None) is not None else "MOUNT none")
        elif word == "move":
            d = arg.strip().upper()
            if d in self.axis_map:
                self._start_move(d)
            else:
                log.info("Pad: bad move %r", line)
        elif word == "stop":
            self._stop_move()
        elif word == "abort":
            log.info("Pad: ABORT")
            self.box.submit("stop")
            self.moving = None
        elif word in ("rate+", "rate-"):
            self.idx = max(0, min(len(self.rates) - 1, self.idx + (1 if word == "rate+" else -1)))
            self._send_rate()
            if self.moving is not None:
                self._start_move(self.moving)
        elif word == "hb":
            self._last_ev = time.monotonic()
        elif word == "ka":
            self._box_ka = True     # liveness only: must NOT refresh _last_ev (a stuck box could extend a slew)
        elif word in ("af", "afb"):
            if self.centerbox_autofocus and word == "af":
                self.box.submit("autofocus")  # STUB(U19): CenterBox only logs a message
            threading.Thread(target=self._bridge_call, args=(word,), daemon=True,
                             name="padlink-bridge").start()
        elif word == "targets":
            self._send_targets()
        elif word == "goto":
            self._goto(arg.strip())
        else:
            log.debug("Pad: ignoring %r", line)

    # ------------------------------------------------------------ SharpCap bridge
    def _bridge_call(self, word: str) -> None:
        try:
            with socket.create_connection(self.bridge, timeout=1.0) as c:
                c.settimeout(5.0)
                c.sendall((word + "\n").encode())
                data = b""
                while b"\n" not in data and len(data) < 200:
                    d = c.recv(200)
                    if not d:
                        break
                    data += d
            reply = _clean(data.decode(errors="ignore")) or "err empty reply"
        except Exception:
            reply = "err SharpCap bridge not reachable"
        self._send("MSG " + reply[:80])

    # ------------------------------------------------------------ targets / goto
    def _site(self):
        """(lat, lon_east) from the mount's ASCOM object, else config, else None."""
        m = getattr(self.box, "mount", None)
        if m is not None:
            for obj in (getattr(m, "t", m), m):
                try:
                    return float(obj.SiteLatitude), float(obj.SiteLongitude)
                except Exception:
                    pass
        if self.site_lat is not None and self.site_lon is not None:
            return self.site_lat, self.site_lon
        return None

    def _send_targets(self) -> None:
        site = self._site()
        if site is None or _targets is None:
            self._send("MSG Set site lat/lon in padlink config")
            self._send("TGTEND 0")
            return
        try:
            if self._all_targets is None:
                self._all_targets = _targets.load_targets(self.targets_csv)
            rows = _targets.visible(self._all_targets, site[0], site[1],
                                    datetime.now(timezone.utc), self.min_alt)
        except Exception as e:
            log.warning("Pad: target list failed: %s", e)
            self._send("MSG Target list failed")
            self._send("TGTEND 0")
            return
        self.tgt_map = {}
        for i, (t, alt) in enumerate(rows):
            self.tgt_map[i] = t
            mag = "" if t.mag is None else "%.1f" % t.mag
            self._send("TGT %d|%s|%s|%s|%d" % (i, _clean(t.name), _clean(t.type), mag, round(alt)))
        self._send("TGTEND %d" % len(rows))

    def _goto(self, arg: str) -> None:
        try:
            t = self.tgt_map.get(int(arg))
        except ValueError:
            t = None
        if t is None:
            self._send("MSG Unknown target")
            return
        # CenterBox "goto": ra in decimal hours J2000, dec in degrees J2000 (the mount wrapper
        # converts to JNow). The CSV is J2000, so pass it through unchanged.
        self.box.submit("goto", ra=t.ra_h, dec=t.dec_deg, source="handheld")
        self._send("MSG GoTo " + _clean(t.name)[:60])

    def _watchdog(self) -> None:
        if self.moving is not None and time.monotonic() - self._last_ev > self.watchdog_s:
            self._hard_stop("no heartbeat")

    def _forward_status(self) -> None:
        now = time.monotonic()
        if now - self._last_msg_check < 1.0:
            return
        self._last_msg_check = now
        try:
            msg = str(self.box.status().get("message") or "")
        except Exception:
            return
        msg = " ".join(msg.split())[:80]
        if msg and msg != self._last_msg:
            self._last_msg = msg
            self._send("MSG " + msg)

    # ------------------------------------------------------------ thread
    def _candidates(self) -> list:
        c = [] if str(self.host).lower() == "auto" else [self.host]
        if self.connected_host and self.connected_host not in c:
            c.append(self.connected_host)
        return c

    def _connect(self):
        tried = []
        for h in self._candidates():
            tried.append(h)
            try:
                return socket.create_connection((h, self.port), timeout=2), h
            except OSError:
                pass
        for h in discover_boxes():
            if h in tried:
                continue
            try:
                return socket.create_connection((h, self.port), timeout=2), h
            except OSError:
                pass
        raise ConnectionError("box not found (tried %s + discovery)" % (", ".join(tried) or "nothing"))

    def _session(self) -> None:
        s, h = self._connect()
        s.settimeout(0.05)
        self.sock = s
        self.connected_host = h
        self._last_msg = None
        self._box_ka = False
        self._last_rx = time.monotonic()
        self._down_since = None
        log.info("Pad link connected to %s:%s", h, self.port)
        buf = b""
        try:
            while not self._halt.is_set():
                try:
                    data = s.recv(256)
                    if not data:
                        raise ConnectionError("closed by box")
                    buf += data
                    self._last_rx = time.monotonic()
                except socket.timeout:
                    pass
                now = time.monotonic()
                if self._box_ka and now - self._last_rx > SILENCE_S:
                    raise ConnectionError("box silent for %.0f s (rebooted or out of range?)" % SILENCE_S)
                if now - self._last_ka_tx >= KA_S:
                    self._last_ka_tx = now
                    self._send("ka")
                while b"\n" in buf:
                    raw, buf = buf.split(b"\n", 1)
                    self.handle_line(raw.decode(errors="ignore"))
                self._watchdog()
                self._forward_status()
                if s.fileno() == -1:
                    raise ConnectionError("send failed")
        finally:
            self.sock = None
            self._hard_stop("link dropped")
            try:
                s.close()
            except Exception:
                pass

    def _note_down(self, e) -> None:
        """Log the first failure, then a reminder every DOWN_NOTE_S; the retries in between go to debug."""
        now = time.monotonic()
        if self._down_since is None:
            self._down_since = self._last_down_note = now
            log.info("Pad link lost (%s); retrying in the background", e)
        elif now - self._last_down_note >= DOWN_NOTE_S:
            self._last_down_note = now
            log.info("Pad link still down after %.0f min (%s); still retrying", (now - self._down_since) / 60, e)
        else:
            log.debug("Pad link retry failed (%s)", e)

    def run(self):
        n = 0
        while not self._halt.is_set():
            try:
                self._session()
                n = 0
            except Exception as e:
                self._note_down(e)
            wait = self.backoff_s[min(n, len(self.backoff_s) - 1)]
            n += 1
            self._halt.wait(wait)
