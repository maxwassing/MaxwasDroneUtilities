/*
 * Author: Maxwa
 * Returns a stable, deterministic RF frequency [freqMHz, bandLabel] for a drone/UGV.
 * Uses netId in MP (or str in SP) so every client sees the exact same frequency
 * without extra network traffic.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 *
 * Return Value:
 * [freqMHz <NUMBER>, bandLabel <STRING>]
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh) exitWith {[433.0, "2.4 GHz"]};

private _cached = _veh getVariable "mdu_rfData";
if (!isNil "_cached") exitWith {_cached};

private _overrideFreq = _veh getVariable ["mdu_rfFreq", -1];
private _cat = [_veh] call MDU_fnc_getDroneCategory;

// Deterministic hash in [0, 1)
private _idStr = if (isMultiplayer) then {netId _veh} else {str _veh};
if (_idStr isEqualTo "" || {_idStr isEqualTo "0:0"}) then {_idStr = str _veh;};
private _hash = 0;
{
    _hash = ((_hash * 31) + _x) mod 997;
} forEach (toArray _idStr);
private _t = _hash / 997;

private _bandInfo = switch (_cat) do {
    case "FPV":        {[455.0, 492.0, if (_t > 0.45) then {"5.8 GHz"} else {"915 MHz"}]};
    case "DROPPER":    {[430.0, 453.0, "2.4 GHz"]};
    case "UGV":        {[405.0, 428.0, "433 MHz"]};
    case "FIXED_WING": {[415.0, 434.0, "1.3 GHz"]};
    case "STATIC":     {[396.0, 404.0, "400 MHz"]};
    default            {[434.0, 458.0, "2.4 GHz"]};
};
_bandInfo params ["_fMin", "_fMax", "_bandLabel"];

private _freq = if (_overrideFreq > 0) then {
    _overrideFreq
} else {
    (round ((_fMin + ((_fMax - _fMin) * _t)) * 10)) / 10
};

private _result = [_freq, _bandLabel];
_veh setVariable ["mdu_rfData", _result, false];
_result
