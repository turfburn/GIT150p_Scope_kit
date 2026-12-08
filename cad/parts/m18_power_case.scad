// M18 power case r8, PRINT PART (2026-12-08). Geometry = m18_power_case_concept.scad r6: the shell slides down a channel; each
// side wall's top end is a block hanging off a beam, whose hook catches the rail running down the leg's slant in a groove at the roof's depth (r6d), and the hinge
// tabs are set back 0.5 and 1.6 thick like the stock door (r6). (r4: R25 end, USB windows, board 2 mm deeper, board catches.)
// r7 (the author 12-07): board 1.5 deeper (WIRE_GAP 3.5); no beam slot / gap / web: nothing to snip after printing.
// r8 (the author 12-08): rib on the door catch strip (~10x stiffer in/out, ~1.7x up/down); 12 V lead hole is a slot open to the door side (x 30.6, clears the hinge tab); window runs up into the catch slot (no plate slivers).
// ONE piece (the author 12-06): door r6 (hinges, catch strip, head unchanged) + window, side walls with the snap strips /
// keys / teeth, full-height bottom wall with closed USB windows, PCB shelves.
// Print DOOR SIDE UP (tools/plates_m18_case.py turns it over): the wall tops sit on the bed, so the hinge tabs and the
// catch head point up (the head overhangs past the plate edge, so unlike the face-down r6 door it sits on supports). Tree supports carry the door plate's
// inner face, the shelves, the hinge tips and the catch head (build plate only); the V seats are 45 deg and the roofs and teeth sit on the bed.
// Assembly: board first (port end down and tilted, ports into the windows, far end onto the shelves), then slide the
// shell down the channel from the top until the hooks click in behind its leg.

include <m18_power_case_concept.scad>
CONCEPT_MAIN = false;
case_body();
