/*
 * Author: Maxwa
 * Optional zero-dependency integration with @LT_TRE (Tactical Radio Environment / ACRE2).
 * Registers or removes a realistic RF radio jammer on the player ONLY while the Jammer
 * Backpack or MDU EW Gun EMP is actively transmitting.
 *
 * Uses native TRE RF path-loss distortion so radio voices break up ONLY during speech
 * (0% constant background static when silent!).
 *
 * Arguments:
 * 0: Jammer slot ("BAG" or "GUN") <STRING>
 * 1: Actively transmitting? <BOOL>
 * 2: Transmit power in Watts (LOW=12, MED=45, HIGH=180, GUN=35) <NUMBER>
 */

params [
    ["_slot", "BAG", [""]],
    ["_active", false, [false]],
    ["_watts", 45, [0]]
];

if (!hasInterface || {isNull player}) exitWith {};

private _addFn = missionNamespace getVariable ["tre_api_fnc_addJammer", missionNamespace getVariable ["acre_api_fnc_addJammer", nil]];
private _remFn = missionNamespace getVariable ["tre_api_fnc_removeJammer", missionNamespace getVariable ["acre_api_fnc_removeJammer", nil]];
if (isNil "_addFn" || {isNil "_remFn"}) exitWith {};

private _enabled = missionNamespace getVariable ["mdu_jammer_treInterference", true];
private _wantOn = _active && _enabled && {alive player};

private _idVar    = if (_slot == "GUN") then {"mdu_tre_gunJamId"} else {"mdu_tre_bagJamId"};
private _wattsVar = if (_slot == "GUN") then {"mdu_tre_gunWatts"} else {"mdu_tre_bagWatts"};
private _curId    = missionNamespace getVariable [_idVar, ""];
private _curWatts = missionNamespace getVariable [_wattsVar, 0];

if (!_wantOn) exitWith {
    if (_curId != "") then {
        [_curId] call _remFn;
        missionNamespace setVariable [_idVar, ""];
        missionNamespace setVariable [_wattsVar, 0];
    };
};

// Already registered with identical power -> avoid redundant API churn
if (_curId != "" && {_curWatts == _watts}) exitWith {};

// Replace existing TRE jammer when output wattage changes (LOW <-> MED <-> HIGH)
if (_curId != "") then {
    [_curId] call _remFn;
    missionNamespace setVariable [_idVar, ""];
};

// Respect mdu_jammer_affectFriendly: if false, exclude player's own side from TRE voice distortion
private _exclSides = if (missionNamespace getVariable ["mdu_jammer_affectFriendly", true]) then {
    []
} else {
    [side group player]
};

// Band [30, 2600] MHz covers VHF/UHF tactical radios (PRC-148/152/117F) AND 2.4 GHz squad radios (PRC-343)
private _antH = if (_slot == "GUN") then {1.45} else {1.65};
private _newId = [player, _watts, [30, 2600], _exclSides, true, _antH, true] call _addFn;
if (!isNil "_newId" && {_newId isEqualType ""} && {_newId != ""}) then {
    missionNamespace setVariable [_idVar, _newId];
    missionNamespace setVariable [_wattsVar, _watts];
};
