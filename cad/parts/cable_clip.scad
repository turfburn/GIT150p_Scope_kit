// Cable clip for the strut-stop pair's bridge bar (2026-11-19). Snaps onto the 3.5 (radial) x 6 (along the tube) half-ring
// that joins the two strut stops (strut_stop_pair.scad: bridge_t 3.5, bridge_h 6), and holds the camera USB cord (5.5)
// running ALONG the tube toward the back, outboard of the bar, so the cord's weight and drag go to the strut ring
// instead of the camera.
// Fit: push the clip onto the bar along the tube axis (from either face of the bar); the U's two jaws straddle the bar's
// inner and outer faces, the inner jaw flexes and its lip hooks the bar's far face (r2 2026-11-22: lip 0.9, jaw gap +0.05,
// width 12, inner jaw 1.3 freed by an inside slot; r1 popped off the bar). Then press the cord into the ring
// from the side (mouth faces along the bar). Keep clear of the "18.76" label (mid-span, outer face, 0.6 proud).
// Frame: x = radial (outward), y = along the tube axis, z = along the bar (print vertical, layers = x-y plane, so the
// flexing jaw and the ring's arms bend in-layer). Prints flat on z = 0, no supports. PETG.
// @variant single: -D which="single"
// @variant six:    -D which="six"
// @variant double: -D which="double"
include <../lib/params.scad>
include <../lib/common.scad>

which = "single";
BAR_T = 3.5;          // bar radial thickness (strut_stop_pair bridge_t). STAND-IN as printed: caliper it
BAR_H = 6.0;          // bar height along the tube (bridge_h)
GAP_C = 0.05;         // jaw gap = BAR_T + GAP_C (r2 2026-11-22: was 0.2, clips rocked off the bar)
CABLE_D = 5.5;        // the author: the main camera cord
RING_C = 0.3;         // ring bore = CABLE_D + RING_C
MOUTH = 4.4;          // ring mouth (~80 % of the cord: push-in snap)
W = 12;               // clip width along the bar (print height). r2: was 10 (more resistance to twisting off)
JT = 1.8;             // outer jaw thickness (rigid: tied to the ring)
JTI = 1.3;            // inner (flexing) jaw thickness. r2: was 1.8 (1.2 at the old root notch); thinner + longer so the deeper lip snaps on at ~3.7 % strain
LIP = 0.9;            // hook on the inner jaw over the bar's far face. r2: was 0.5 (popped off)
CLR_Y = 0.1;          // bar-to-web clearance along the tube (lip seats this close). r2: was 0.15
SLOT_Y0 = 1.0;        // r2: slot frees the inner jaw down into the web from here (longer flex, no root notch)
WEB = 1.8;            // U base thickness (sits on the bar's near face)
RT = 1.8;             // ring wall

g = BAR_T + GAP_C;
JL = BAR_H + CLR_Y + LIP + 0.6;                  // jaw length from the web: bar + clearance + lip + lead-in
rb = (CABLE_D + RING_C)/2;
RX = g + JT + rb + 0.4;                         // ring centre x (outboard of the outer jaw; 0.4 web between)
RY = WEB + JL/2;                                // ring centre along the tube, mid-jaw
echo(str("CABLE_CLIP: jaw gap ", g, ", lip ", LIP, ", inner jaw ", JTI, " free length ", WEB + JL - SLOT_Y0, ", jaw length ", JL, ", ring bore ", 2*rb, " mouth ", MOUTH, ", width ", W));

// bar occupies x 0..BAR_T, y WEB + CLR_Y .. WEB + CLR_Y + BAR_H (web at y 0..WEB, open toward +y)
module clip2d_grip() {
    difference() {
        translate([-JTI, 0]) square([g + JTI + JT, WEB + JL]);
        translate([0, WEB]) square([g, JL + 1]);
        translate([0, SLOT_Y0]) square([0.6, WEB - SLOT_Y0 + 0.01]);   // inner-jaw relief slot (inside, under the bar edge)
    }
    // lip on the inner jaw (x < 0 side): hooks the bar's far face, 45-deg lead-in toward the tip
    // flat catch face square to the bar's far face, 45-deg lead-in to the tip
    yb = WEB + CLR_Y + BAR_H;
    polygon([[0, yb], [LIP, yb], [LIP, yb + 0.1], [0, yb + 0.1 + LIP]]);
}
module clip(rings=1) {
    difference() {
        union() {
            linear_extrude(W) clip2d_grip();
            for (k = [0:rings - 1]) translate([RX + k*(2*rb + RT), 0, W/2]) rotate([-90, 0, 0])
                cylinder(r=rb + RT, h=WEB + JL, $fn=48);                        // ring body along y (the tube axis)
            translate([g, 0, 0]) cube([RX + (rings - 1)*(2*rb + RT) - g, WEB + JL, W]);   // tie the ring(s) to the outer jaw
        }
        for (k = [0:rings - 1]) translate([RX + k*(2*rb + RT), -1, W/2]) rotate([-90, 0, 0]) {
            cylinder(r=rb, h=WEB + JL + 2, $fn=48);
            translate([-MOUTH/2, -(rb + RT + 1), 0]) cube([MOUTH, rb + RT + 1, WEB + JL + 2]);   // mouth toward +z (up as printed)
        }
        for (k = [0:rings - 1]) translate([RX + k*(2*rb + RT), -1, W]) rotate([-90, 0, 0])   // mouth lead-in chamfer
            linear_extrude(WEB + JL + 2) polygon([[-MOUTH/2 - 1.2, -0.01], [MOUTH/2 + 1.2, -0.01], [MOUTH/2, 1.2], [-MOUTH/2, 1.2]]);
    }
}
if (which == "single") clip(1);
if (which == "double") clip(2);
if (which == "six") for (i = [0:5]) translate([(i % 3)*22, floor(i/3)*20, 0]) clip(1);
