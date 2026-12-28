/*
 * Author: Maxwa
 * Eden & Zeus Module: Force-registers synced vehicle(s) or fenAIS_moduleGroup as MDU RF drones
 * with optional custom category, fixed RF frequency, and always-active flag.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};

private _cat = _logic getVariable ["DroneCategory", "AUTO"];
private _freq = _logic getVariable ["CustomFreq", 0];
private _forceActive = _logic getVariable ["ForceActive", false];

private _targets = [
    _logic,
    _units,
    "REGISTER_DRONE",
    [_cat, _freq, _forceActive],
    ["Air", "LandVehicle", "Ship", "StaticWeapon"],
    10
] call MDU_fnc_fenAisCollectAndHook;

{
    private _veh = _x;
    if (!isNull _veh) then {
        _veh setVariable ["mdu_isDrone", true, true];
        _veh setVariable ["mdu_ignoreDrone", false, true];
        if (_cat != "AUTO") then {
            _veh setVariable ["mdu_category", _cat, true];
        };
        if (_freq >= 390 && {_freq <= 500}) then {
            _veh setVariable ["mdu_rfFreq", _freq, true];
            _veh setVariable ["mdu_rfData", nil, true];
        };
        if (_forceActive) then {
            _veh setVariable ["mdu_forceActive", true, true];
        };
    };
} forEach _targets;
