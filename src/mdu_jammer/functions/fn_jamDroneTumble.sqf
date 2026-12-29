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
    ["_tiltY", 0, [0]]
];

if (isNull _uav || {!alive _uav} || {_remainingSec <= 0}) exitWith {};
if (!local _uav) exitWith {
    [_uav, _remainingSec, _spinDir, _tiltX, _tiltY] remoteExecCall ["MDU_fnc_jamDroneTumble", _uav];
};

if (_spinDir == 0) then {
    _spinDir = selectRandom [-1, 1];
    _tiltX = (random 0.45 + 0.25) * _spinDir;
    _tiltY = (random 0.35 - 0.17);
};

[_uav, _remainingSec, _spinDir, _tiltX, _tiltY] spawn {
    params ["_uav", "_remainingSec", "_spinDir", "_tiltX", "_tiltY"];
    private _tStart = diag_tickTime;
    private _handedOff = false;

    while {!isNull _uav && {alive _uav} && {(diag_tickTime - _tStart) < _remainingSec}} do {
        if (!local _uav) exitWith {
            _handedOff = true;
            private _left = (_remainingSec - (diag_tickTime - _tStart)) max 0.5;
            [_uav, _left, _spinDir, _tiltX, _tiltY] remoteExecCall ["MDU_fnc_jamDroneTumble", _uav];
        };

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

        private _dt = (7.5 - _remainingSec) + (diag_tickTime - _tStart);
        private _v = velocity _uav;
        private _vz = ((_v select 2) - (0.95 + (_dt * 0.55))) max -24;
        _uav setVelocity [(_v select 0) * 0.94, (_v select 1) * 0.94, _vz];

        private _ang = (_dt * 220) * _spinDir;
        private _up = vectorNormalized [_tiltX * cos _ang, _tiltY * sin _ang, (0.55 - (_dt * 0.12)) max 0.10];
        _uav setVectorUp _up;

        sleep 0.05;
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
