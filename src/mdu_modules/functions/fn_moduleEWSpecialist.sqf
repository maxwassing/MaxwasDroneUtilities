/*
 * Author: Maxwa
 * Eden & Zeus Module: Designates synced AI soldier(s), EW vehicle(s), or fenAIS_moduleGroup
 * as an AI EW Specialist (Counter-EW Direction Finding, LAMBS Intel Relay & Home-on-Jam Drone Relay).
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_startEwSpecialist") exitWith {
    diag_log "[MDU] EW Specialist module skipped: mdu_ai.pbo is not loaded.";
};

private _detRange  = (_logic getVariable ["DetectRange", 650]) max 150;
private _relayRad  = (_logic getVariable ["RelayRange", 900]) max 200;
private _allowArty = _logic getVariable ["AllowLambsArty", true];

private _targets = [
    _logic,
    _units,
    "EW_SPEC",
    [_detRange, _relayRad, _allowArty],
    ["CAManBase", "LandVehicle"],
    20
] call MDU_fnc_fenAisCollectAndHook;

{
    if (!isNull _x && {alive _x} && {!isPlayer _x}) then {
        [_x, _detRange, _relayRad, _allowArty] call MDU_fnc_startEwSpecialist;
    };
} forEach _targets;
