// Step feeler for bar_gap (tube surface -> Vixen bar narrow face): 4..20 mm in 1 mm steps.
// Slide steps between tube and bar; largest step that enters = bar_gap. 2 mm wide tongue fits beside standoffs.
// @variant gauge: -D dummy=0
include <../lib/params.scad>
include <../lib/common.scad>
dummy = 0;
steps = [for (s = [4:1:20]) s];
for (i = [0:len(steps)-1]) translate([i*7, 0, 0]) {
    cube([6.5, 12, steps[i]]);                        // tongue: height = gap
    translate([0, -10, 0]) difference() {
        cube([6.5, 10, 2]);
        translate([3.25, 5, 1.4]) rotate([0,0,90]) label(str(steps[i]), 3, 1);
    }
}
translate([0, -14, 0]) cube([len(steps)*7 - 0.5, 4, 2]);  // spine
