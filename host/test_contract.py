"""Contract test: the box's pad-link strings (firmware padproto.cpp) and the host client agree.

Cheap guard against the two sides drifting apart when one is corrected later.
    python -m unittest host/test_contract.py
"""
import pathlib
import re
import unittest

REPO = pathlib.Path(__file__).resolve().parents[1]
BOX = (REPO / "firmware" / "focuser" / "lib" / "core" / "padproto.cpp").read_text(encoding="utf-8")
BOXH = (REPO / "firmware" / "focuser" / "lib" / "core" / "padproto.h").read_text(encoding="utf-8")
HOST = (REPO / "host" / "padlink_client.py").read_text(encoding="utf-8")
CFG = (REPO / "firmware" / "focuser" / "lib" / "core" / "config.h").read_text(encoding="utf-8")


class Contract(unittest.TestCase):
    def test_box_to_host_words_handled(self):
        for word in ["move", "stop", "abort", "rate+", "rate-", "hb", "af", "afb", "targets", "goto", "hello"]:
            self.assertIn(word, BOX + BOXH, f"box never sends {word!r}")
            self.assertRegex(HOST, re.escape(f'"{word}') , f"host does not handle {word!r}")

    def test_host_to_box_words_parsed(self):
        for word in ["RATE ", "MOUNT ok", "MOUNT none", "MSG "]:
            self.assertIn(f'"{word}', BOX, f"box does not parse {word!r}")
            self.assertIn(word.split()[0], HOST, f"host never sends {word!r}")

    def test_target_lines_both_sides(self):
        # host emits the exact prefixes and field separator the box parses
        for tok in ['"TGTEND', '"TGT ']:
            self.assertIn(tok, BOX, f"box does not parse {tok!r}")
        self.assertIn('"TGT %d|%s|%s|%s|%d"', HOST)
        self.assertIn('"TGTEND %d"', HOST)
        self.assertIn('rfind("TGTEND", 0)', BOX)
        self.assertIn("TGT <id>|<name>|<type>|<mag>|<alt>", BOXH)
        self.assertIn('"goto "', BOX)
        self.assertIn('"targets"', BOXH + BOX)
        self.assertIn('"afb"', BOX)

    def test_keepalive_both_ways(self):
        net = (REPO / "firmware" / "focuser" / "src" / "net.cpp").read_text(encoding="utf-8")
        self.assertIn('padSend("ka")', net)          # box sends
        self.assertIn('padBuf == "ka"', net)         # box swallows the host's
        self.assertIn('self._send("ka")', HOST)      # host sends
        self.assertIn('word == "ka"', HOST)          # host handles the box's
        ka = int(re.search(r"PAD_KA_MS\s*=\s*(\d+)", CFG).group(1))
        silence = int(re.search(r"PAD_SILENCE_MS\s*=\s*(\d+)", CFG).group(1))
        self.assertIn(f"KA_S = {ka / 1000.0}", HOST)
        self.assertIn(f"SILENCE_S = {silence / 1000.0}", HOST)
        self.assertGreaterEqual(silence, 3 * ka, "silence timeout must cover missed keepalives")

    def test_port_matches(self):
        box_port = re.search(r"PAD_PORT\s*=\s*(\d+)", CFG).group(1)
        self.assertIn(box_port, HOST)

    def test_hb_timing(self):
        hb = int(re.search(r"PAD_HB_MS\s*=\s*(\d+)", CFG).group(1))
        to = int(re.search(r"PAD_HB_TIMEOUT_MS\s*=\s*(\d+)", CFG).group(1))
        self.assertLess(hb * 2, to, "watchdog must tolerate one missed hb")
        self.assertIn(str(to / 1000.0).rstrip("0").rstrip("."), HOST.replace("0.50", "0.5"))


if __name__ == "__main__":
    unittest.main()
