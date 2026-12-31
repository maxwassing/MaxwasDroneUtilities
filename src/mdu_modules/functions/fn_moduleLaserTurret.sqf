/*
 * Author: Maxwa
 * Eden & Zeus Module: Upgrades any synced vehicle, static turret, tripod, remote designator,
 * or fenAIS_moduleGroup into an automated High-Energy Laser (HEL) Anti-Drone Turret
 * (DragonFire / DE M-SHORAD style — silent, zero ammo, defeats Fiber-Optic drones!).
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_startLaserTurret") exitWith {
    diag_log "[MDU] HEL Laser Turret module skipped: mdu_ai.pbo is not loaded.";
};

private _defRange = missionNamespace getVariable ["mdu_ai_laserTurretRange", 700];
private _range    = (_logic getVariable ["EngageRange", _defRange]) max 150;
private _minElev  = (_logic getVariable ["MinElevation", 4]) max 0;
private _burnSec  = (_logic getVariable ["BurnTime", 2.6]) max 1.0;
private _filter   = _logic getVariable ["TargetFilter", "DRONES"];

private _targets = [
    _logic,
    _units,
    "HEL_TURRET",
    [_range, _minElev, _burnSec, _filter],
    ["StaticWeapon", "LandVehicle", "Ship"],
    20
] call MDU_fnc_fenAisCollectAndHook;

{
    if (!isNull _x && {alive _x}) then {
        [_x, _range, _minElev, _burnSec, _filter] call MDU_fnc_startLaserTurret;
    };
} forEach _targets;
