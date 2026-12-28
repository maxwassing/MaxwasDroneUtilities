/*
 * Author: Maxwa
 * Eden & Zeus Module: Assigns MDU Drone AI (Tura Dropper, Blitz, Stalker, Skirmish, Scout, UGV Hunter)
 * to synced Eden drones, Zeus-attached drones, OR synced fenAIS_moduleGroup modules!
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_startDroneAI") exitWith {
    diag_log "[MDU] DroneAI module skipped: mdu_ai.pbo is not loaded.";
};

private _style     = _logic getVariable ["AIStyle", "AUTO"];
private _patrolRad = (_logic getVariable ["PatrolRadius", 180]) max 25;
private _detRange  = (_logic getVariable ["DetectRange", 350]) max 50;
private _payload   = (_logic getVariable ["PayloadCount", 3]) max 1;
private _dropAmmo  = _logic getVariable ["DropAmmo", "G_40mm_HE"];
private _filter    = _logic getVariable ["TargetFilter", "ALL"];

private _targets = [
    _logic,
    _units,
    "DRONE_AI",
    [_style, _patrolRad, _detRange, _payload, _dropAmmo, _filter],
    ["Air", "LandVehicle", "Ship"],
    15
] call MDU_fnc_fenAisCollectAndHook;

{
    private _drone = _x;
    if (!isNull _drone && {alive _drone}) then {
        [_drone, _style, [getPosASL _drone, _patrolRad, _detRange, _payload, _dropAmmo, _filter]] call MDU_fnc_startDroneAI;
    };
} forEach _targets;
