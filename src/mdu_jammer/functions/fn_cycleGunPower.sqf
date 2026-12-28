/*
 * Author: Maxwa
 * Adjusts MDU EW Spectrum Gun range & energy consumption using standard Arma
 * weapon zeroing/range keys (Page Up / Page Down) or ACE Self-Interaction.
 *
 * Arguments:
 * 0: Delta <NUMBER> (+1 = range up, -1 = range down, 0 = wrap cycle)
 */

params [["_delta", 0, [0]]];

if (isNull player || {!alive player}) exitWith {};
if !([currentWeapon player] call MDU_fnc_isEwGun) exitWith {};

private _cur = missionNamespace getVariable ["mdu_jam_gunPowerIdx", 1];
private _next = if (_delta == 0) then {
    (_cur + 1) mod 3
} else {
    ((_cur + _delta) max 0) min 2
};

if (_next == _cur) exitWith {
    playSound "MDU_UI_Click";
};

mdu_jam_gunPowerIdx = _next;
playSound "MDU_UI_Click";

([] call MDU_fnc_getGunPowerProfile) params ["_lbl", "_rMult", "_dMult"];
private _role = missionNamespace getVariable ["mdu_esd_activeRole", "SCANNER"];

private _baseRange = switch (_role) do {
    case "EMP_GUN":  {missionNamespace getVariable ["mdu_jammer_gunRange", 400]};
    case "HIJACKER": {missionNamespace getVariable ["mdu_hijack_range", 400]};
    case "SCANNER":  {missionNamespace getVariable ["mdu_detector_spectrumRange", 1200]};
    default          {200};
};
private _effRange = (round ((_baseRange * _rMult) / 5)) * 5;

private _col = switch (_next) do {
    case 0:  {"#55EE99"};
    case 2:  {"#FF8833"};
    default  {"#55DDFF"};
};

private _drainInfo = if (_role == "SCANNER") then {
    if (_next == 2) then {"Actieve booster (accu verbruik)"} else {"Passieve scan (geen accu verbruik)"}
} else {
    format ["Accuverbruik: %1x", _dMult]
};

hintSilent parseText format [
    "<t color='%1' size='1.08'>EW GUN BEREIK: %2 (%3m)</t><br/><t size='0.9' color='#CCCCCC'>%4</t>",
    _col, _lbl, _effRange, _drainInfo
];
