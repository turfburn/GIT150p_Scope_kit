// SV241 (SVBONY SV241-lite power box) slide-on mount, 2026-12-06. Two parts, PETG:
//   shoe:  bolts to a tube-band boss with 2x M4 socket heads into the boss inserts (24 mm apart along the tube, the same
//          bolt pattern as the controller shoe, ctrl_shoe.scad). Closed end (arrows) toward the MIRROR end of the tube,
//          so the box rests on the stop when the scope points up.
//   cleat: 60-deg dovetail bar (the controller cleat's section), screwed to the SV241 with 2x M4 socket heads into the
//          box's own threaded holes (the author: M4, 20 mm centre to centre). The heads sit below the cleat's wide face.
// Lock (the author: "when it slides in it should catch/lock"): each cleat flank is a strip fixed at BOTH ends (a slot behind
// it) carrying a bump. The bump rides along the channel wall as the cleat goes in and drops into a pocket in the wall
// when the cleat meets the stop. Entry ramp 30 deg (easy in), exit ramp 45 deg (firm pull out). The pocket's exit face
// sits PRE short of the bump, so the strips stay slightly flexed: the 45-deg faces pull the cleat into the stop and
// centre it across (no rattle, no thumbscrew). Removal: pull the box firmly toward the open end.
// Rough numbers (E ~2 GPa, untested): strip ~34 N/mm per side, so ~25 N per side at full bump height; pull-out maybe
// ~60-80 N total, push-in ~30 N. Strain at full bump ~1.7 %. The box itself weighs a few N.
// Prints: shoe base down, cleat wide face down, both as modelled, no supports (60-deg flanks and slots).
// Local frame: x = across the slide, y = along it (shoe mouth at y 0, stop at the far end), z up from the shoe floor
// (= the cleat's wide face).
// @variant shoe:  -D which="shoe"
// @variant cleat: -D which="cleat"
which = "both";

// ---- dovetail (as lib/ctrl_case.scad, proven on the controller) ----
CL_A = 60; CL_H = 6.0; CL_W2 = 30;
CL_W1 = CL_W2 - 2*CL_H/tan(CL_A);            // 23.07
SH_C = 0.3;                                  // flank clearance (in x)
// ---- shoe ----
SH_HW = 5.0;                                 // wall height above the floor (cleat stands 1.0 proud)
SH_F = 6.4;                                  // floor: M4 socket head (4.0) below the floor top, 2.2 plastic under it
SH_WALL = 5.0;                               // wall at the floor, outside the channel
SH_W = CL_W2 + 2*SH_C + 2*SH_WALL;           // 41.6
SH_L = 50; SH_STOP = 4;
SH_BOLT = [SH_L/2 - 12, SH_L/2 + 12];        // M4 into the boss inserts, 24 mm along the tube
SH_SEAT = 2.2;
// ---- cleat ----
CL_L = SH_L - SH_STOP;                       // 46: flush with the shoe mouth when home
CL_SC = CL_L/2;                              // screw pattern centre
CL_SCREW = [CL_SC - 10, CL_SC + 10];         // the author: M4, 20 mm c-c, on the cleat centre line
CL_CB_D = 7.8; CL_CLAMP = 2.0;               // M4 socket head counterbore; plastic under the head
// ---- lock ----
ST_T = 1.6;                                  // strip thickness (in x) between the flank and its slot
ST_SW = 1.2;                                 // slot width
ST_L = 30;                                   // slot length (strip free length between its fixed ends)
BUMP_H = 0.8;                                // bump height above the flank (in x)
BUMP_F = 3.0;                                // bump top flat length
A_IN = 30; A_OUT = 45;                       // entry (leading, +y) and exit (trailing, -y) ramp angles from the flank
PRE = 0.3;                                   // pocket exit face shifted +y by this: strips stay ~0.3 flexed when home
BUMP_Y = CL_SC;                              // bump flat centre along the cleat (= along the shoe when home)
echo(str("SV241_MOUNT: shoe ", SH_W, " x ", SH_L, " x ", SH_F + SH_HW, ", bolts y ", SH_BOLT, "; cleat ", CL_W2, "/", CL_W1,
         " x ", CL_H, " x ", CL_L, ", M4 at y ", CL_SCREW, " (screw length = ", CL_CLAMP, " + thread depth in the box)",
         "; strip ", ST_T, " x ", ST_L, ", bump ", BUMP_H));

module cl_sec(c=0) { polygon([[-CL_W2/2 - c, 0], [CL_W2/2 + c, 0], [CL_W1/2 + c, CL_H], [-CL_W1/2 - c, CL_H]]); }
module along(y0, y1) { translate([0, y1, 0]) rotate([90, 0, 0]) linear_extrude(y1 - y0) children(); }
module xslice(y) { translate([0, y + 0.005, 0]) rotate([90, 0, 0]) linear_extrude(0.01) children(); }
// band on the +x flank, from the flank (grown by a) out to grown by b, over z (z0..z1)
module flank_band(a, b, z0=0, z1=CL_H) {
    t = tan(CL_A);
    polygon([[CL_W2/2 + a - z0/t, z0], [CL_W2/2 + b - z0/t, z0], [CL_W2/2 + b - z1/t, z1], [CL_W2/2 + a - z1/t, z1]]);
}
// bump (or pocket, grown by g) on the +x flank: ramps up from y0 over the entry/exit lengths to height h
module bump(h, g=0, yshift=0) {
    yo = BUMP_Y - BUMP_F/2 + yshift; yi = BUMP_Y + BUMP_F/2;   // flat from yo to yi
    lo = h/tan(A_OUT); li = h/tan(A_IN);
    hull() { xslice(yo - lo - g) flank_band(-0.2, 0.01); xslice(yo) flank_band(-0.2, h + g); }
    hull() { xslice(yo) flank_band(-0.2, h + g); xslice(yi) flank_band(-0.2, h + g); }
    hull() { xslice(yi) flank_band(-0.2, h + g); xslice(yi + li + g) flank_band(-0.2, 0.01); }
}

module cleat() {   // wide face on z 0 (in the shoe, prints on it), box side at z CL_H; y 0 .. CL_L
    difference() {
        union() {
            intersection() {
                along(0, CL_L) cl_sec();
                // corner chamfers in plan (eases it into the shoe mouth)
                translate([0, 0, -1]) linear_extrude(CL_H + 2) polygon([[-20, 2], [-CL_W2/2 + 2, 0], [CL_W2/2 - 2, 0], [20, 2],
                    [20, CL_L - 2], [CL_W2/2 - 2, CL_L], [-CL_W2/2 + 2, CL_L], [-20, CL_L - 2]]);
            }
            for (m = [0, 1]) mirror([m, 0, 0]) bump(BUMP_H);
        }
        // slots behind the flank strips, fixed at both ends
        for (m = [0, 1]) mirror([m, 0, 0])
            along(BUMP_Y - ST_L/2, BUMP_Y + ST_L/2) flank_band(-ST_T - ST_SW, -ST_T, -1, CL_H + 1);
        // M4 to the box: clearance through, socket head below the wide face
        for (y = CL_SCREW) translate([0, y, 0]) {
            translate([0, 0, -1]) cylinder(d=4.4, h=CL_H + 2, $fn=28);
            translate([0, 0, -1]) cylinder(d=CL_CB_D, h=1 + CL_H - CL_CLAMP, $fn=36);
        }
    }
}

module shoe() {   // floor top at z 0, base to -SH_F, walls to SH_HW; channel open at y 0, stop at y SH_L
    difference() {
        hull() {   // body, 0.4 bed chamfer, 0.6 top chamfer
            translate([0, SH_L/2, -SH_F]) linear_extrude(0.01) offset(2.6) offset(-3) square([SH_W, SH_L], center=true);
            translate([0, SH_L/2, -SH_F + 0.4]) linear_extrude(SH_F + SH_HW - 1.0) offset(3) offset(-3) square([SH_W, SH_L], center=true);
            translate([0, SH_L/2, SH_HW - 0.01]) linear_extrude(0.01) offset(2.4) offset(-3) square([SH_W, SH_L], center=true);
        }
        // channel: the cleat section + clearance, open through the top
        along(-1, SH_L - SH_STOP) union() {
            cl_sec(SH_C);
            translate([-CL_W1/2 - SH_C, CL_H - 0.01]) square([CL_W1 + 2*SH_C, 5]);
        }
        hull() {   // mouth flare
            xslice(-0.01) offset(delta=1.5) cl_sec(SH_C);
            xslice(1.5) cl_sec(SH_C);
        }
        // lock pockets: the bump + SH_C, exit face PRE further in (+y), so the strips stay preloaded when home
        for (m = [0, 1]) mirror([m, 0, 0]) translate([SH_C, 0, 0]) bump(BUMP_H, 0.2, PRE + SH_C + 0.2);   // +SH_C +g: the centred cleat's bumps press PRE into the exit faces
        // M4 bolts to the boss: socket heads below the floor top
        for (s = SH_BOLT) translate([0, s, 0]) {
            translate([0, 0, -SH_F - 1]) cylinder(d=4.5, h=SH_F + 2, $fn=28);
            translate([0, 0, -SH_F + SH_SEAT]) cylinder(d=8.5, h=10, $fn=40);
        }
        // arrows on the stop wall side tops: closed end -> mirror end of the tube
        for (sg = [-1, 1]) translate([sg*(CL_W2/2 + SH_C + SH_WALL/2), SH_L - 12, SH_HW - 0.4]) linear_extrude(1)
            polygon([[-1.2, -6], [1.2, -6], [1.2, 1], [2.2, 1], [0, 5], [-2.2, 1], [-1.2, 1]]);
    }
}

if (which == "shoe") translate([0, 0, SH_F]) shoe();
if (which == "cleat") cleat();
if (which == "both") { shoe(); color([0.8, 0.4, 0.2]) cleat(); }   // assembled, cleat home
