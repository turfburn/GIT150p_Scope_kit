// Controller case rev C (2026-11-19, r4): battery door that slides in from the right (USB-C) case edge and locks by an
// copy of the stock CyberBrick remote door's latch: rigid 0.5 bumps on the rail flanks near the edge end that drop into
// dimples at full close (no flex parts). PETG.
//   door:   prints OUTER face down, no supports (45-deg rails and far undercut, 1 mm grip-groove bridges).
//   coupon: 1 short cover rail (entry chamfer + dimple) + 4 door-edge strips with 0.4 / 0.5 / 0.6 / 0.7 bumps
//           (labelled 4..7). All print outer face down, no supports. Slide each strip in from the chamfered end;
//           pick the one that clicks firmly but still opens with a gloved thumb; set D_BH to it.
// @variant door:   -D which="door"
// @variant coupon: -D which="coupon"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
which = "door";
if (which == "door") translate([-(D_XF + OX1)/2, 0, D_ZT]) rotate([180, 0, 0]) case_door();
if (which == "coupon") {
    translate([0, -D_YP, Z_CO]) rotate([180, 0, 0]) coupon_rail();
    for (k = [0:3]) translate([0, 12 + k*12, 0]) translate([0, -D_YP, D_ZT]) rotate([180, 0, 0]) coupon_strip(0.4 + 0.1*k);
}
