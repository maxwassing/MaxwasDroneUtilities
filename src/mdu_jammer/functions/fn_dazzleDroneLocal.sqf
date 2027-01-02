/*
 * Author: Maxwa
 * Executed on the machine where the target drone/UGV is LOCAL (Dedicated Server, HC, or Client).
 * Handles BOTH realistic 2025 Optical Camera Dazzling (blinds AI optical tracking for ~6.5s so
 * diving FPVs/Droppers/Gun-Drones break off & blinds PvP UAV pilots' cameras with emerald glare)
 * AND thermal HEL / close-range sensor burnout (melts rotors/optics & drops even Fiber-Optic drones!).
 *
 * Arguments:
 * 0: Target Drone / UGV <OBJECT>
 * 1: Shooter / Laser Turret <OBJECT>
 * 2: Optical Blind Duration in seconds <NUMBER> (Default 6.5)
 * 3: Thermal Burnout Kill <BOOL> (Default false = dazzle only, true = thermal kill!)
 */

params [
    ["_drone", objNull, [objNull]],
    ["_source", objNull, [objNull]],
    ["_dur", 6.5, [0]],
    ["_burnOut", false, [false]]
];

if (isNull _drone || {!alive _drone}) exitWith {};
if (!local _drone) exitWith {
    [_drone, _source, _dur, _burnOut] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _drone];
};

// 1) Optical Camera Dazzle: break AI target lock + blind any PvP human UAV pilot!
private _newUntil = time + (_dur max 2.0);
private _curUntil = _drone getVariable ["mdu_ai_dazzledUntil", -999];
if (_newUntil > _curUntil) then {
    _drone setVariable ["mdu_ai_dazzledUntil", _newUntil, true];
};
_drone setVariable ["mdu_fpv_committing", false, false];
_drone setVariable ["mdu_fpv_target", objNull, false];

// Gently arrest ONLY an actively diving airborne multirotor (never lift parked, grounded, or hovering drones!)
if (!_burnOut && {_drone isKindOf "Air"} && {!(_drone isKindOf "Plane")} && {(sizeOf (typeOf _drone)) < 8} && {isNull ((UAVControl _drone) param [0, objNull])}) then {
    if (!isTouchingGround _drone && {isEngineOn _drone} && {((getPosATL _drone) select 2) >= 5.0}) then {
        private _v = velocity _drone;
        if ((_v select 2) < -2.2) then {
            _drone setVelocity [(_v select 0) * 0.72, (_v select 1) * 0.72, 1.4];
        };
    };
};

// Notify any PvP human pilot linked to this UAV (emerald laser glare washout, OR hard NO SIGNAL if burned out!)
private _ops = [_drone] call MDU_fnc_getUavOperators;
if (!_burnOut) exitWith {
    {
        if (_x != _source) then {
            [_drone, 0.92, "DAZZLED", "LASER"] remoteExecCall ["MDU_fnc_onJamInterference", _x];
        };
    } forEach _ops;
};

// 2) Thermal Burnout Kill (Automated HEL Laser Turret OR close-range sustained Dazzler burnout!)
// Works cleanly on ALL drones INCLUDING RF-immune Fiber-Optic drones!
if (_drone getVariable ["mdu_jammed", false]) exitWith {};

_drone setVariable ["mdu_jammed", true, true];
_drone setVariable ["mdu_ai_stop", true, true];
_drone setVariable ["FPV_AI_Drones_disabled", true, true];
_drone setVariable ["FPV_AI_Drones_disabledWhy", "thermal laser burnout by MDU", true];

{
    [_drone] remoteExecCall ["MDU_fnc_notifyJammedLink", _x];
} forEach _ops;

{
    if (!isPlayer _x) then {
        _x disableAI "ALL";
        _x setBehaviour "CARELESS";
    };
} forEach crew _drone;

_drone setAutonomous false;
_drone engineOn false;
_drone setFuel 0;

// Ground UGV / Static: melt optics & halt cleanly
if (_drone isKindOf "LandVehicle" || {_drone isKindOf "Ship"} || {_drone isKindOf "StaticWeapon"}) exitWith {
    _drone setHitPointDamage ["HitEngine", 1];
    _drone setHitPointDamage ["HitTurret", 1];
};

// Airborne UAV / FPV / Fixed-Wing (incl. Fiber-Optic): scorched battery/rotor/avionics cook-off & powerless fall!
private _eff = missionNamespace getVariable ["mdu_jammer_defaultEffect", "IMPACT"];
private _detonateOnImpact = (_eff == "IMPACT");
if (!_detonateOnImpact) then {
    _drone setVariable ["DB_fpv_isDetonating", true, true];
};
playSound3D ["mdu_jammer\sounds\mdu_jammer_off.wav", _drone, false, getPosASL _drone, 1.5, 0.85, 65];
private _fallDur = if (_drone isKindOf "Plane") then {24.0} else {7.5};
[_drone, _fallDur, 0, 0, 0, _detonateOnImpact] call MDU_fnc_jamDroneTumble;
