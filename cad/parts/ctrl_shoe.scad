// Controller mount (2026-11-19 r2, replaces shoe_touchscreen_magnet and the r1 groove/tongue). PETG.
//   shoe:   bolts to a band boss with 2x M4x8 socket heads into the boss inserts (24 mm apart). Closed end (arrows) toward
//           the MIRROR end of the tube. M4 thumbscrew (STAND-IN length 16) through the +u wall into an M4 nut dropped
//           into the slot from the top. Prints base down as modelled, no supports (60-deg undercut walls, teardrop hole).
//   cleat:  screws to the back of the case with 4x M3x8 into M3 heat-set inserts pressed into the cover. Prints wide
//           face down as modelled, no supports.
//   coupon: 14 mm of shoe round the thumbscrew + 20 mm of cleat: check the slide and the clamp before the full parts.
// @variant shoe:   -D which="shoe"
// @variant cleat:  -D which="cleat"
// @variant coupon: -D which="coupon"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/ctrl_case.scad>
which = "shoe";
if (which == "shoe") translate([0, 0, SH_F]) case_shoe();
if (which == "cleat") case_cleat();
if (which == "coupon") cleat_fit_coupon();
