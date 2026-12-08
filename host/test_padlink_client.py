import os
import socket
import sys
import threading
import time
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from padlink_client import PadLink  # noqa: E402
import targets as T  # noqa: E402
from datetime import datetime, timezone  # noqa: E402

RATES = (0.01, 0.1, 0.5, 1.0)


class FakeBox:
    def __init__(self, mount=object()):
        self.calls = []
        self.msg = "Ready."
        if mount is not None:
            self.mount = mount

    def submit(self, cmd, **kw):
        self.calls.append((cmd, kw))
        return True

    def status(self):
        return {"message": self.msg}


class FakeMount:
    SiteLatitude = 43.0
    SiteLongitude = -89.4


class FakeBridge:
    """Stands in for the SharpCap IronPython bridge: one command line in, one reply line out."""

    def __init__(self, reply="ok SharpCap.AutoFocus.Start"):
        self.srv = socket.socket()
        self.srv.bind(("127.0.0.1", 0))
        self.srv.listen(5)
        self.port = self.srv.getsockname()[1]
        self.reply = reply
        self.got = []
        threading.Thread(target=self._run, daemon=True).start()

    def _run(self):
        while True:
            try:
                c, _ = self.srv.accept()
            except OSError:
                return
            data = c.recv(100).decode().strip()
            self.got.append(data)
            c.sendall((self.reply + "\n").encode())
            c.close()

    def close(self):
        self.srv.close()


class FakeServer:
    def __init__(self, port=0):
        self.srv = socket.socket()
        self.srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self.srv.bind(("127.0.0.1", port))
        self.srv.listen(1)
        self.port = self.srv.getsockname()[1]
        self.conn = None
        self.rx = b""

    def accept(self, timeout=3):
        self.srv.settimeout(timeout)
        self.conn, _ = self.srv.accept()
        self.conn.settimeout(0.05)

    def send(self, line):
        self.conn.sendall((line + "\n").encode())

    def lines(self, wait=0.3):
        end = time.time() + wait
        while time.time() < end:
            try:
                d = self.conn.recv(1024)
                if d:
                    self.rx += d
            except socket.timeout:
                pass
        out = self.rx.decode().split("\n")
        return [l for l in out if l]

    def drop(self):
        self.conn.close()

    def close(self):
        for s in (self.conn, self.srv):
            try:
                s.close()
            except Exception:
                pass


def wait_for(cond, t=2.0):
    end = time.time() + t
    while time.time() < end:
        if cond():
            return True
        time.sleep(0.01)
    return False


class Base(unittest.TestCase):
    mount = object()

    def setUp(self):
        self.box = FakeBox(self.mount)
        self.srv = FakeServer()
        self.pad = PadLink(self.box, "127.0.0.1", self.srv.port, rates_deg_s=RATES,
                           backoff_s=(0.1,))
        self.pad.start()
        self.srv.accept()

    def tearDown(self):
        self.pad.close()
        self.srv.close()

    def moves(self):
        return [c for c in self.box.calls if c[0] == "move"]


class TestPadLink(Base):
    def test_hello_replies(self):
        self.srv.send("hello focuser 0.1")
        ls = self.srv.lines()
        self.assertIn("RATE 2", ls)
        self.assertIn("MOUNT ok", ls)

    def test_move_stop_abort(self):
        self.srv.send("move N")
        self.srv.send("move W")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 2))
        self.assertEqual(self.moves()[0], ("move", {"axis": 1, "rate": 0.1}))
        self.assertEqual(self.moves()[1], ("move", {"axis": 0, "rate": 0.1}))  # W = +az (CenterBox lx200_moves)
        self.box.calls.clear()
        self.srv.send("stop")
        self.assertTrue(wait_for(lambda: len(self.box.calls) == 2))
        self.assertEqual(self.box.calls, [("move", {"axis": 0, "rate": 0.0}),
                                          ("move", {"axis": 1, "rate": 0.0})])
        self.box.calls.clear()
        self.srv.send("abort")
        self.assertTrue(wait_for(lambda: self.box.calls == [("stop", {})]))

    def test_rate_change_reissues_move(self):
        self.srv.send("rate+")
        self.assertIn("RATE 3", self.srv.lines())
        self.assertEqual(self.moves(), [])  # not moving: no move issued
        self.srv.send("move S")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 1))
        self.srv.send("rate+")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 2))
        self.assertEqual(self.moves()[1], ("move", {"axis": 1, "rate": -1.0}))
        for _ in range(5):
            self.srv.send("rate-")
        self.assertTrue(wait_for(lambda: self.pad.idx == 0))
        self.assertIn("RATE 1", self.srv.lines())

    def test_watchdog(self):
        self.srv.send("move E")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 1))
        t0 = time.time()
        for _ in range(4):  # hb every 0.2 s for 0.8 s keeps it alive
            time.sleep(0.2)
            self.srv.send("hb")
        self.assertFalse(any(c[0] == "stop" for c in self.box.calls))
        self.assertTrue(wait_for(lambda: ("stop", {}) in self.box.calls, 1.5))
        silence = time.time() - t0 - 0.8
        self.assertGreaterEqual(silence, 0.4)
        time.sleep(0.8)
        self.assertEqual([c for c in self.box.calls if c[0] == "stop"], [("stop", {})])

    def test_ka_is_not_a_heartbeat(self):
        self.srv.send("move E")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 1))
        for _ in range(5):          # box alive but no hb: the move must still stop
            time.sleep(0.2)
            self.srv.send("ka")
        self.assertIn(("stop", {}), self.box.calls)

    def test_host_sends_ka(self):
        self.assertIn("ka", self.srv.lines(wait=1.3))

    def test_silent_box_after_ka_reconnects(self):
        self.srv.send("ka")         # newer firmware: silence detection armed
        old = self.srv.conn
        self.srv.accept(timeout=6)  # the client gives up on the silent socket and reconnects
        self.assertIsNot(self.srv.conn, old)

    def test_old_firmware_without_ka_is_not_dropped(self):
        time.sleep(3.5)             # no "ka" ever seen: silence is fine
        self.srv.send("hello focuser 0.1")
        self.assertIn("MOUNT ok", self.srv.lines())

    def test_socket_drop_while_moving(self):
        self.srv.send("move N")
        self.assertTrue(wait_for(lambda: len(self.moves()) == 1))
        self.srv.drop()
        self.assertTrue(wait_for(lambda: ("stop", {}) in self.box.calls))

    def test_reconnect(self):
        self.srv.drop()
        self.srv.accept()  # client reconnects to same listener
        self.srv.send("hello focuser 0.1")
        self.assertIn("MOUNT ok", self.srv.lines())

    def test_reconnect_after_server_restart(self):
        port = self.srv.port
        self.srv.close()
        time.sleep(0.3)
        self.srv = FakeServer(port)
        self.srv.accept(timeout=5)
        self.srv.send("hello focuser 0.1")
        self.assertIn("RATE 2", self.srv.lines())

    def test_unknown_ignored(self):
        for l in ("bogus", "move X", "", "rate*", "MOVE"):
            self.srv.send(l)
        time.sleep(0.3)
        self.assertEqual(self.box.calls, [])
        self.assertTrue(self.pad.is_alive())

    def test_status_forwarded(self):
        self.srv.send("hello focuser 0.1")
        self.assertIn("MSG Ready.", self.srv.lines(1.3))
        self.box.msg = "Stopped."
        self.assertIn("MSG Stopped.", self.srv.lines(1.3))


CSV_TXT = (
    "IDs|Names|Type|RA(decimal hours)|Dec(degrees)|VMag\n"
    "X1|Zenith|Galaxy|{ra:.5f}|43.0|9.54\n"
    "X2|Big   Nebula\t(M1)|Nebula|{ra2:.5f}|43.0|\n"
    "X3|Low Thing|Star|{ra3:.5f}|-60.0|5\n"
    "X4|Dim|Cluster|{ra4:.5f}|60.0|\n"
)


class TestFeatures(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.tmp = tempfile.TemporaryDirectory()
        lst_h = T.lst_deg(-89.4, datetime.now(timezone.utc)) / 15.0
        self.csv = os.path.join(self.tmp.name, "t.csv")
        with open(self.csv, "w") as f:
            f.write(CSV_TXT.format(ra=lst_h, ra2=(lst_h + 0.5) % 24, ra3=lst_h, ra4=(lst_h + 1.0) % 24))
        self.bridge = FakeBridge()
        self.srv = FakeServer()
        self.pads = []

    def tearDown(self):
        for p in self.pads:
            p.close()
        self.srv.close()
        self.bridge.close()
        self.tmp.cleanup()

    def start(self, mount=FakeMount(), **kw):
        self.box = FakeBox(mount)
        self.box.msg = ""  # keep the periodic status MSG out of the captured lines
        kw.setdefault("targets_csv", self.csv)
        kw.setdefault("bridge_port", self.bridge.port)
        pad = PadLink(self.box, "127.0.0.1", self.srv.port, rates_deg_s=RATES, backoff_s=(0.1,), **kw)
        self.pads.append(pad)
        pad.start()
        self.srv.accept()
        return pad

    def test_af_forwarded(self):
        self.start()
        self.srv.send("af")
        self.assertIn("MSG ok SharpCap.AutoFocus.Start", self.srv.lines(0.6))
        self.srv.send("afb")
        self.assertTrue(wait_for(lambda: self.bridge.got == ["af", "afb"]))
        self.assertEqual([c for c in self.box.calls if c[0] == "autofocus"], [])

    def test_af_box_command_opt_in(self):
        self.start(centerbox_autofocus=True)
        self.srv.send("af")
        self.assertTrue(wait_for(lambda: ("autofocus", {}) in self.box.calls))

    def test_af_bridge_down(self):
        dead = socket.socket()
        dead.bind(("127.0.0.1", 0))
        port = dead.getsockname()[1]
        dead.close()
        self.start(bridge_port=port)
        self.srv.send("af")
        self.assertIn("MSG err SharpCap bridge not reachable", self.srv.lines(2.0))

    def test_targets_list(self):
        pad = self.start()
        self.srv.send("targets")
        ls = self.srv.lines(0.5)
        tg = [l for l in ls if l.startswith("TGT ")]
        self.assertEqual(ls[-1], "TGTEND %d" % len(tg))
        self.assertEqual(len(tg), 3)  # Low Thing (dec -60 from 43N) is below 15 deg
        f = [l[4:].split("|") for l in tg]
        self.assertTrue(all(len(x) == 5 for x in f), tg)
        self.assertEqual([x[0] for x in f], ["0", "1", "2"])
        self.assertEqual(f[0][1:4], ["Zenith", "Galaxy", "9.5"])
        self.assertIn(int(f[0][4]), (89, 90))
        alts = [int(x[4]) for x in f]
        self.assertEqual(alts, sorted(alts, reverse=True))
        self.assertEqual(f[1][1], "Big Nebula (M1)")  # whitespace collapsed
        self.assertEqual(f[2][3], "")           # no magnitude
        self.assertEqual(set(pad.tgt_map), {0, 1, 2})

    def test_clean_strips_separators(self):
        import padlink_client as pc
        self.assertEqual(pc._clean("a|b"+chr(10)+"c"), "a b c")

    def test_targets_no_site(self):
        self.start(mount=None)
        self.srv.send("targets")
        ls = self.srv.lines(0.4)
        self.assertIn("MSG Set site lat/lon in padlink config", ls)
        self.assertEqual(ls[-1], "TGTEND 0")

    def test_targets_site_from_config(self):
        self.start(mount=None, site_lat=43.0, site_lon=-89.4)
        self.srv.send("targets")
        ls = self.srv.lines(0.5)
        self.assertTrue(ls[-1].startswith("TGTEND ") and ls[-1] != "TGTEND 0")

    def test_goto(self):
        pad = self.start()
        self.srv.send("targets")
        self.srv.lines(0.4)
        t = pad.tgt_map[1]
        self.srv.send("goto 1")
        self.assertTrue(wait_for(lambda: any(c[0] == "goto" for c in self.box.calls)))
        g = [c for c in self.box.calls if c[0] == "goto"][0]
        # CenterBox goto: ra decimal hours J2000, dec degrees J2000, passed through unchanged.
        self.assertEqual(g, ("goto", {"ra": t.ra_h, "dec": t.dec_deg, "source": "handheld"}))
        self.assertIn("MSG GoTo Big Nebula (M1)", self.srv.lines(0.3))

    def test_goto_unknown(self):
        self.start()
        for l in ("goto 0", "goto 99", "goto x", "goto"):
            self.srv.send(l)
        self.assertEqual(self.srv.lines(0.5).count("MSG Unknown target"), 4)
        self.assertEqual([c for c in self.box.calls if c[0] == "goto"], [])


class TestNoMount(Base):
    mount = None

    def test_mount_none(self):
        self.srv.send("hello focuser 0.1")
        self.assertIn("MOUNT none", self.srv.lines())


class TestDownLogging(unittest.TestCase):
    def test_retries_do_not_flood_the_log(self):
        import padlink_client as pc
        pl = PadLink(FakeBox())
        with self.assertLogs("centerbox", level="DEBUG") as cm:
            for _ in range(20):
                pl._note_down(ConnectionError("box not found"))
        info = [r for r in cm.records if r.levelname == "INFO"]
        self.assertEqual(len(info), 1)             # one line, not one per retry
        pl._last_down_note -= pc.DOWN_NOTE_S + 1   # reminder once DOWN_NOTE_S has passed
        with self.assertLogs("centerbox", level="INFO") as cm:
            pl._note_down(ConnectionError("box not found"))
        self.assertIn("still down", cm.output[0])


if __name__ == "__main__":
    unittest.main()
