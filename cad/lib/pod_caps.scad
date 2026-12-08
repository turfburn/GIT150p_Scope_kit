// Button pod keycaps + knob, two-colour (2026-11-21, the author): glow-in-the-dark PLA body, black Rapid PLA+ icon inlaid
// flush in the top face (CC2 multi-material). Include AFTER pod.scad.
// Caps print FACE DOWN: the icon is the first ICON_T of the print (0.2 first layer + 3 x 0.16), so the colour change
// is only in those layers and the face is the smooth bed side. No supports: the stem post points up.
// Frame (as installed): cap centre at x = y = 0, z = 0 = deck top (= switch plate top), z up.
//
// Kailh Box geometry. Measured by the author 2026-11-21 (calipers, on his switch): stem box 6.48 x 6.48 outside, stem
// stands 3.98 above the housing top and goes flush when pressed (travel ~3.98), housing top ~6.73 above the plate
// shoulders ("hard to measure exactly"). Still STAND-IN (published MX numbers): cross 4.0 long, bars 1.17 / 1.31,
// cross 3.6 deep, the cap post (<= 5.5) fits inside the stem's box (inner opening not measured).
// The cap top stays at CAP_TOP (13.0, what the printed deck's shrouds were sized for).
SWB_HOUSE = 6.73;       // measured ~: housing top above the plate (switch shoulders sit on the deck top)
SWB_PROTRUDE = 3.98;    // measured: stem box top above the housing top, at rest
SWB_STEM = SWB_HOUSE + SWB_PROTRUDE;   // 10.71: stem (box + cross) top above the plate, at rest
SWB_TRAVEL = SWB_PROTRUDE;             // stem goes flush with the housing at full travel
SWB_BOX = 6.48;         // measured: stem box outside (square)
CROSS_L = 4.0; CROSS_W1 = 1.17; CROSS_W2 = 1.31; CROSS_DEPTH = 3.6;
CROSS_C = 0.05;         // per side, cap cross socket. Coupon tested 11-21 (the author): 0 tight, 0.05 good friction fit, 0.10 near loose.
POST_D = 5.3;           // STAND-IN: cap post, must fit inside the Box stem's wall (brief: <= 5.5)
CAP_CLR = 0.3;          // cap underside over the housing top at full travel (0.5 left the disc 1.79 thick)
// Skirt (2026-11-21, the author: "shoulders that run down into the cup"): the cap is a cup upside down that fills the deck's
// shroud ring (ID = cap d + 2 x SH_GAP: 26, STOP 30) and drops inside it. The printed deck is not changed.
// Light: the deck's glow windows (translucent light-grey PLA pipes) are arcs at r = d/2+0.4 .. d/2+1.7 under the gap,
// so the skirt stays slim and well inside the shroud: a ~1.1 ring of light shows round each cap, and the rest of the
// window lights the skirt from inside (glow PLA).
SK_CLR = 1.1;           // skirt outside -> shroud inner wall, per side = the visible light ring
SK_W = 1.0;             // skirt wall (2+ perimeters at 0.4)
SK_LOW = 2.0;           // skirt bottom above the deck top at full travel (glow windows below it)
SK_Z0 = SWB_TRAVEL + SK_LOW;                       // skirt bottom at rest (5.98)
function cap_od(d) = 2*(sh_ri(d) - SK_CLR);        // 23.8, STOP 27.8
function sk_ri(d) = cap_od(d)/2 - SK_W;            // 10.9, STOP 12.9
// The skirt inside must clear the switch's sloped top housing at SK_LOW above the plate: corners within sk_ri - 0.3,
// i.e. housing width <= HOUSE_MAX at 2 mm up. Measured (the author 11-21): housing ~15.5 square at the deck to ~11 at
// its top ~6 up, so ~14.0 at 2 mm: corners r 9.9, 1.0 clear of the skirt (0.6 even if the stem sits 0.73 lower).
HOUSE_MAX = (sk_ri(22) - 0.3)*sqrt(2);             // 14.99
ICON_T = 0.68;          // inlay depth = first layer 0.2 + 3 x 0.16 (CC2 0.16 process)
CAP_CH = 0.6;           // top-edge chamfer
ICON_FONT = "Liberation Sans:style=Bold";

CAP_Z0 = SWB_HOUSE + SWB_TRAVEL + CAP_CLR;         // disc underside (11.01)
CAP_T = CAP_TOP - CAP_Z0;                          // disc thickness (1.99)
POST_Z0 = SWB_STEM - CROSS_DEPTH;                  // post end sits on the stem base (7.11)
POCKET_TOP = SWB_STEM + 0.2;                       // pocket ceiling over the box top
NEED_POCKET = POCKET_TOP > CAP_Z0;                 // false with the measured stem: the box top stays below the disc
assert(CAP_T >= 1.8, "keycap disc too thin");
echo(str("POD_CAPS: disc ", CAP_Z0, "..", CAP_TOP, " (", CAP_T, " thick), post from ", POST_Z0,
         ", box top ", SWB_STEM, (NEED_POCKET ? " (pocket)" : " (below the disc, no pocket)"),
         ", underside over the housing at full travel ", CAP_CLR));
echo(str("POD_CAPS: skirt ", SK_Z0, "..", CAP_Z0, " (", SK_LOW, " over the deck at full travel), OD ", cap_od(22), " / ", cap_od(26),
         " in shroud ID ", 2*sh_ri(22), " / ", 2*sh_ri(26), ", wall ", cap_od(22)/2 - sk_ri(22), " / ", cap_od(26)/2 - sk_ri(26),
         ", shroud top ", SH_H, " (cap top at full travel ", CAP_TOP - SWB_TRAVEL, ")"));
echo(str("POD_CAPS: light ring ", SK_CLR, " per side; housing must be <= ", HOUSE_MAX, " wide at ", SK_LOW, " above the plate"));

module cross2d(c=CROSS_C) {
    square([CROSS_L + 2*c, CROSS_W2 + 2*c], center=true);
    square([CROSS_W1 + 2*c, CROSS_L + 2*c], center=true);
}
module cap_solid(kd) {
    d = cap_od(kd); ri = sk_ri(kd);
    difference() {
        union() {
            translate([0, 0, CAP_Z0]) cylinder(d=d, h=CAP_T - CAP_CH, $fn=96);
            translate([0, 0, CAP_TOP - CAP_CH]) cylinder(d1=d, d2=d - 2*CAP_CH, h=CAP_CH, $fn=96);
            translate([0, 0, SK_Z0]) difference() {                            // skirt, 0.4 chamfer at the bottom outside
                union() {
                    cylinder(d1=d - 0.8, d2=d, h=0.4, $fn=96);
                    translate([0, 0, 0.4]) cylinder(d=d, h=CAP_Z0 - SK_Z0 - 0.4 + 0.01, $fn=96);
                }
                translate([0, 0, -1]) cylinder(r=ri, h=CAP_Z0 - SK_Z0 + 1, $fn=96);
            }
            translate([0, 0, POST_Z0]) cylinder(d=POST_D, h=CAP_Z0 - POST_Z0 + 0.01, $fn=48);
        }
        if (NEED_POCKET) translate([0, 0, CAP_Z0 - 0.01]) difference() {      // pocket round the stem's box
            cylinder(d=SWB_BOX*sqrt(2) + 0.6, h=POCKET_TOP - CAP_Z0 + 0.01, $fn=64);   // clears the square's corners
            translate([0, 0, -1]) cylinder(d=POST_D, h=POCKET_TOP - CAP_Z0 + 2, $fn=48);
        }
        translate([0, 0, POST_Z0 - 0.01]) linear_extrude(POCKET_TOP - POST_Z0) cross2d();   // cross socket
        translate([0, 0, POST_Z0 - 0.01]) linear_extrude(0.4, scale=(CROSS_L)/(CROSS_L + 0.6)) cross2d(CROSS_C + 0.3); // lead-in
    }
}

// ---------------- icons (2D, seen from above as installed; +y = toward the knob end) ----------------
module arrow2d() {                                  // points +y
    translate([-1.6, -6.2]) square([3.2, 7.4]);
    polygon([[-4.8, 1.0], [4.8, 1.0], [0, 7.0]]);
}
module tri2d(up=true) { s = up ? 1 : -1; polygon([[-4, 0], [4, 0], [0, s*4.6]]); }
module label2d(t, size) { text(t, size=size, font=ICON_FONT, halign="center", valign="center"); }
module octagon2d(af) { rotate(22.5) circle(d=af/cos(22.5), $fn=8); }
module icon2d(name) {
    if (name == "N") arrow2d();
    else if (name == "S") rotate(180) arrow2d();
    else if (name == "W") rotate(90) arrow2d();
    else if (name == "E") rotate(-90) arrow2d();
    else if (name == "OUT") { translate([0, 1.6]) tri2d(true); translate([0, -3.6]) label2d("OUT", 4.0); }
    else if (name == "IN")  { translate([0, -1.6]) tri2d(false); translate([0, 3.6]) label2d("IN", 4.2); }
    else if (name == "STOP") { difference() { octagon2d(20); octagon2d(17.4); } label2d("STOP", 4.0); }
    else if (name == "KNOB") knob_icon2d();
}
// Curved arrow on radius r from angle a (tail) to b (head), span < 180.
module arc_arrow2d(r, w, a, b) {
    lo = min(a, b); hi = max(a, b);
    intersection() {
        difference() { circle(r=r + w/2, $fn=96); circle(r=r - w/2, $fn=96); }
        polygon([[0, 0], for (t=[lo:5:hi]) 30*[cos(t), sin(t)], 30*[cos(hi), sin(hi)]]);
    }
    rotate(b > a ? b - 2 : b + 2) translate([r, 0]) rotate(b > a ? 0 : 180)   // head 2 deg onto the arc (a base on the cut edge breaks CGAL)
        polygon([[-2.1, 0], [2.1, 0], [0, 2.8]]);
}
module knob_icon2d() {                              // pointer + "turn either way": two curved arrows rising toward it
    translate([-1.0, 4.0]) square([2.0, 9.5]);
    arc_arrow2d(9.0, 1.5, 215, 150);                // left side, head up
    arc_arrow2d(9.0, 1.5, -35, 30);                 // right side, head up
}

// ---------------- parts (installed frame) ----------------
function key_by_name(n) = [for (k=KEYS) if (k[0] == n) k][0];
module cap_icon(name, top) { translate([0, 0, top - ICON_T]) linear_extrude(ICON_T + 0.01) icon2d(name); }
module cap_body(name) { d = key_by_name(name)[2]; difference() { cap_solid(d); cap_icon(name, CAP_TOP + 0.01); } }
module cap_inlay(name) { d = key_by_name(name)[2]; intersection() { cap_solid(d); cap_icon(name, CAP_TOP); } }

KNOB_TOP = KNOB_Z0 + KNOB_H;                        // relative to the deck: z here is pod z
module knob_local() { translate([-KNOB[0], -KNOB[1], 0]) knob(dish=false, groove=false); }
module knob_body2() { difference() { knob_local(); cap_icon("KNOB", KNOB_TOP + 0.01); } }
module knob_inlay2() { intersection() { cylinder(r=KNOB_D/2 - 1.5, h=KNOB_TOP, $fn=96); cap_icon("KNOB", KNOB_TOP); } }   // icon lies inside the flat top (r <= 13.5)

// Stem-fit coupon: four posts on a bar, CROSS_C 0 / 0.05 / 0.10 / 0.15 (1..4 notches in the bar edge). Posts up.
module cross_coupon() {
    for (i=[0:3]) translate([i*9, 0, 0]) difference() {
        union() { translate([-4, -4, 0]) cube([8, 8, 1.6]); cylinder(d=POST_D, h=1.6 + CROSS_DEPTH, $fn=48); }
        translate([0, 0, 1.0]) linear_extrude(10) cross2d(i*0.05);
        for (j=[0:i]) translate([-3 + j*1.6, -4.01, -0.01]) cube([0.8, 0.8, 1.62]);
    }
    translate([-4, 3.99, 0]) cube([35, 1.5, 1.6]);
}
