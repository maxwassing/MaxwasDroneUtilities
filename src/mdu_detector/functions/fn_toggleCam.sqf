/*
 * Author: Maxwa
 * Toggles the on-demand live analog PiP Video Intercept panel.
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

if !(missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]) exitWith {
    mdu_det_camOpen = false;
    systemChat "[MDU RD-1] Camera intercept is disabled in server/mission settings.";
};

mdu_det_camOpen = !mdu_det_camOpen;
playSound "MDU_UI_Click";

// If user hits Right Ctrl + A while HUD is closed, automatically open HUD so they see the camera!
if (mdu_det_camOpen && {!mdu_det_hudOpen} && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
    mdu_det_hudOpen = true;
    ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutRsc ["MDU_Detector_HUD", "PLAIN", 0, false];
} else {
    [] call MDU_fnc_rebuildHudIfOpen;
};

if (mdu_det_camOpen) then {
    [true] call MDU_fnc_updateCamera;
} else {
    [false] call MDU_fnc_updateCamera;
};
