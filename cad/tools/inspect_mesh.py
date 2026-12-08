#!/usr/bin/env python3
"""Measure an existing STL (e.g. the shroud tiers, the old bushing) so its numbers can go into measurements.json.

  python tools/inspect_mesh.py shroud_upper.stl                  # bbox + 8 slices along Z
  python tools/inspect_mesh.py shroud_upper.stl --axis y --at 5 20 40
  python tools/inspect_mesh.py part.stl --json                   # machine-readable

For each slice: every closed loop with its centroid, best-fit circle diameter and roundness (std of radius).
Concentric loops = rings, so outer/inner diameters and wall thickness read straight off.
Needs: pip install trimesh shapely
"""
from __future__ import annotations

import argparse
import json
import sys

import numpy as np


def fit_circle(pts: np.ndarray) -> tuple[float, float, float, float]:
    """Algebraic (Kasa) least-squares circle: returns cx, cy, diameter, radial std."""
    x, y = pts[:, 0], pts[:, 1]
    A = np.c_[2 * x, 2 * y, np.ones(len(x))]
    b = x ** 2 + y ** 2
    cx, cy, c = np.linalg.lstsq(A, b, rcond=None)[0]
    r = np.sqrt(c + cx ** 2 + cy ** 2)
    radial = np.hypot(x - cx, y - cy)
    return float(cx), float(cy), float(2 * r), float(radial.std())


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("stl")
    ap.add_argument("--axis", default="z", choices="xyz")
    ap.add_argument("--at", type=float, nargs="*", help="slice positions (mm from min along axis)")
    ap.add_argument("--n", type=int, default=8, help="number of evenly spaced slices if --at not given")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()

    import trimesh
    mesh = trimesh.load(a.stl, force="mesh")
    ax = "xyz".index(a.axis)
    lo, hi = mesh.bounds[0][ax], mesh.bounds[1][ax]
    normal = np.eye(3)[ax]
    at = a.at if a.at else list(np.linspace(0.5, hi - lo - 0.5, a.n))
    res = {"file": a.stl, "bounds_min": mesh.bounds[0].round(3).tolist(), "bounds_max": mesh.bounds[1].round(3).tolist(),
           "extents": mesh.extents.round(3).tolist(), "watertight": bool(mesh.is_watertight),
           "volume_cm3": round(float(mesh.volume) / 1000, 3) if mesh.is_volume else None, "slices": []}
    for d in at:
        origin = np.zeros(3); origin[ax] = lo + d
        sec = mesh.section(plane_origin=origin, plane_normal=normal)
        if sec is None:
            res["slices"].append({"at": round(d, 2), "loops": []}); continue
        planar, _ = (sec.to_2D() if hasattr(sec, 'to_2D') else sec.to_planar())
        loops = []
        for poly in planar.polygons_closed:
            if poly is None or poly.area < 1:
                continue
            ring = np.asarray(poly.exterior.coords)
            cx, cy, dia, sd = fit_circle(ring)
            # open shapes (C-clips, arcs): split vertices into outer/inner edge and fit each
            rad = np.hypot(ring[:, 0] - cx, ring[:, 1] - cy)
            split = None
            if sd > 0.2 and len(ring) > 12:
                hi_, lo_ = ring[rad > rad.mean()], ring[rad <= rad.mean()]
                if len(hi_) > 5 and len(lo_) > 5:
                    split = [round(fit_circle(hi_)[2], 2), round(fit_circle(lo_)[2], 2)]
            loops.append({"outer_inner_d": split,"area_mm2": round(poly.area, 1), "bbox": [round(v, 2) for v in poly.bounds],
                          "circle_d": round(dia, 2), "roundness_sd": round(sd, 3),
                          "holes": [round(fit_circle(np.asarray(h.coords))[2], 2) for h in poly.interiors]})
        res["slices"].append({"at": round(d, 2), "loops": loops})

    if a.json:
        print(json.dumps(res, indent=1)); return 0
    print(f"{a.stl}: extents {res['extents']} mm, watertight={res['watertight']}, volume={res['volume_cm3']} cm3")
    for s in res["slices"]:
        print(f"  {a.axis}={s['at']:7.2f}:")
        for L in s["loops"]:
            round_tag = "round" if L["roundness_sd"] < 0.2 else f"not round (sd {L['roundness_sd']})"
            holes = f"  holes d={L['holes']}" if L["holes"] else ""
            if L["outer_inner_d"]:
                holes += f"  open shape: outer d~{L['outer_inner_d'][0]}, inner d~{L['outer_inner_d'][1]}"
            print(f"     loop area {L['area_mm2']:9.1f}  fit-circle d={L['circle_d']:8.2f} ({round_tag}){holes}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
