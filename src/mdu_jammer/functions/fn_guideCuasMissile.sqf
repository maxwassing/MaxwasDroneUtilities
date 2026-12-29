/*
 * Author: Maxwa
 * Client-local 3D optical proportional-lead guidance & proximity airburst flak
 * for fired MDU C-UAS Micro-Interceptor projectiles (MDU_Ammo_CUAS_Micro).
 *
 * Works against tiny high-G dodging micro-UAVs (Crocus FPVs, Tura, AP-5, Fiber-Optic)
 * from 30m to 1000m, 100% MP & Headless Client locality-safe!
 *
 * Arguments:
 * 0: Fired Projectile <OBJECT>
 * 1: Locked Target Drone <OBJECT>
 */

params [
    ["_proj", objNull, [objNull]],
    ["_tgt", objNull, [objNull]]
];

if (isNull _proj || {isNull _tgt} || {!alive _tgt}) exitWith {};

private _startTime = diag_tickTime;

[
    {
        params ["_args", "_pfhId"];
        _args params ["_proj", "_tgt", "_t0"];

        if (isNull _proj || {!alive _proj} || {(diag_tickTime - _t0) > 9.0}) exitWith {
            [_pfhId] call CBA_fnc_removePerFrameHandler;
        };

        if (isNull _tgt || {!alive _tgt}) exitWith {
            [_pfhId] call CBA_fnc_removePerFrameHandler;
        };

        private _pPos = getPosASL _proj;
        private _tPos = getPosASL _tgt;
        private _dist = _pPos distance _tPos;
        private _elapsed = diag_tickTime - _t0;

        // Proximity Airburst Flak (armed after 0.18s / ~12m safe distance -> explodes cleanly within 5.5m of target!)
        if (_elapsed >= 0.18 && {_dist <= 5.5}) exitWith {
            private _fx = createVehicle ["HelicopterExploSmall", ASLToAGL _pPos, [], 0, "CAN_COLLIDE"];
            _fx setPosASL _pPos;
            if (!isNull _tgt && {alive _tgt}) then {
                [_tgt, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _tgt];
                _tgt setDamage 1;
            };
            deleteVehicle _proj;
            [_pfhId] call CBA_fnc_removePerFrameHandler;
        };

        // Smooth 3D velocity-lead guidance starting after brief tube exit (0.06s)
        if (_elapsed >= 0.06) then {
            private _curVel = velocity _proj;
            private _spd = ((vectorMagnitude _curVel) max 95) min 185;
            private _accelSpd = (_spd + 6.5) min 180;
            private _tLead = ((_dist / (_accelSpd max 100)) min 0.85) max 0.02;
            private _aimASL = _tPos vectorAdd ((velocity _tgt) vectorMultiply _tLead);
            private _wantDir = vectorNormalized (_aimASL vectorDiff _pPos);
            private _curDir = if (vectorMagnitude _curVel > 1) then {vectorNormalized _curVel} else {_wantDir};
            // High-G micro-interceptor agility (tightens close-in so dodging Crocus FPVs can't slip past!)
            private _turnRate = if (_dist < 40) then {0.55} else {0.32};
            private _newDir = vectorNormalized ((_curDir vectorMultiply (1 - _turnRate)) vectorAdd (_wantDir vectorMultiply _turnRate));

            _proj setVelocity (_newDir vectorMultiply _accelSpd);
            _proj setVectorDirAndUp [_newDir, [0, 0, 1]];
        };
    },
    0.02,
    [_proj, _tgt, _startTime]
] call CBA_fnc_addPerFrameHandler;
