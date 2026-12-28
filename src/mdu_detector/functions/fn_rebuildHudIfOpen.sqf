/*
 * Author: Maxwa
 * Rebuilds the active detector UI cleanly in place (when mode, camera, corner, or scale changes).
 */

private _dlg = uiNamespace getVariable ["MDU_Detector_Dialog", displayNull];
if (!isNull _dlg) exitWith {
    [_dlg, true] call MDU_fnc_buildRadarGraphics;
};

private _hud = uiNamespace getVariable ["MDU_Detector_HUD", displayNull];
if (!isNull _hud && {mdu_det_hudOpen}) then {
    [_hud, false] call MDU_fnc_buildRadarGraphics;
};
