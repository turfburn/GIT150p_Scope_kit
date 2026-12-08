"""
Integrated snap-on light shroud for Sky-Watcher Heritage / Virtuoso GTi 150P.
Derived from Rabid Badger's clip-on shroud (Printables 1569521): same inner radius,
tier heights, strut-hook geometry and positions, and focuser cut-out.

Changes vs. original:
  * strut hooks are part of the panels (no separate clips, no screws)
  * vertical seams are 10 mm ship-lap joints (flange over tongue) -> no straight light path
  * tier joint is a 5 mm stepped lap -> no straight light path
  * every half is identical within its tier (2x lower, 1x upper plain, 1x upper focuser)

Usage:  python3 build_shroud.py <unused> <focuser_shroud.stl> [variant]
        variant = "standard" (default, upper tier 136 mm) or "no_cut_m58" (upper tier 133.5 mm,
        pass no_cut_m58_focuser_shroud.stl as the focuser file)
"""
import sys, math, json
import numpy as np, trimesh
from manifold3d import Manifold, CrossSection, FillRule

# ---------------- parameters (mm / deg) ----------------
R_IN      = 87.0    # inner radius (same as original)
R_TONGUE  = 88.1    # inner layer outer radius
R_FLANGE  = 88.3    # outer layer inner radius  (R_FLANGE-R_TONGUE = radial clearance)
R_OUT     = 89.4    # outer radius  -> 2.4 mm wall
LAP       = 10.0    # ship-lap overlap at vertical seams (arc length at R_FLANGE)
BUTT_GAP  = 0.3     # tangential clearance at butt faces
Z_GAP     = 0.3     # vertical clearance where flange ownership swaps
STEP      = 5.0     # tier-joint lap height
CHAMFER   = R_FLANGE - R_IN   # 45 deg support under upper inner layer
HOOK_H    = 32.0   # was 20
Z_LOWER, H_LOWER = 0.0, 136.0
VARIANTS  = {"standard": 136.0, "no_cut_m58": 133.5}
FOC_WEDGE = (-82.0, -28.0)   # angular window replaced by original focuser geometry
FOC_Z     = 192.0
SEG = 0.5                   # deg per polygon segment

DLAP = math.degrees(LAP / R_FLANGE)
DGAP = math.degrees(BUTT_GAP / R_FLANGE)

def sector(r1, r2, a1, a2):
    n = max(2, int(abs(a2 - a1) / SEG) + 1)
    a = np.radians(np.linspace(a1, a2, n))
    pts = [(r2*math.cos(t), r2*math.sin(t)) for t in a] + [(r1*math.cos(t), r1*math.sin(t)) for t in a[::-1]]
    return CrossSection([pts], FillRule.Positive)

def prism(cs, z1, z2):
    return Manifold.extrude(cs, z2 - z1).translate((0, 0, z1))

def tri_ring(a1, a2, z, r_top=None):
    """45-deg ring under the upper tier's inner layer (keeps it printable without supports)."""
    r_top = r_top or R_FLANGE
    prof = CrossSection([[(r_top, CHAMFER - (r_top - R_IN)), (r_top, CHAMFER), (R_IN, CHAMFER)]], FillRule.Positive)
    m = Manifold.revolve(prof, int((a2 - a1) / SEG) + 2, a2 - a1)
    return m.rotate((0, 0, a1)).translate((0, 0, z))

# ---------------- strut hook (parametric, reinforced) ----------------
STRUT_D    = 15.0    # measured
STRUT_R    = 104.0   # strut centre radius (from original clip)
HOOK_ID    = 14.8    # slight undersize -> grip
HOOK_WALL  = 1.8
HOOK_MOUTH = 13.0    # was ~12.2 -> less flex per install
HOOK_DIR   = 60.0    # mouth bisector, deg from +x (original ~55)
LEADIN     = 22.0    # extra flare at mouth tips, deg
ARM_W      = 1.8
FILLET     = 1.2     # concave fillet radius at all junctions
TIP_R      = 0.5     # convex edge rounding
PAD_T      = 1.2     # pad thickness outside R_OUT
PAD_Y      = (-20.0, 7.0)  # pad extent along seam (y), S1 side

def hook_profile(_clip_stl=None):
    from shapely.geometry import Point, LineString, Polygon
    from shapely.ops import unary_union
    cx, cy = -STRUT_R, 0.0
    ri = HOOK_ID / 2; ro = ri + HOOK_WALL; rc = (ri + ro) / 2
    u = lambda a, r: (cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a)))
    ring = Point(cx, cy).buffer(ro, 256).difference(Point(cx, cy).buffer(ri, 256))
    half = math.degrees(math.asin(HOOK_MOUTH / 2 / ri))
    a_lo, a_hi = HOOK_DIR - half, HOOK_DIR + half
    mouth = Polygon([(cx, cy), u(a_lo, ri - 0.01)] + [u(a, ro + 4) for a in np.linspace(a_lo - LEADIN, a_hi + LEADIN, 40)] + [u(a_hi, ri - 0.01)])
    ring = ring.difference(mouth)
    pa = lambda y: (-math.sqrt(R_OUT**2 - y**2), y)          # point on panel outer surface
    arm1 = LineString([u(a_lo - 8, rc), pa(PAD_Y[1] - 1)]).buffer(ARM_W / 2, 16)
    arm2 = LineString([u(255, rc), pa(PAD_Y[0] + 1)]).buffer(ARM_W / 2, 16)
    a0 = math.degrees(math.atan2(PAD_Y[1], -R_OUT)); a1 = 360 + math.degrees(math.atan2(PAD_Y[0], -R_OUT))
    t = np.radians(np.linspace(a0, a1, 80))
    pad = Polygon([((R_OUT + PAD_T) * math.cos(x), (R_OUT + PAD_T) * math.sin(x)) for x in t] +
                  [(R_FLANGE * math.cos(x), R_FLANGE * math.sin(x)) for x in t[::-1]])
    g = unary_union([ring, arm1, arm2, pad])
    g = g.buffer(FILLET, 64).buffer(-FILLET, 64)               # concave fillets
    g = g.buffer(-TIP_R, 64).buffer(TIP_R, 64)                 # round convex tips
    g = g.difference(Point(cx, cy).buffer(ri, 256))            # keep exact bore
    g = g.intersection(Point(0, 0).buffer(140, 512).difference(Point(0, 0).buffer(R_FLANGE, 512)))
    polys = [list(g.exterior.coords)[:-1]] + [list(i.coords)[:-1] for i in g.interiors]
    return CrossSection(polys, FillRule.EvenOdd), g

def half(z0, H, inner_z, hook_cs, owner_low_s1=True):
    """Half 'A' occupying phi in [-180, 0] (y<0).  The other half is this rotated 180 deg."""
    zm = z0 + H / 2
    iz0, iz1 = inner_z
    parts = [prism(sector(R_IN, R_TONGUE, -180 + DGAP/2, -DGAP/2), iz0, iz1)]
    ZG = Z_GAP / 2
    main = (-180 + DLAP + DGAP, -DLAP - DGAP)               # outer layer present at all heights
    pieces = [(main, z0, z0 + H),
              ((-180 - DLAP, main[0]), z0, zm - ZG),          # S1 flange, lower half-height
              ((main[1], DLAP), zm + ZG, z0 + H)]             # S2 flange, upper half-height
    for (a0, a1), s0, s1 in pieces:
        parts.append(prism(sector(R_FLANGE, R_OUT, a0, a1), s0, s1))
        b0, b1 = max(s0, iz0), min(s1, iz1)
        lo, hi = max(a0, -180 + DGAP/2), min(a1, -DGAP/2)
        if b1 > b0 and hi > lo:  # bridge inner+outer where both exist
            parts.append(prism(sector(R_TONGUE - 0.01, R_FLANGE + 0.01, lo, hi), b0, b1))
    # strut hooks: bottom at S1 (x<0), top at S2 (x>0, mirrored)
    parts.append(prism(hook_cs, z0, z0 + HOOK_H))
    parts.append(prism(hook_cs.mirror((1, 0)), z0 + H - HOOK_H, z0 + H))
    return Manifold.batch_boolean(parts, __import__("manifold3d").OpType.Add)

def to_trimesh(m):
    m = Manifold.compose([d for d in m.decompose() if d.volume() > 1.0])   # drop zero-volume slivers
    mesh = m.to_mesh()
    return trimesh.Trimesh(np.asarray(mesh.vert_properties)[:, :3], np.asarray(mesh.tri_verts), process=False)

def main():
    clip_stl, foc_stl = sys.argv[1], sys.argv[2]
    variant = sys.argv[3] if len(sys.argv) > 3 else "standard"
    H_UP = VARIANTS[variant]
    z_up = Z_LOWER + H_LOWER
    hook, _ = hook_profile()

    lower = half(Z_LOWER, H_LOWER, (Z_LOWER, Z_LOWER + H_LOWER + STEP), hook)

    upper = half(z_up, H_UP, (z_up + STEP + CHAMFER, z_up + H_UP), hook)
    a_split = -DLAP - DGAP   # S2 side is tongue in the lower half-height -> stay clear of neighbour's flange
    upper += tri_ring(-180 + DGAP/2, a_split, z_up + STEP)
    upper += tri_ring(a_split - 0.5, -DGAP/2, z_up + STEP, R_TONGUE)

    # focuser half: swap in the original focuser cut-out + collar
    f = trimesh.load(foc_stl)
    fm = Manifold(trimesh_to_mesh(f))
    win_cut = prism(sector(R_IN - 1, 130, *FOC_WEDGE), FOC_Z, 400)
    win_keep = prism(sector(R_IN - 1, 130, FOC_WEDGE[0] - 1, FOC_WEDGE[1] + 1), FOC_Z - 2, 400)
    focuser = (upper - win_cut) + (fm ^ win_keep)

    out = {}
    for name, m in [("lower_half", lower), ("upper_half_plain", upper), ("upper_half_focuser", focuser)]:
        t = to_trimesh(m); out[name] = t
        t.export(f"{name}_{variant}.stl" if name != "lower_half" else "lower_half.stl")
    return out

def trimesh_to_mesh(t):
    from manifold3d import Mesh
    return Mesh(vert_properties=np.asarray(t.vertices, dtype=np.float32),
                tri_verts=np.asarray(t.faces, dtype=np.uint32))

if __name__ == "__main__":
    out = main()
    for k, t in out.items():
        print(k, "watertight", t.is_watertight, "vol cm3", round(t.volume / 1000, 1),
              "extents", np.round(t.extents, 1), "bodies", len(t.split(only_watertight=True)))
