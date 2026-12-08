"""
Telescoping lower half for the integrated 150P shroud (pairs with the existing upper halves).
Bottom section keeps the original radii and hooks; above a 45-deg step the wall shrinks by
SLEEVE_IN so it slides inside the upper tier (upper ID = 87.0).

Assembly frame: upper tier bottom at z=136 (unchanged). Lower bottom at z = -SHIFT where
SHIFT = -9 (21 mm camera stop) ... +15 (visual, worst case).
Usage: python3 build_lower_telescoping.py
"""
import math, numpy as np, trimesh
import build_shroud as b
from manifold3d import Manifold, CrossSection, FillRule, OpType

H_L       = 166.0    # lower half height
STEP_Z0   = 119.0    # start of 45-deg step to sleeve
SLEEVE_IN = 2.8      # radial shrink: sleeve OD = 89.4-2.8 = 86.6 -> 0.4 mm clearance in upper (ID 87)
WIPER_R   = 86.85    # light-seal ridges on sleeve OD (0.15 mm clearance)
WIPERS    = [(H_L - 8, H_L - 4), (H_L - 24, H_L - 20)]
HOOK2_TOP = 118.0    # top hook ends here (must stay below upper tier at camera setting)
ZG = b.Z_GAP / 2

def shift(z):
    return float(np.clip((z - STEP_Z0) / SLEEVE_IN, 0, 1) * SLEEVE_IN)

def band(r_lo, r_hi, z0, z1, wipers=False):
    zs = sorted({z0, z1, *[z for z in (STEP_Z0, STEP_Z0 + SLEEVE_IN) if z0 < z < z1]})
    lo = [(r_lo - shift(z), z) for z in zs]
    hi = [(r_hi - shift(z), z) for z in zs]
    # CCW: bottom-left -> bottom-right -> up right side -> down left side
    pts = [lo[0], hi[0]] + hi[1:] + lo[::-1][:-1]
    cs = CrossSection([pts], FillRule.Positive)
    if wipers:
        for w0, w1 in WIPERS:
            if w0 >= z0 and w1 <= z1:
                r0 = r_hi - SLEEVE_IN - 0.01
                cs = cs + CrossSection([[(r0, w0), (WIPER_R, w0 + 0.3), (WIPER_R, w1 - 0.3), (r0, w1)]], FillRule.Positive)
    return cs

def rev(cs, a0, a1):
    return Manifold.revolve(cs, max(8, int((a1 - a0) / b.SEG) + 2), a1 - a0).rotate((0, 0, a0))

def lower_half():
    zm = H_L / 2
    parts = [rev(band(b.R_IN, b.R_TONGUE, 0, H_L), -180 + b.DGAP / 2, -b.DGAP / 2)]
    main = (-180 + b.DLAP + b.DGAP, -b.DLAP - b.DGAP)
    pieces = [(main, 0, H_L), ((-180 - b.DLAP, main[0]), 0, zm - ZG), ((main[1], b.DLAP), zm + ZG, H_L)]
    for (a0, a1), z0, z1 in pieces:
        parts.append(rev(band(b.R_FLANGE, b.R_OUT, z0, z1, wipers=True), a0, a1))
        lo, hi = max(a0, -180 + b.DGAP / 2), min(a1, -b.DGAP / 2)
        parts.append(rev(band(b.R_TONGUE - 0.01, b.R_FLANGE + 0.01, z0, z1), lo, hi))
    hook, _ = b.hook_profile()
    parts.append(b.prism(hook, 0, b.HOOK_H))
    parts.append(b.prism(hook.mirror((1, 0)), HOOK2_TOP - b.HOOK_H, HOOK2_TOP))
    return Manifold.batch_boolean(parts, OpType.Add)

if __name__ == "__main__":
    m = lower_half()
    t = b.to_trimesh(m)
    t.export("lower_half_telescoping.stl")
    print("watertight", t.is_watertight, "vol cm3", round(t.volume / 1000, 1), "extents", np.round(t.extents, 1),
          "bodies", len(m.decompose()))
