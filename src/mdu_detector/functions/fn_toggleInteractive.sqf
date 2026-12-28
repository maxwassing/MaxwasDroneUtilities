/*
 * Author: Maxwa
 * Opens or closes the clickable interactive MDU Drone Detector panel.
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

private _dlg = uiNamespace getVariable ["MDU_Detector_Dialog", displayNull];
if (!isNull _dlg) exitWith {
    closeDialog 0;
    playSound "MDU_UI_Click";
};

// Remember HUD state and hide non-interactive HUD layer so both never overlap
mdu_det_hudWasOpen = mdu_det_hudOpen;
if (mdu_det_hudOpen) then {
    ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutText ["", "PLAIN"];
};

playSound "MDU_UI_Click";
createDialog "MDU_Detector_Dialog";
