/*
 * Author: Maxwa
 * Cycles 3D detector beep volume across 3 levels:
 *   2 = FULL (100%) -> 1 = HALF (50%, radio-friendly) -> 0 = OFF (muted) -> 2 = FULL
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

// If detector was powered off, pressing the audio key powers it back on at FULL audio
if (!mdu_det_powerOn) then {
    mdu_det_powerOn = true;
    mdu_det_audioLevel = 2;
} else {
    private _cur = missionNamespace getVariable ["mdu_det_audioLevel", 2];
    mdu_det_audioLevel = switch (_cur) do {
        case 2: {1}; // FULL -> HALF
        case 1: {0}; // HALF -> OFF
        default {2}; // OFF  -> FULL
    };
};

mdu_det_audioOn = (mdu_det_audioLevel > 0);
playSound "MDU_UI_Click";

if (!mdu_det_hudOpen && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
    private _lbl = ["OFF (MUTED)", "HALF (50%)", "FULL (100%)"] select mdu_det_audioLevel;
    systemChat format ["[MDU RD-1] 3D Beeps: %1", _lbl];
};
