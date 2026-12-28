/*
 * Author: Maxwa
 * Server-side MP-safe drone/UGV hijacking handler.
 * Cleanly terminates enemy AI scripts (FPV_AI_Drones & MDU_AI), swaps UAV AI crew
 * to the hijacker's side so friendlies won't shoot it, preserves flight state,
 * and hands control to the hijacker (manual flight + map waypoints via UAV Terminal).
 *
 * Arguments:
 * 0: Target Drone/UGV <OBJECT>
 * 1: Hijacker Unit <OBJECT>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_hijacker", objNull, [objNull]]
];

if (!isServer) exitWith {
    [_drone, _hijacker] remoteExecCall ["MDU_fnc_hijackDroneServer", 2];
};

if (isNull _drone || {!alive _drone} || {isNull _hijacker} || {!alive _hijacker}) exitWith {};
if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {};
if ([_drone] call MDU_fnc_isFiberOptic) exitWith {};

private _newSide = side group _hijacker;
if !(_newSide in [west, east, independent]) exitWith {};

// 1) Terminate enemy AI scripts cleanly (FPV_AI_Drones + MDU_AI)
_drone setVariable ["FPV_AI_Drones_disabled", true, true];
_drone setVariable ["FPV_AI_Drones_disabledWhy", "hijacked by MDU", true];
_drone setVariable ["mdu_ai_stop", true, true];
_drone setVariable ["mdu_hijacked", true, true];
_drone setVariable ["mdu_jammed", false, true];
_drone setVariable ["mdu_jamMeter", 0];

// Preserve altitude/velocity/fuel so airborne drones don't drop during crew swap
private _vel = velocity _drone;
private _posASL = getPosASL _drone;
private _dir = getDir _drone;
private _hadGunner = (count (allTurrets _drone)) > 0;

// Ensure server owns the drone before local flight/fuel/engine restoration (important with HC / fenAIS!)
if (!local _drone) then {
    _drone setOwner 2;
};

// 2) Remove old enemy AI crew (disconnecting any enemy player terminal first)
private _oldOp = (UAVControl _drone) param [0, objNull];
if (!isNull _oldOp && {isPlayer _oldOp} && {_oldOp != _hijacker}) then {
    [_drone, false] remoteExecCall ["MDU_fnc_onHijackComplete", _oldOp];
};

private _oldGroup = group driver _drone;
{
    if (!isPlayer _x) then {
        _drone deleteVehicleCrew _x;
    };
} forEach (crew _drone);
if (!isNull _oldGroup && {count units _oldGroup == 0}) then {
    [_oldGroup] remoteExecCall ["deleteGroup", groupOwner _oldGroup];
};

// 3) Create matching side UAV AI crew so Arma recognizes full ownership & allows waypoints
private _aiClass = switch (_newSide) do {
    case west:        {"B_UAV_AI"};
    case east:        {"O_UAV_AI"};
    case independent: {"I_UAV_AI"};
    default           {"B_UAV_AI"};
};

private _newGroup = createGroup [_newSide, true];
private _drv = _newGroup createUnit [_aiClass, [0, 0, 0], [], 0, "NONE"];
_drv moveInDriver _drone;
if (isNull driver _drone) then {
    _drv moveInAny _drone;
};

if (_hadGunner) then {
    private _gun = _newGroup createUnit [_aiClass, [0, 0, 0], [], 0, "NONE"];
    _gun moveInGunner _drone;
    if (vehicle _gun != _drone) then {
        deleteVehicle _gun;
    };
};

// Restore flight momentum, ensure engine & fuel stay healthy after capture
_drone setHitPointDamage ["HitEngine", 0];
_drone setFuel ((fuel _drone) max 0.85);
_drone engineOn true;
_drone setAutonomous true;
if (_drone isKindOf "Air" && {((getPosATL _drone) select 2) > 2}) then {
    _drone setPosASL _posASL;
    _drone setDir _dir;
    _drone setVelocity [(_vel select 0) * 0.35, (_vel select 1) * 0.35, (_vel select 2) max 0];
    _drone flyInHeight (((getPosATL _drone) select 2) max 25);
};

_newGroup setBehaviour "AWARE";
_newGroup setCombatMode "YELLOW";

// Clear any inherited enemy waypoints
while {(count (waypoints _newGroup)) > 0} do {
    deleteWaypoint [_newGroup, 0];
};

// Short delay so new friendly UAV crew syncs to the hijacker's client before terminal auto-connect
[
    {
        params ["_uav", "_unit"];
        if (!isNull _uav && {alive _uav} && {!isNull _unit} && {alive _unit}) then {
            [_uav, true] remoteExecCall ["MDU_fnc_onHijackComplete", _unit];
        };
    },
    [_drone, _hijacker],
    0.20
] call CBA_fnc_waitAndExecute;
