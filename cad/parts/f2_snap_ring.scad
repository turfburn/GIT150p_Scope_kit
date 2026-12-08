// Focuser v2.3f snap ring: holds the drawtube flange in the nut pocket. PLA+ (gears plate) or PETG.
// Print flat, tabs up, no supports. Fit: flange in the pocket, squeeze the tabs together, slide over the crown,
// push into the pocket until it springs into the groove, then push the lock key (f2_snap_lock) in between the tabs.
// Remove: pull the key, squeeze the tabs, lift out.
// v2.3f (11/11): tabs 5 wide x 4.5 tall above the nut, 1.45 radial head (were 4 x 2.5, 0.75) + lock key.
// v2.3g (11/11): free OD 68.2 (was 67.6) for more outward push, gap 9.5; notch in each tab outer face for the key snap.
// @variant default:
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
translate([0,0,-CR_Z0]) snap_ring(0, seated=false);   // printed at its free (oversized) size
