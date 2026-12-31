/*
 * Author: Maxwa
 * Executed on the machine where a jammed flying drone is LOCAL to drive its
 * powerless tumble & ground impact. If locality transfers mid-fall (e.g. a human
 * UAV operator disconnects and ownership bounces back to the server), seamlessly
 * hands off the remaining tumble duration to the new owner!
 */

params [
    ["_uav", objNull, [objNull]],
    ["_remainingSec", 7.5, [0]],
    ["_spinDir", 0, [0]],
    ["_tiltX", 0, [0]],
    ["_tiltY", 0, [0]],
    ["_detonateOnImpact", false, [false]]
];

if (isNull _uav || {!alive _uav} || {_remainingSec <= 0}) exitWith {};
if (!local _uav) exitWith {
    [_uav, _remainingSec, _spinDir, _tiltX, _tiltY, _detonateOnImpact] remoteExecCall ["MDU_fnc_jamDroneTumble", _uav];
};

if (_spinDir == 0) then {
    _spinDir = selectRandom [-1, 1];
    _tiltX = (random 0.45 + 0.25) * _spinDir;
    _tiltY = (random 0.35 - 0.17);
};

[_uav, _remainingSec, _spinDir, _tiltX, _tiltY, _detonateOnImpact] spawn {
    params ["_uav", "_remainingSec", "_spinDir", "_tiltX", "_tiltY", "_detonateOnImpact"];
    private _tStart = diag_tickTime;
    private _handedOff = false;
    private _detonated = false;
    private _isFpv = ([_uav] call MDU_fnc_getDroneCategory) == "FPV";
    private _vzCur = ((velocity _uav) select 2) min 0;
    private _lastPosASL = getPosASL _uav;

    private _doFpvImpactBoom = {
        params ["_droneObj", "_boomASL"];
        if (_detonated || {_droneObj getVariable ["mdu_impactDetonated", false]}) exitWith {};
        _detonated = true;
        private _tLow = toLower (typeOf _droneObj);
        if ((_tLow find "_at") >= 0) then {
            private _boom = createVehicle ["DemoCharge_Remote_Ammo", ASLToAGL _boomASL, [], 0, "CAN_COLLIDE"];
            _boom setPosASL (_boomASL vectorAdd [0, 0, 0.15]);
            _boom setDamage 1;
        } else {
            private _boom = createVehicle ["HelicopterExploSmall", ASLToAGL _boomASL, [], 0, "CAN_COLLIDE"];
            _boom setPosASL (_boomASL vectorAdd [0, 0, 0.15]);
        };
        if (!isNull _droneObj) then {
            _droneObj setVariable ["mdu_impactDetonated", true, true];
            if (local _droneObj) then {
                _droneObj setHitPointDamage ["HitEngine", 1];
                _droneObj setFuel 0;
                _droneObj engineOn false;
            };
            _droneObj setDamage 1;
        };
    };

    while {!isNull _uav && {alive _uav} && {(diag_tickTime - _tStart) < _remainingSec}} do {
        if (!local _uav) exitWith {
            _handedOff = true;
            private _left = (_remainingSec - (diag_tickTime - _tStart)) max 0.5;
            [_uav, _left, _spinDir, _tiltX, _tiltY, _detonateOnImpact] remoteExecCall ["MDU_fnc_jamDroneTumble", _uav];
        };

        _lastPosASL = getPosASL _uav;
        private _alt = (getPosATL _uav) select 2;
        if (isTouchingGround _uav || {_alt < 2.2}) exitWith {
            if (_detonateOnImpact && {_isFpv}) then {
                // Armed FPV / kamikaze drone warhead detonates realistically on hard ground impact (normal UAVs do NOT explode!)
                [_uav, _lastPosASL] call _doFpvImpactBoom;
            } else {
                _uav setHitPointDamage ["HitEngine", 1];
                _uav setFuel 0;
                _uav engineOn false;
                _uav setVelocity [0, 0, 0];
                _uav setDamage 0.88;
            };
        };

        _uav engineOn false;
        _uav setFuel 0;

        private _dt = (7.5 - _remainingSec) + (diag_tickTime - _tStart);
        private _v = velocity _uav;
        _vzCur = (_vzCur - (0.65 + (_dt * 0.45))) max -24;

        // Always call setVectorUp BEFORE setVelocity in Arma 3 PhysX so downward velocity is never reset!
        private _ang = (_dt * 220) * _spinDir;
        private _up = vectorNormalized [_tiltX * cos _ang, _tiltY * sin _ang, (0.55 - (_dt * 0.12)) max 0.10];
        _uav setVectorUp _up;
        _uav setVelocity [(_v select 0) * 0.94, (_v select 1) * 0.94, _vzCur];

        sleep 0.05;
    };

    // If high-speed ground impact killed the FPV between sleep ticks, still trigger its warhead detonation cleanly!
    if (!_handedOff && {!_detonated} && {_detonateOnImpact} && {_isFpv} && {!isNull _uav} && {!alive _uav}) then {
        [_uav, getPosASL _uav] call _doFpvImpactBoom;
    };

    if (!_handedOff && {!isNull _uav} && {alive _uav}) then {
        if (local _uav) then {
            _uav setHitPointDamage ["HitEngine", 1];
            _uav setFuel 0;
            _uav engineOn false;
        } else {
            [_uav, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _uav];
            [_uav, 0] remoteExecCall ["MDU_fnc_refuelDroneLocal", _uav];
        };
        _uav setDamage 0.88;
    };
};
