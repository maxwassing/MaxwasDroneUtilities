/*
 * Author: Maxwa
 * Cycles intercepted drone camera channels when CAM is open,
 * or steps radar range up/down when CAM is closed.
 *
 * Arguments:
 * 0: Direction (+1 next, -1 previous) <NUMBER>
 */

params [["_step", 1, [0]]];

if !([] call MDU_fnc_hasDetector) exitWith {};

if (mdu_det_camOpen && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}) exitWith {
    private _n = count mdu_det_lastContacts;
    playSound "MDU_UI_Click";
    if (_n > 0) then {
        mdu_det_camIndex = (mdu_det_camIndex + _step + _n) mod _n;
        mdu_det_camTarget = (mdu_det_lastContacts select mdu_det_camIndex) select 0;
        [true] call MDU_fnc_updateCamera;
    };
};

// When CAM is off, Q/E smoothly steps the radar zoom range
[_step] call MDU_fnc_cycleRange;
