/*
 * Author: Maxwa
 * Toggles the compact MW2-style Drone Radar HUD in the corner of the screen.
 * Background 3D audio alerts continue running even when the HUD is closed.
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

// If interactive clickable dialog is open, close it and switch cleanly into HUD mode
if (!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])) exitWith {
    mdu_det_hudWasOpen = true;
    closeDialog 0;
    playSound "MDU_UI_Click";
};

mdu_det_hudOpen = !mdu_det_hudOpen;
playSound "MDU_UI_Click";

private _layer = "MDU_Detector_Layer" call BIS_fnc_rscLayer;
if (mdu_det_hudOpen) then {
    _layer cutRsc ["MDU_Detector_HUD", "PLAIN", 0, false];
} else {
    _layer cutText ["", "PLAIN"];
    if (!isNull mdu_det_camera) then {
        [false] call MDU_fnc_updateCamera;
    };
};
