/*
 * Author: Maxwa
 * Toggles 3D audible beeps (heard by player and nearby teammates, even with HUD closed).
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

// If detector was powered off, pressing the audio key powers it back on with audio enabled
if (!mdu_det_powerOn) then {
    mdu_det_powerOn = true;
    mdu_det_audioOn = true;
} else {
    mdu_det_audioOn = !mdu_det_audioOn;
};

playSound "MDU_UI_Click";

if (!mdu_det_hudOpen && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
    systemChat format ["[MDU RD-1] 3D Beeps: %1", ["MUTED", "ON (3D)"] select mdu_det_audioOn];
};
