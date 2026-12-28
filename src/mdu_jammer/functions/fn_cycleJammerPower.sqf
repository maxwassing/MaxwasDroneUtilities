/*
 * Author: Maxwa
 * Cycles Jammer Backpack power level between LOW (50m), MED (100m), and HIGH/OVERDRIVE (200m).
 *
 * Arguments:
 * 0: Specific power index (0, 1, 2) or -1 to cycle <NUMBER>
 */

params [["_setIdx", -1, [0]]];

if !([player] call MDU_fnc_hasJammerBag) exitWith {};

if (_setIdx in [0, 1, 2]) then {
    mdu_jam_powerIdx = _setIdx;
} else {
    mdu_jam_powerIdx = (mdu_jam_powerIdx + 1) mod 3;
};

private _ranges = [
    missionNamespace getVariable ["mdu_jammer_lowRange", 50],
    missionNamespace getVariable ["mdu_jammer_medRange", 100],
    missionNamespace getVariable ["mdu_jammer_highRange", 200]
];
private _labels = ["LOW", "MED", "HIGH (OVERDRIVE)"];
private _drainTxt = ["0.5x (~6 min)", "1.0x (~3 min)", "3.0x (~1 min)"];
private _rad = _ranges select mdu_jam_powerIdx;

if (mdu_jam_active) then {
    player setVariable ["mdu_jammerState", [true, _rad, mdu_jam_powerIdx], true];
};

playSound "MDU_UI_Click";

private _bagObj = backpackContainer player;
private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};

hintSilent parseText format [
    "<t color='#55EE99' size='1.05'>MDU JAMMER POWER</t><br/>Mode: <t color='#FFCC44'>%1 (%2m)</t><br/>Battery: %3%% (%4) | %5",
    _labels select mdu_jam_powerIdx,
    round _rad,
    round _charge,
    _drainTxt select mdu_jam_powerIdx,
    ["STANDBY", "ACTIVE"] select mdu_jam_active
];
