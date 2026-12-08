// v2.7c pinion bore coupon (2026-11-22): the drafted press-fit, blind D bore (d_bore_tapered in lib/focuser2.scad) on
// three Ø16 hubs, exactly as the pinion's (14.3 deep: the shaft tip bottoms on the floor with the hub 1.0 above the plate,
// so check that gap too). Print in PETG-GF with the pinion's settings
// (6 walls, bore down). Guide fit PIN27_GUIDE_C on all three; press size at the tip 1 / 2 / 3 notches = c 0.12 / 0.15 / 0.18 (1 = tightest).
// Test on the motor: the shaft should slide into the guide part with no rock, then take a firm press over the last few mm
// (by hand or a gentle vise, no hammer). Pick the firmest one that still seats fully; if the guide part already rocks,
// lower PIN27_GUIDE_C. Set the values in focuser2.scad, rebuild the pinion.
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
CP = [0.12, 0.15, 0.18];   // coupon 2 (11-22): coupon 1 (+0.10/0.00/-0.10) all far too tight in GF; guide stays 0.20
 HUB = 16; PITCH = 22;
H = PIN27_BORE_D + 2;        // 16.3: blind bore 14.3 + a 2.0 roof
echo(str("TAPER COUPON: guide c ", PIN27_GUIDE_C, ", taper ", PIN27_TAPER_L, " to depth ", PIN27_PRESS_Z, ", press c ", CP, ", floor ", PIN27_BORE_D, ", hub h ", H));
difference() {
    union() {
        for (i = [0:2]) translate([i*PITCH, 0, 0]) cylinder(d=HUB, h=H, $fn=96);
        translate([0, -3, 0]) cube([2*PITCH, 6, 2]);
    }
    for (i = [0:2]) translate([i*PITCH, 0, 0]) {
        translate([0, 0, -0.01]) d_bore_tapered(PIN27_GUIDE_C, CP[i], PIN27_PRESS_Z, PIN27_BORE_D + 0.01);
        translate([0, 0, -0.01]) cylinder(d1=6.2, d2=5.0, h=0.6, $fn=32);                       // lead-in, as the pinion
        for (k = [0:i]) rotate(90 + (k - i/2)*16) translate([HUB/2, 0, H/2 + 2]) cube([2, 1.2, H], center=true);  // notches
    }
}
