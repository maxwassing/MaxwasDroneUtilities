/*
 * Author: Maxwa
 * Executed on the machine where the target drone/UGV is LOCAL.
 * Cleanly terminates FPV_AI_Drones & MDU_AI loops, cuts RF link/engine, and
 * forces flying drones to realistically lose control & crash (or halts driving UGVs).
 *
 * Arguments:
 * 0: Drone / UGV <OBJECT>
 * 1: Jammer Source <OBJECT>
 * 2: Reason ("BUBBLE" / "EMP_GUN") <STRING>
 * 3: Effect Mode ("CRASH" / "OVERLOAD") <STRING>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_source", objNull, [objNull]],
    ["_reason", "BUBBLE", [""]],
    ["_effect", "", [""]]
];

if (_effect == "") then {
    _effect = missionNamespace getVariable ["mdu_jammer_defaultEffect", "CRASH"];
};

if (isNull _drone || {!alive _drone}) exitWith {};
if (!local _drone) exitWith {
    [_drone, _source, _reason, _effect] remoteExecCall ["MDU_fnc_jamDroneLocal", _drone];
};
if (_drone getVariable ["mdu_jammed", false]) exitWith {};

// Mark globally as jammed & cleanly stop external/internal drone AI loops
_drone setVariable ["mdu_jammed", true, true];
_drone setVariable ["mdu_ai_stop", true, true];
_drone setVariable ["FPV_AI_Drones_disabled", true, true];
_drone setVariable ["FPV_AI_Drones_disabledWhy", format ["jammed by MDU (%1)", _reason], true];

// Disconnect any human operator currently linked to this drone
private _ctrl = UAVControl _drone;
private _op = _ctrl param [0, objNull];
if (!isNull _op && {isPlayer _op}) then {
    [] remoteExecCall ["MDU_fnc_notifyJammedLink", _op];
};

// Disable AI crew and kill engine/fuel
{
    if (!isPlayer _x) then {
        _x disableAI "ALL";
        _x setBehaviour "CARELESS";
    };
} forEach crew _drone;

_drone setAutonomous false;
_drone engineOn false;
_drone setFuel 0;

// Ground UGV / USV / Static Turret: brake smoothly to a dead halt
if (_drone isKindOf "LandVehicle" || {_drone isKindOf "Ship"} || {_drone isKindOf "StaticWeapon"}) exitWith {
    [_drone] spawn {
        params ["_ugv"];
        private _end = diag_tickTime + 3.0;
        while {!isNull _ugv && {alive _ugv} && {diag_tickTime < _end}} do {
            _ugv engineOn false;
            _ugv setFuel 0;
            private _v = velocity _ugv;
            _ugv setVelocity [(_v select 0) * 0.72, (_v select 1) * 0.72, _v select 2];
            sleep 0.1;
        };
    };
};

// Flying UAV / FPV / Dropper:
// Mode "OVERLOAD" (BOOM) -> real immediate mid-air explosion!
if (_effect == "OVERLOAD") exitWith {
    private _pos = getPosASL _drone;
    private _cat = [_drone] call MDU_fnc_getDroneCategory;
    // DemoCharge_Remote_Ammo detonates immediately on setDamage 1; HelicopterExploSmall detonates on spawn
    if (_cat in ["FPV", "DROPPER"]) then {
        private _boom = createVehicle ["DemoCharge_Remote_Ammo", ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
        _boom setPosASL _pos;
        _boom setDamage 1;
    } else {
        private _boom = createVehicle ["HelicopterExploSmall", ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
        _boom setPosASL _pos;
    };
    _drone setHitPointDamage ["HitEngine", 1];
    _drone setDamage 1;
};

// Mode "CRASH" (FALL - default) -> disarm Crocus warhead & tumble dead to the ground WITHOUT exploding!
_drone setVariable ["DB_fpv_isDetonating", true, true];

[_drone] spawn {
    params ["_uav"];
    private _spinDir = selectRandom [-1, 1];
    private _tStart = diag_tickTime;
    private _tiltX = (random 0.45 + 0.25) * _spinDir;
    private _tiltY = (random 0.35 - 0.17);

    while {!isNull _uav && {alive _uav} && {(diag_tickTime - _tStart) < 7.5}} do {
        private _alt = (getPosATL _uav) select 2;
        if (isTouchingGround _uav || {_alt < 0.9}) exitWith {
            _uav setHitPointDamage ["HitEngine", 1];
            _uav setFuel 0;
            _uav engineOn false;
            _uav setVelocity [0, 0, 0];
            _uav setDamage 0.88;
        };

        _uav engineOn false;
        _uav setFuel 0;

        private _dt = diag_tickTime - _tStart;
        private _v = velocity _uav;
        private _vz = ((_v select 2) - (0.95 + (_dt * 0.55))) max -24;
        _uav setVelocity [(_v select 0) * 0.94, (_v select 1) * 0.94, _vz];

        private _ang = (_dt * 220) * _spinDir;
        private _up = vectorNormalized [_tiltX * cos _ang, _tiltY * sin _ang, (0.55 - (_dt * 0.12)) max 0.10];
        _uav setVectorUp _up;

        sleep 0.05;
    };

    if (!isNull _uav && {alive _uav}) then {
        _uav setHitPointDamage ["HitEngine", 1];
        _uav setFuel 0;
        _uav engineOn false;
        _uav setDamage 0.88;
    };
};
