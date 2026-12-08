// v2.5 thread coupons. which = "m48" (crown ring, PETG, print as-is = rim down) or "m42" (insert plug, PLA+, flange down).
// @variant m48_35: -D which="m48" -D c=0.35
// @variant m48_40: -D which="m48" -D c=0.40
// @variant m48_45: -D which="m48" -D c=0.45
// @variant m42_10: -D which="m42" -D c=0.10
// @variant m42_15: -D which="m42" -D c=0.15
// @variant m42_20: -D which="m42" -D c=0.20
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
which = "m48"; c = 0.20;
if (which == "m48") m48_coupon(c); else m42_coupon(c);
