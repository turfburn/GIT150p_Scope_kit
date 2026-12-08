import os
import sys
import tempfile
import unittest
from datetime import datetime, timezone, timedelta

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import targets as T  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CSV = os.path.join(REPO, "astro-kit", "ladder_targets.csv")
WHEN = datetime(2026, 11, 17, 4, 0, tzinfo=timezone.utc)


class TestTargets(unittest.TestCase):
    def test_polaris_altitude_is_latitude(self):
        for lat in (35.0, 43.0, 60.0):
            for h in range(0, 24, 5):
                a = T.altitude_deg(2.530, 89.264, lat, -90.0, WHEN + timedelta(hours=h))
                self.assertAlmostEqual(a, lat, delta=1.0)

    def test_object_on_meridian(self):
        lat, lon = 43.0, -89.4
        lst_h = T.lst_deg(lon, WHEN) / 15.0
        for dec in (-20.0, 10.0, 43.0, 70.0):
            a = T.altitude_deg(lst_h, dec, lat, lon, WHEN)
            self.assertAlmostEqual(a, 90 - abs(lat - dec), places=4)

    def test_known_gmst(self):
        # J2000.0 epoch: GMST = 280.46061837 deg
        self.assertAlmostEqual(T.lst_deg(0.0, datetime(2000, 1, 1, 12, tzinfo=timezone.utc)),
                               280.46061837, places=4)

    def test_parse_real_csv(self):
        ts = T.load_targets(CSV)
        self.assertEqual(len(ts), 78)
        t = ts[0]
        self.assertIn("Kemble", t.name)
        self.assertEqual(t.type, "Stars")
        self.assertAlmostEqual(t.ra_h, 4.130361)
        self.assertIsNone(t.mag)

    def test_parse_skips_bad(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "t.csv")
            with open(p, "w") as f:
                f.write("IDs|Names|Type|RA|Dec|VMag\n\nA|Good|Gx|1.5|20|9.5\n"
                        "B|BadRA|Gx|x|20|1\nC|Short|Gx\nD||Gx|1|1|1\nE|Dec|Gx|1|95|1\n")
            ts = T.load_targets(p)
            self.assertEqual([t.name for t in ts], ["Good"])
            self.assertEqual(ts[0].mag, 9.5)

    def test_visible_sorted_and_capped(self):
        ts = T.load_targets(CSV)
        v = T.visible(ts, 43.0, -89.4, WHEN, min_alt=15)
        self.assertTrue(v)
        alts = [a for _, a in v]
        self.assertEqual(alts, sorted(alts, reverse=True))
        self.assertTrue(all(a >= 15 for a in alts))
        many = [T.Target("n%d" % i, "x", 0.0, 89.0, None, "") for i in range(300)]
        self.assertEqual(len(T.visible(many, 43.0, 0.0, WHEN)), 120)


if __name__ == "__main__":
    unittest.main()
