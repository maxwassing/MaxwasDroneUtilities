/*
 * Author: Maxwa
 * Toggles detector power (affects scanning, radar, camera, and background 3D audio).
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

mdu_det_powerOn = !mdu_det_powerOn;
playSound "MDU_UI_Click";

if (!mdu_det_powerOn) then {
    mdu_det_lastContacts = [];
    mdu_det_knownDrones = [];
    if (!isNull mdu_det_camera) then {
        [false] call MDU_fnc_updateCamera;
    };
};

// Give subtle chat feedback only if neither HUD nor Dialog is visible
if (!mdu_det_hudOpen && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
    systemChat format ["[MDU RD-1] Power: %1", ["OFF", "ON"] select mdu_det_powerOn];
};
