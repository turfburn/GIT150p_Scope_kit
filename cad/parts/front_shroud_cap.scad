// Snap cap for the front light shroud (2026-11-29, DRAFT r1). Leave the shroud on the scope and close the front.
// Snaps over the shroud's front stiffening bead (front_shroud.scad: +BEAD_W radial, BEAD_H tall, 45-deg underside).
//   - Top disc: sits on the shroud's front rim face (the seal face, r r_in(L) .. bead outer).
//   - Inner plug ring: drops just inside the shroud mouth: centres the cap and makes a light/dust labyrinth.
//   - Skirt: follows the bead's 5-deg flare with SK_C clearance. r3: six spring strips (fixed at both ends) in its lower
//     band carry a catch lip CATCH deep that hooks under the bead's 45-deg underside. The lip has a 45-deg lead-in
//     below, so it pushes on and pulls off (45-deg release, no latch to break). r1's continuous lip did not go on.
//   - Pull tab on the skirt for removal.
// All fits are STAND-IN until the fit_ring prints and is tried on the printed shroud.
// Frame: z = 0 at the shroud's front rim face, +z away from the scope. Print: disc down on the bed, skirt up. The
// lip's upper flank is a 45-deg overhang as printed: no supports.
// @variant cap:      -D which="cap"
// @variant fit_ring: -D which="fit_ring"
// @variant cap150:      -D which="cap" -D S_L=150 -D S_DRAFT=1.5
// @variant fit_ring150: -D which="fit_ring" -D S_L=150 -D S_DRAFT=1.5
// @variant mask:        -D which="mask" -D TOP_T=3
// @variant mask150:     -D which="mask" -D TOP_T=3 -D S_L=150 -D S_DRAFT=1.5
// mask (11-29, the author: snap-on Bahtinov): the same cap, 3 mm disc (as the stock mask plate), with the open slot pattern
// of the author's working mask (reference/bahtinov/bahtinov_mask.STL, mid-plate section, r < MASK_R) cut through it.
// At the shroud front the star beam is still the 150 mm aperture, so the pattern needs no scaling.

which = "cap";

// ---- shroud geometry (KEEP IN SYNC with parts/front_shroud.scad) ----
RING_R = 85.0; RIM_W = 5.0; S_WALL = 1.2; S_L = 200; S_DRAFT = 5; BEAD_W = 2.0; BEAD_H = 6.0;
function s_rin(z) = RING_R + RIM_W - S_WALL + z * tan(S_DRAFT);       // shroud inside radius, shroud frame
function s_rout(zc) = s_rin(S_L + zc) + S_WALL + BEAD_W;                // bead outer radius at cap z (zc <= 0)
function s_rmouth(zc) = s_rin(S_L + zc);                                // shroud inside radius at cap z
BEAD_Z0 = -BEAD_H;                       // bead underside meets its outer face here (cap frame)
BEAD_ZW = -BEAD_H - BEAD_W;              // bead underside meets the wall (45 deg)

// ---- cap ----
TOP_T   = 1.6;     // disc thickness
SK_T    = 1.6;     // skirt wall (radial, outside the clearance)
// r2 (2026-12-02, the author: r1 "too tight/small to snap over"). r1 was a continuous lip on a stiff GF hoop (had to
// stretch 1.2 mm on the diameter) with 0.15 skirt AND 0.15 plug clearance pinching the wall + bead (0.3 total play;
// the shroud prints bead-on-bed, so elephant foot sits right at the rim). r2: looser fits, root relief, and the lip
// only on 6 tangential spring strips (long in-layer bending, ~0.2 % strain at full catch) - nothing stretches.
SK_C    = 0.40;    // STAND-IN skirt clearance to the bead (was 0.15)
PLUG_C  = 0.50;    // STAND-IN plug clearance inside the mouth (was 0.15; plug only centres + baffles)
ROOT_R  = 0.8;     // 45-deg relief in the skirt root for the bead's first-layer flare
CATCH   = 0.6;     // STAND-IN catch depth: lip tip inside the bead outer face (now on flexing strips)
LIP_IN  = 1.2;     // 45-deg lead-in height below the lip tip
N_CLIP  = 6;       // spring strips, at 30 + k*60 deg (pull tab at 0)
// r3 (2026-12-02, the author on the r2 fit ring: diameter good; strips "very flexible, minimal hold", didn't catch, some
// cracked). r2 strips were cantilevers whose first layers bridged a horizontal slot (printed disc-down). r3: each
// strip is held at BOTH ends (fixed-fixed: ~50x stiffer than r2 at the same strain), and the slot above it runs at
// 45 deg through the wall (strip underside is a 45-deg overhang as printed, no bridge), with round ends.
// Strain at full catch ~ 12*CATCH*SK_T/CLIP_ARC^2 = 0.7 % (in-layer bending).
CLIP_ARC = 40;     // strip length between its two fixed ends (mm); the lip covers its middle LIP_FR
LIP_FR  = 0.7;
SLOT_W  = 0.8;     // slot width normal to its 45-deg faces
STRIP_H = 4.0;     // strip height at the skirt's inner face (2.4 at the outer face, the slot is slanted)
PLUG_H  = 3.0;     // inner plug ring depth into the mouth
PLUG_T  = 1.2;
TAB_W   = 14; TAB_L = 6;   // pull tab (tangential width, radial reach)
FIT_TOP = 3.0;     // fit_ring: a 3 mm wide flange instead of the full disc

MASK_R  = 77;      // the stock mask's slots end at r ~76; its solid rim + the cap disc cover the rest
MASK_C  = [86.09942627, 86.0994339];   // stock mask STL centre (bounding box)
$fn = 360;

z_tip = BEAD_Z0 - SK_C*sqrt(2) - CATCH;           // lip tip height: under the 45-deg underside, offset by the clearance
r_tip = s_rout(BEAD_Z0) - CATCH;                    // lip tip radius
z_bot = z_tip - LIP_IN;                              // skirt bottom
r_sk  = s_rout(0) + SK_C;                            // skirt inside radius at z 0 (the skirt follows the 5-deg flare)
function sk_ri(z) = r_sk + z * tan(S_DRAFT);        // z <= 0 -> smaller
R_OUT = r_sk + SK_T;                                 // outer radius at the top

z_st  = z_bot + STRIP_H;                             // strip top at the skirt's inner face (slot bottom there)
SV    = SLOT_W * sqrt(2);                            // slot height along z
function deg(mm, r) = mm / r * 180 / PI;
CLIP_ANG = [for (k = [0:N_CLIP - 1]) 30 + k * 360 / N_CLIP];

module profile(full=true) {
    rf = s_rmouth(0) - PLUG_C - PLUG_T - FIT_TOP;
    // disc (or flange), z 0 .. TOP_T
    polygon([[full ? 0 : rf, 0], [R_OUT, 0], [R_OUT, TOP_T], [full ? 0 : rf, TOP_T]]);
    // skirt: inner face on the flare, outer face parallel; 45-deg relief at the root for the bead's first-layer flare
    polygon([[sk_ri(-ROOT_R) , -ROOT_R], [sk_ri(z_bot), z_bot], [sk_ri(z_bot) + SK_T, z_bot], [R_OUT, 0.01],
             [sk_ri(0) + ROOT_R, 0.01]]);
    // inner plug ring, following the mouth's flare
    polygon([[s_rmouth(0) - PLUG_C - PLUG_T, 0.01], [s_rmouth(0) - PLUG_C, 0.01],
             [s_rmouth(-PLUG_H) - PLUG_C, -PLUG_H], [s_rmouth(-PLUG_H) - PLUG_C - PLUG_T, -PLUG_H]]);
}
module lip2d() {   // catch lip: upper flank parallel to the bead underside (45 deg), lead-in below
    polygon([[sk_ri(z_tip + CATCH) + 0.01, z_tip + CATCH], [r_tip, z_tip], [sk_ri(z_bot) + 0.01, z_bot]]);
}
module sector(a0, a1, r) {
    n = max(2, ceil((a1 - a0) / 1));
    polygon(concat([[0, 0]], [for (i = [0:n]) r * [cos(a0 + (a1 - a0) * i / n), sin(a0 + (a1 - a0) * i / n)]]));
}
module clips_add() {   // the lip, over the middle LIP_FR of each strip
    for (a = CLIP_ANG) let(da = deg(CLIP_ARC, r_sk) * LIP_FR)
        rotate([0, 0, a - da / 2]) rotate_extrude(angle = da) lip2d();
}
module slot2d() {      // 45-deg band through the wall: z falls by 1 per 1 outward (as printed: rises outward)
    ri = sk_ri(z_st); e = 1.5;
    polygon([[ri - e, z_st + e], [ri + SK_T + e, z_st - SK_T - e],
             [ri + SK_T + e, z_st + SV - SK_T - e], [ri - e, z_st + SV + e]]);
}
module clips_cut() {   // slot over each strip; both strip ends stay joined to the skirt
    for (a = CLIP_ANG) let(da = deg(CLIP_ARC, r_sk), ri = sk_ri(z_st)) {
        rotate([0, 0, a - da / 2]) rotate_extrude(angle = da) slot2d();
        for (s = [-1, 1])   // round slot ends (stress relief): radial hole on the slot's mid-wall centre
            rotate([0, 0, a + s * da / 2]) translate([ri - 1, 0, z_st + SV / 2 - SK_T / 2])
                rotate([0, 90, 0]) cylinder(d = SV + 0.2, h = SK_T + 2, $fn = 24);
    }
}

module mask_holes2d() {
    difference() {
        circle(r=MASK_R);
        projection(cut=true) translate([-MASK_C[0], -MASK_C[1], -1.5]) import("../reference_stl/bahtinov_mask.STL");
    }
}
module cap(full=true) {
    difference() {
        union() {
            difference() { rotate_extrude() profile(full); clips_cut(); }
            clips_add();
            // pull tab: flat, flush with the disc, sticking out past the skirt
            translate([R_OUT - 1, -TAB_W/2, 0]) cube([TAB_L + 1, TAB_W, TOP_T]);
        }
        if (which == "mask") translate([0, 0, -1]) linear_extrude(TOP_T + 2) mask_holes2d();
    }
}

echo(str("SHROUD_CAP: ", which, ", OD ", 2*R_OUT, " (+tab ", TAB_L, "), bead OD ", 2*s_rout(0), " at the rim / ",
         2*s_rout(BEAD_Z0), " at its underside, lip tip d ", 2*r_tip, " at z ", z_tip, ", catch ", CATCH,
         ", skirt to z ", z_bot, ", strip top z ", z_st, ", skirt ID ", 2*r_sk, ", plug OD ",
         2*(s_rmouth(0) - PLUG_C), " in mouth ", 2*s_rmouth(0)));
assert(z_tip > BEAD_ZW - 0.5, "lip below the bead underside");
assert(z_st + SV < -ROOT_R - 0.5, "strip slot runs into the root relief");
assert(z_st - SK_T > z_tip + CATCH, "slot cuts into the lip flank at the outer face");

// print orientation: disc on the bed
mirror([0, 0, 1]) translate([0, 0, -TOP_T]) cap(which != "fit_ring");
