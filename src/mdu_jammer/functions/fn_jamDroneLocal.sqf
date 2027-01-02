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
 * 3: Effect Mode ("IMPACT" / "CRASH") <STRING>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_source", objNull, [objNull]],
    ["_reason", "BUBBLE", [""]],
    ["_effect", "", [""]]
];

if (_effect == "") then {
    _effect = missionNamespace getVariable ["mdu_jammer_defaultEffect", "IMPACT"];
};

if (isNull _drone || {!alive _drone}) exitWith {};
if (!(_reason in ["OPERATOR_KILLED", "NET_CATCH"]) && {[_drone] call MDU_fnc_isFiberOptic}) exitWith {};
if (!local _drone) exitWith {
    [_drone, _source, _reason, _effect] remoteExecCall ["MDU_fnc_jamDroneLocal", _drone];
};
if (_drone getVariable ["mdu_jammed", false]) exitWith {};

// Mark globally as jammed & cleanly stop external/internal drone AI loops
_drone setVariable ["mdu_jammed", true, true];
_drone setVariable ["mdu_ai_stop", true, true];
_drone setVariable ["FPV_AI_Drones_disabled", true, true];
_drone setVariable ["FPV_AI_Drones_disabledWhy", format ["jammed by MDU (%1)", _reason], true];

// Disconnect ALL human operators currently piloting or terminal-linked to this drone (hard PvP camera eject + NO SIGNAL flash!)
{
    [_drone] remoteExecCall ["MDU_fnc_notifyJammedLink", _x];
} forEach ([_drone] call MDU_fnc_getUavOperators);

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

// Flying UAV / FPV / Dropper / Fixed-Wing Plane: realistic powerless fall (or banked engine-out spiral for Planes!)
// - "IMPACT" (Natural Impact): armed FPVs retain authentic impact detonation (normal UAVs land dead without exploding).
// - "CRASH"  (Safe Disarm): disarms Crocus/FPV warheads so all jammed drones drop cleanly without exploding.
private _detonateOnImpact = (_effect == "IMPACT");
if (!_detonateOnImpact) then {
    _drone setVariable ["DB_fpv_isDetonating", true, true];
};
private _fallDur = if (_drone isKindOf "Plane") then {24.0} else {7.5};
if (_drone isKindOf "Plane") then {
    _drone setHitPointDamage ["HitAvionics", 1];
    _drone setHitPointDamage ["HitEngine", 1];
};
[_drone, _fallDur, 0, 0, 0, _detonateOnImpact] call MDU_fnc_jamDroneTumble;
