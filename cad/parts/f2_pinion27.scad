// Focuser v2.7 pinion for a NEMA motor (D-shaft 5 / 4.5 flat). Bore down, no supports. Plain PETG (the motor shaft runs warm).
// @variant nema14:  -D MOTOR27="nema14"
// @variant nema17p: -D MOTOR27="nema17p"
include <../lib/params.scad>
include <../lib/common.scad>
include <../lib/focuser2.scad>
rotate(-MOTOR_ANG) translate([-CD27, 0, -PIN27_Z0]) pinion27();
