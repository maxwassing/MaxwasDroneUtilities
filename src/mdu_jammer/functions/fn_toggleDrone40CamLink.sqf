/*
 * Author: Maxwa
 * 1-click opt-in toggle for 2-Man Grenadier + Operator (or Solo) Drone40 Launch-Tube Camera!
 */

if (!hasInterface || {isNull player}) exitWith {};

private _new = !(player getVariable ["mdu_gl_watchNextDrone40", false]);
player setVariable ["mdu_gl_watchNextDrone40", _new, true];
playSound "MDU_UI_Click";

if (_new) then {
    systemChat "[MDU Drone40] Launch-Tube Camera ARMED — next friendly Drone40 fired within 35m will stream live to your screen!";
} else {
    systemChat "[MDU Drone40] Launch-Tube Camera DISARMED.";
};
