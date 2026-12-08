// Vented, light-tight back cover for the Virtuoso GTi 150P mirror cell (2026-12-01, DRAFT r6, the author's brief).
// Replaces a solid cap (TinManOZ thing:6785140) so the mirror can still breathe. Print in PETG-GF (CFS slot 4).
//
// How it works:
//   - Skirt drops into the cell's back ring (ID 130.5 mm, 6 mm thick: The author 12-01). Three tangential spring strips
//     with hook bumps catch behind the ring's far face. Strips are cut along the circumference (long, stiff in-layer
//     bending), not as short vertical tabs (would bend across layer lines in GF). r4: strips held at both ends.
//   - Lip: rests on the ring's back face between the knob pairs; cut back to the skirt over KNOB_HALF either side of
//     each knob pair, so the collimation knobs stay clear with finger room.
//   - r3 (2026-12-02, the author): THREE PARTS, three 5 mm gyroid layers, each rotated 30 deg to the last, with 1 mm air
//     gaps between them. Rotation kinks the gyroid's straight axial channels; the gaps let air spread sideways between
//     layers. Ray model, 15 % x 3 x 5 mm at 0/30/60 deg (no gaps modelled): <= ~0.2 % at every angle (vs 9 % on axis
//     for one 15 mm block of 20 %). Layers are 20 % here (the author chose 20 %; denser blocks more).
//       A  = the frame's own bottom layer (z -SK_L .. -SK_L+LAY), gyroid at the frame's print orientation (0 deg).
//       B, C = snap-in discs: a solid rim (RIM) with a 1 mm spacer ring below, 5 mm of gyroid inside. One key notch
//       (KEY_A) fixes each disc's angle in the bore. Their gyroid angle (30 / 60 deg) is set by the PLATE SCRIPT: it
//       bakes a rotation into each disc mesh, and the slicer lays gyroid on the object's own axes.
//       Each disc snaps in with 3 rim strips held at both ends (as the shroud cap r3), bumps into a groove in the bore.
//     THE GYROID IS MADE BY THE SLICER: every part is solid; the plate script adds modifiers (sparse gyroid 20 %,
//     0 walls, 0 top/bottom shells) over the vent volumes.
//
// Frame: z = 0 at the ring's back face, +z away from the scope. Frame prints skirt down (this frame + SK_L).
// Discs print gyroid face down, spacer up (disc frame flipped). No supports.
// Knob angles: pairs at 0 / 120 / 240 deg; clips between them (60 / 180 / 300), as on TinManOZ's cover.
// @variant default: -D which="part"
// @variant vent:    -D which="vent"
// @variant fit:     -D which="fit"
// @variant disc_b:      -D which="disc_b"
// @variant disc_c:      -D which="disc_c"
// @variant disc_vent:   -D which="disc_vent"
// vent / disc_vent = modifier volumes (export only; never print). fit = skirt + lip + clips only, to try first.

which = "part";
$fn = 240;

// ---- measured / derived ----
RING_ID = 130.5;          // measured (the author 12-01): cell back ring inner diameter
RING_T  = 6.2;            // measured (the author 12-04, on the scope): ring thickness 6.16-6.2 (12-01 said 6.0)
FIT_C   = 0.30;           // radial clearance skirt <-> ring. r5: back to 0.30 (the author 12-04: 0.10 much too tight;
                          // the r3 0.30 ring re-checked is a good fit, its wobble was the snaps not holding)
R_SK_O  = RING_ID / 2 - FIT_C;   // 64.95
SK_T    = 2.0;            // skirt / spring-strip thickness
R_SK_I  = R_SK_O - SK_T;
SK_L    = 10.0;           // skirt depth below the ring face
R_CORE  = R_SK_I - 1.6;   // vent core under the deck; the gap lets the strips flex inward
R_LIP   = 67.5;           // lip outer radius (2.25 mm over the ring face) between knob pairs
LIP_T   = 2.0;
DECK_T  = 3.0;            // solid deck (annulus R_TOWER..R_LIP) above the ring face
R_TOWER = 54.0;           // ~12 mm finger room to knobs at r >= ~66 (TinManOZ notch radius)
TW      = 1.6;            // tower wall; bore radius R_B = R_TOWER - TW
R_B     = R_TOWER - TW;
LAY     = 5.0;            // each gyroid layer (the author 12-02)
GAP     = 1.0;            // air gap under each disc (its spacer ring)
SEAT_W  = 1.2;            // solid seat ring in layer A, under the discs' rims (also blocks the bore slit)
TOWER_H = -SK_L + 3 * LAY + 2 * GAP;   // 7.0 above the ring face; total 17 (was 15 one-piece)
// discs
DC      = 0.25;           // STAND-IN radial clearance disc <-> bore
R_D     = R_B - DC;
RIM     = 1.6;            // disc rim
D_SLOT  = 0.8;            // slot behind each rim strip
D_ARC   = 34;             // rim strip length (fixed both ends); strain ~12*(BH-DC)*RIM/D_ARC^2 = 0.6 %
BH      = 0.6;            // STAND-IN bump height (passes the bore with BH - DC = 0.35 deflection)
BF      = 1.0;            // bump flat
GD      = 0.5;            // groove depth in the bore (bump tip clears the floor by 0.15)
KEY_A   = 90;             // key rib in the bore / notch in each disc
KEY_W   = 1.6; KEY_D = 0.8;
STRIPS_B = [0, 120, 240];
STRIPS_C = [60, 180, 300];      // offset from B so the strip slots don't stack
KNOB_ANG = [0, 120, 240];
KNOB_HALF = 20;           // deg either side of a knob pair: lip removed (TinManOZ notch ~13 deg half + finger room)
CLIP_ANG = [60, 180, 300];
// r4 (12-03, the author: r1-r3 one-end strips "not strong enough/functional"; the shroud cap r3 both-ends strip works):
// each strip is held at BOTH ends, the slot above it runs 45 deg through the wall (no bridge when printed skirt
// down), and the bump sits over the strip's middle. Strain ~12*(BUMP-FIT_C)*SK_T/CLIP_ARC^2 = 0.6 % (cap r3: 0.7 %).
CLIP_ARC = 42;            // strip length between its fixed ends (mm)
SLOT_W  = 0.8;            // slot width normal to its 45-deg faces
// r6 (12-04, the author): the old clips caught ~1.3-1.5 mm below the ring's far face (the author: ring measured 6.16-6.2 on
// the scope; old snap-to-landing 7.5), so nothing pulled the lip down and the cover slid/tilted. The catch is now a
// RAMP centred on the measured far face: the ring corner rests part-way up it with the strip still preloaded, which
// pulls the lip down onto the ring and takes up +-0.43 mm of depth tolerance instead of leaving play.
FAR_Z   = -RING_T;        // ring far face, below the lip landing
BUMP    = 0.80;           // radial bump height: interference BUMP - FIT_C = 0.50
CATCH_A = 30;             // ramp face angle from the axis (r4/r5: 55, a hook). 30 deg: 1.39 mm axial over 0.8 radial
RAMP_L  = BUMP / tan(CATCH_A);
// ring corner touches the ramp where it stands FIT_C (no preload) .. BUMP (full) proud of the skirt; centre the far
// face at (FIT_C + BUMP) / 2 proud -> 0.25 mm preload at nominal
BUMP_Z0 = FAR_Z + (FIT_C + BUMP) / 2 / tan(CATCH_A);   // ramp top, at the skirt face (-5.25)
STRIP_TOP = BUMP_Z0 + 0.2;       // slot bottom at the skirt's OUTER face, just above the ramp; the slot rises
                                 // inward, so the strip is SK_T taller at the inner face
VENT_EPS = 0.6;           // modifier overshoot past an open face

function deg(mm, r) = mm / r * 180 / PI;

module sector(a0, a1, r) {   // 2D pie wedge, a0 < a1, degrees
  n = max(2, ceil((a1 - a0) / 2));
  polygon(concat([[0, 0]], [for (i = [0:n]) r * [cos(a0 + (a1 - a0) * i / n), sin(a0 + (a1 - a0) * i / n)]]));
}
module ring(ro, ri, h) { difference() { cylinder(r = ro, h = h); translate([0, 0, -1]) cylinder(r = ri, h = h + 2); } }

module lip() {
  difference() {
    union() {
      cylinder(r = R_LIP - LIP_T, h = LIP_T);
      cylinder(r1 = R_LIP - LIP_T, r2 = R_LIP, h = LIP_T);   // 45-deg outer underside (printed skirt-down)
    }
    translate([0, 0, -1]) cylinder(r = R_B, h = LIP_T + 2);   // r3: lip is a ring (it capped the bore as a disc)
    for (a = KNOB_ANG) translate([0, 0, -1]) linear_extrude(LIP_T + 2) difference() {
      sector(a - KNOB_HALF, a + KNOB_HALF, R_LIP + 5);
      circle(r = R_SK_O);
    }
  }
}

SV = SLOT_W * sqrt(2);    // slot height along z
module slot2d() {          // 45-deg band: bottom face through (R_SK_O, STRIP_TOP), z rises 1 per 1 inward
  e = 1.5;
  polygon([[R_SK_O + e, STRIP_TOP - e], [R_SK_I - e, STRIP_TOP + SK_T + e],
           [R_SK_I - e, STRIP_TOP + SK_T + e + SV], [R_SK_O + e, STRIP_TOP - e + SV]]);
}
module skirt() {
  difference() {
    translate([0, 0, -SK_L]) ring(R_SK_O, R_SK_I, SK_L + 0.01);
    for (a = CLIP_ANG) let(da = deg(CLIP_ARC, R_SK_O)) {
      rotate([0, 0, a - da / 2]) rotate_extrude(angle = da) slot2d();
      for (s = [-1, 1])   // round slot ends (stress relief)
        rotate([0, 0, a + s * da / 2]) translate([R_SK_I - 1, 0, STRIP_TOP + SV / 2 + SK_T / 2])
          rotate([0, 90, 0]) cylinder(d = SV + 0.2, h = SK_T + 2, $fn = 24);
    }
  }
}

module bumps() {   // on each strip's outer face, over its middle 70 %
  flat = 1.0;
  for (a = CLIP_ANG) {
    da = deg(CLIP_ARC, R_SK_O) * 0.7;
    rotate([0, 0, a - da / 2]) rotate_extrude(angle = da)
      polygon([[R_SK_O - 0.01, BUMP_Z0], [R_SK_O + BUMP, BUMP_Z0 - BUMP / tan(CATCH_A)],
               [R_SK_O + BUMP, BUMP_Z0 - BUMP / tan(CATCH_A) - flat],
               [R_SK_O - 0.01, BUMP_Z0 - BUMP / tan(CATCH_A) - flat - BUMP]]);  // 45-deg lead-in below
  }
}

z_a  = -SK_L + LAY;                       // top of layer A = where disc B's spacer sits
z_db = z_a;  z_dc = z_a + GAP + LAY;      // disc bottoms (spacer bottoms) in the frame
function zg(zd) = zd + GAP + LAY / 2;     // groove / bump centre for a disc whose bottom is at zd

module groove2d(r, zc, depth, flat) {     // symmetric 45-deg trapezoid, opening at radius r, pointing outward
  polygon([[r - 0.01, zc - flat / 2 - depth], [r + depth, zc - flat / 2], [r + depth, zc + flat / 2],
           [r - 0.01, zc + flat / 2 + depth]]);
}

module body() {
  difference() {
    union() {
      skirt();
      bumps();
      translate([0, 0, -SK_L]) cylinder(r = R_CORE, h = LAY);            // layer A (slicer: gyroid, seat ring solid)
      translate([0, 0, z_a - 0.01]) ring(R_CORE, R_B, -z_a + 0.02);    // solid annulus under the deck
      lip();
      ring(R_SK_O, R_B, DECK_T);                                         // deck
      ring(R_TOWER, R_B, TOWER_H);                                       // tower wall
      rotate([0, 0, KEY_A]) translate([R_B - KEY_D, -KEY_W / 2, z_a - 0.01])   // key rib
        cube([KEY_D + 0.02, KEY_W, TOWER_H - z_a + 0.01]);
    }
    for (zd = [z_db, z_dc]) rotate_extrude() groove2d(R_B, zg(zd), GD + 0.01, BF + 0.4);
  }
}

// Modifier for the frame: layer A, open bottom, open top, open side toward the strip gap; seat ring left solid.
module vent() {
  difference() {
    translate([0, 0, -SK_L - VENT_EPS]) cylinder(r = R_CORE + VENT_EPS, h = LAY + 2 * VENT_EPS);
    translate([0, 0, -SK_L - 2]) ring(R_B + 0.01, R_B - SEAT_W, LAY + 4);
    translate([0, 0, z_a]) ring(R_CORE + 1, R_B, 5);                     // not into the solid annulus
  }
}

// ---- discs (disc frame: z = 0 at the spacer bottom; gyroid GAP .. GAP + LAY) ----
module disc(strips) {
  da = deg(D_ARC, R_D);
  difference() {
    union() {
      ring(R_D, R_D - RIM, GAP + 0.01);                                  // spacer ring
      translate([0, 0, GAP]) cylinder(r = R_D, h = LAY);                 // gyroid layer + rim (slicer)
      for (a = strips) rotate([0, 0, a - da * 0.35]) rotate_extrude(angle = da * 0.7)   // bumps, middle 70 %
        polygon([[R_D - 0.01, GAP + LAY / 2 - BF / 2 - BH], [R_D + BH, GAP + LAY / 2 - BF / 2],
                 [R_D + BH, GAP + LAY / 2 + BF / 2], [R_D - 0.01, GAP + LAY / 2 + BF / 2 + BH]]);
    }
    for (a = strips) rotate([0, 0, a - da / 2]) rotate_extrude(angle = da)    // slot behind the strip
      translate([R_D - RIM - D_SLOT, -1]) square([D_SLOT, GAP + LAY + 2]);
    rotate([0, 0, KEY_A]) translate([R_D - RIM - 0.4, -(KEY_W + 0.4) / 2, -1])    // key notch
      cube([RIM + 1, KEY_W + 0.4, GAP + LAY + 2]);
  }
}
module disc_vent() {   // gyroid inside the rim; open both faces
  translate([0, 0, GAP - VENT_EPS]) cylinder(r = R_D - RIM, h = LAY + 2 * VENT_EPS);
}
module disc_print() { translate([0, 0, GAP + LAY]) mirror([0, 0, 1]) children(); }

module fit() {   // skirt + lip + clips only, short: try the ring fit first
  intersection() {
    difference() { body(); translate([0, 0, -SK_L - 1]) cylinder(r = R_SK_I - 0.01, h = SK_L + TOWER_H + 2); }
    translate([0, 0, -SK_L - 1]) cylinder(r = R_LIP + 5, h = SK_L + 1 + LIP_T);
  }
}

echo(str("MIRROR_VENT r3: total ", SK_L + TOWER_H, " mm, bore D ", 2 * R_B, ", disc D ", 2 * R_D,
         ", disc gyroid D ", 2 * (R_D - RIM), ", grooves at z ", zg(z_db), " / ", zg(z_dc), ", tower top ", TOWER_H));
assert(abs(z_dc + GAP + LAY - TOWER_H) < 0.01, "disc C top flush with the tower");

// Plate orientation: frame skirt down; discs gyroid face down.
if (which == "part") translate([0, 0, SK_L]) body();
else if (which == "vent") translate([0, 0, SK_L]) vent();
else if (which == "fit") translate([0, 0, SK_L]) fit();
else if (which == "disc_b") disc_print() disc(STRIPS_B);
else if (which == "disc_c") disc_print() disc(STRIPS_C);
else if (which == "disc_vent") disc_print() disc_vent();
echo(str("MIRROR_VENT r6 catch: ramp z ", BUMP_Z0, " .. ", BUMP_Z0 - RAMP_L, "; ring far face held from z ",
         BUMP_Z0 - FIT_C / tan(CATCH_A), " to ", BUMP_Z0 - RAMP_L, " (nominal ", FAR_Z, "); slot bottom ", STRIP_TOP));
assert(BUMP_Z0 - RAMP_L - 1.0 - BUMP > -SK_L + 0.5, "bump fits on the strip");
assert(STRIP_TOP + SK_T + SLOT_W * sqrt(2) < -0.4, "slot clears the deck");
