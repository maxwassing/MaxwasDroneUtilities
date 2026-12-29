/*
 * Author: Maxwa
 * Eden & Zeus Module: Upgrades Praetorian 1C (B_AAA_System_01_F) or any synced AA turret/vehicle
 * (Cheetah, Tigris, ZU-23, HMG pickup) with Counter-UAS anti-drone radar tracking,
 * optional C-RAM incoming warning klaxon, safe minimum firing elevation, and proximity airburst flak!
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_startCramAI") exitWith {
    diag_log "[MDU] CRAM module skipped: mdu_ai.pbo is not loaded.";
};

private _defRange   = missionNamespace getVariable ["mdu_ai_cramDefaultRange", 1000];
private _range      = (_logic getVariable ["EngageRange", _defRange]) max 150;
private _minElev    = (_logic getVariable ["MinElevation", 5]) max 0;
private _airburst   = _logic getVariable ["UseAirburst", true];
private _unlimAmmo  = _logic getVariable ["UnlimitedAmmo", false];
private _siren      = _logic getVariable ["WarningSiren", true];
private _detFiber   = _logic getVariable ["DetectFiberOptic", true];
private _filter     = _logic getVariable ["TargetFilter", "DRONES"];

private _targets = [
    _logic,
    _units,
    "CRAM_AI",
    [_range, _minElev, _airburst, _siren, _detFiber, _filter, _unlimAmmo],
    ["StaticWeapon", "LandVehicle", "Ship"],
    20
] call MDU_fnc_fenAisCollectAndHook;

{
    if (!isNull _x && {alive _x}) then {
        [_x, _range, _minElev, _airburst, _siren, _detFiber, _filter, _unlimAmmo] call MDU_fnc_startCramAI;
    };
} forEach _targets;
