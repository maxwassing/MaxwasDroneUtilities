/*
 * Author: Maxwa
 * Toggles radar RF filter between ALL RF (friendly + hostile) and HOSTILE only.
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

if !(missionNamespace getVariable ["mdu_detector_allowHostileFilter", true]) exitWith {
    mdu_det_hostileOnly = false;
    playSound "MDU_UI_Click";
    systemChat "[MDU RD-1] Hostile-only filter is disabled by mission settings (ALL RF active).";
};

mdu_det_hostileOnly = !mdu_det_hostileOnly;
playSound "MDU_UI_Click";
