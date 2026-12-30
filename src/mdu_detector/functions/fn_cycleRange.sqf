/*
 * Author: Maxwa
 * Steps radar detection range between 250m, 500m, and 1000m (capped by CBA maxRange).
 *
 * Arguments:
 * 0: Step direction (+1 default, or -1) <NUMBER>
 */

params [["_step", 1, [0]]];

if !([] call MDU_fnc_hasDetector) exitWith {};

private _n = count mdu_det_ranges;
mdu_det_rangeIdx = (mdu_det_rangeIdx + _step + _n) mod _n;
playSound "MDU_UI_Click";

if (!mdu_det_hudOpen && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
    private _maxCap = missionNamespace getVariable ["mdu_det_effMaxRange", missionNamespace getVariable ["mdu_detector_soloRange", 300]];
    private _rng = (mdu_det_ranges select mdu_det_rangeIdx) min _maxCap;
    systemChat format ["[MDU RD-1] Range: %1m", round _rng];
};
