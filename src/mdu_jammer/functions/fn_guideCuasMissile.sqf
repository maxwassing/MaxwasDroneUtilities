/*
 * Author: Maxwa
 * Realistic client-local 3D optical proportional-lead guidance & proximity detonation
 * for MDU C-UAS Interceptor Launcher canisters:
 *   - MDU_Ammo_CUAS_Micro : Agile 5.5m proximity airburst flak (kills single drone/UAV incl. Fiber-Optic)
 *   - MDU_Ammo_CUAS_EMP   : Non-lethal 18m RF EMP pulse burst (drops nearby RF drones cleanly in FALL mode!)
 *   - MDU_Ammo_CUAS_Swarm : Heavy 16m triple-burst proximity flak cloud (clears clustered drone swarms!)
 *
 * Realistic flight kinematics:
 *   - Soft-launch upward pop-up (+8.5 deg for 0.14s) to clear low walls/berms safely
 *   - Physical G-limited turn rate (95-115 deg/s) & forward 70-deg seeker FOV (no magic 180-deg U-turns;
 *     close-in sharp-dodging FPVs can realistically slip past!)
 *   - In-flight optical LOS check (loses lock after > 0.65s full occlusion behind terrain/buildings -> flies ballistic)
 *   - 100% MP & Headless Client locality-safe!
 *
 * Arguments:
 * 0: Fired Projectile <OBJECT>
 * 1: Locked Target Drone <OBJECT>
 */

params [
    ["_proj", objNull, [objNull]],
    ["_tgt", objNull, [objNull]],
    ["_shooter", objNull, [objNull]]
];

if (isNull _proj) exitWith {};

private _pType = toLower (typeOf _proj);
private _kind = if (_pType == "mdu_ammo_cuas_emp") then {
    "EMP"
} else {
    if (_pType == "mdu_ammo_cuas_swarm") then {"SWARM"} else {"MICRO"}
};

// [proxRadius, effectRadius, maxSpeed, maxTurnDegPerSec]
private _empRad = (missionNamespace getVariable ["mdu_jammer_cuasEmpRadius", 100]) max 30;
private _prof = switch (_kind) do {
    case "EMP":   {[12.0, _empRad, 175, 105]};
    case "SWARM": {[10.0, 18.0,    165,  95]};
    default       {[5.5,   5.5,    185, 115]};
};
_prof params ["_proxRad", "_effRad", "_maxSpd", "_maxTurnDeg"];

private _startTime = diag_tickTime;
private _hasLock = (!isNull _tgt && {alive _tgt});
private _initDir = velocity _proj;
if (vectorMagnitude _initDir > 1) then {
    _initDir = vectorNormalized _initDir;
} else {
    _initDir = vectorDir _proj;
};
private _popDir = vectorNormalized (_initDir vectorAdd [0, 0, 0.15]);

// State: [_proj, _tgt, _t0, _kind, _proxRad, _effRad, _maxSpd, _maxTurnDeg, _popDir, _hasLock, _losLostDur, _lastLosCheck, _seekerLost]
[
    {
        params ["_args", "_pfhId"];
        _args params [
            "_proj", "_tgt", "_t0", "_kind", "_proxRad", "_effRad", "_maxSpd", "_maxTurnDeg",
            "_popDir", "_hasLock", "_losLostDur", "_lastLosCheck", "_seekerLost", "_shooter"
        ];

        if (isNull _proj || {!alive _proj} || {(diag_tickTime - _t0) > 9.0}) exitWith {
            [_pfhId] call CBA_fnc_removePerFrameHandler;
        };

        private _now = diag_tickTime;
        private _elapsed = _now - _t0;
        private _pPos = getPosASL _proj;

        // 1) Soft-launch upward pop-up arc (0.02s - 0.14s) ONLY on optically locked/guided shots!
        //    Dumbfire shots (!_hasLock) fly straight ahead where aimed (with armed nose proximity fuze!).
        if (_hasLock && {_elapsed >= 0.02} && {_elapsed < 0.14}) exitWith {
            private _popSpd = (vectorMagnitude (velocity _proj)) max 68;
            _proj setVelocity (_popDir vectorMultiply _popSpd);
            _proj setVectorDirAndUp [_popDir, [0, 0, 1]];
        };

        private _tPos = if (!isNull _tgt && {alive _tgt}) then {getPosASL _tgt} else {[0, 0, 0]};
        private _dist = if (!isNull _tgt && {alive _tgt}) then {_pPos distance _tPos} else {99999};

        // Armed nose proximity fuze check (triggers on locked target OR any airborne drone passed in flight after 0.18s safe arming!)
        private _proxHit = false;
        private _proxTarget = objNull;
        if (_elapsed >= 0.18) then {
            if (!isNull _tgt && {alive _tgt} && {_dist <= _proxRad}) then {
                _proxHit = true;
                _proxTarget = _tgt;
            } else {
                // Dumbfire / ballistic proximity fuze (slightly tighter 4.5m on unguided MICRO; full 8m/9.5m on EMP/SWARM!)
                private _ungRad = if (_kind == "MICRO") then {4.5} else {_proxRad};
                private _ungSq = _ungRad * _ungRad;
                {
                    if (!isNull _x && {alive _x} && {[_x] call MDU_fnc_isDrone} && {((getPosASL _x) distanceSqr _pPos) <= _ungSq}) exitWith {
                        _proxHit = true;
                        _proxTarget = _x;
                    };
                } forEach allUnitsUAV;
            };
        };

        // 2) Proximity Detonation
        if (_proxHit) exitWith {
            switch (_kind) do {
                case "EMP": {
                    // Wide-area non-lethal RF EMP pulse burst (default 100m, CBA adjustable!): drops entire RF swarms in FALL mode!
                    playSound3D ["mdu_jammer\sounds\mdu_emp_pulse.wav", objNull, false, _pPos, 4.6, 0.62, 350];
                    if (hasInterface) then {
                        private _pAGL = ASLToAGL _pPos;
                        // Central brilliant blue EMP flash + expanding radial spark ring visible from afar!
                        drop [
                            ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 12, 8, 0], "", "Billboard",
                            1, 0.45, _pAGL, [0, 0, 0], 0, 1.25, 1.0, 0.0, [4.0, 22.0, 38.0],
                            [[0.45, 0.88, 1.0, 0.95], [0.25, 0.68, 1.0, 0.45], [0.2, 0.55, 1.0, 0]],
                            [0.08], 1, 0, "", "", objNull
                        ];
                        for "_k" from 0 to 23 do {
                            private _ang = _k * 15;
                            private _spdR = 28 + (random 18);
                            private _v = [(sin _ang) * _spdR, (cos _ang) * _spdR, (random 22) - 11];
                            drop [
                                ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 12, 8, 0], "", "Billboard",
                                1, 0.70, _pAGL, _v, 0, 1.25, 1.0, 0.05, [1.4, 3.6, 0.6],
                                [[0.40, 0.85, 1.0, 0.95], [0.55, 0.92, 1.0, 0.55], [0.8, 0.95, 1.0, 0]],
                                [0.08], 1, 0, "", "", objNull
                            ];
                        };
                    };
                    // Jam every active RF drone within _effRad (default 100m!) in safe FALL mode; direct kinetic hit (<2.5m) still kills Fiber-Optic!
                    private _affFriendly = missionNamespace getVariable ["mdu_jammer_affectFriendly", true];
                    private _shSide = if (!isNull _shooter) then {side group _shooter} else {sideUnknown};
                    {
                        if (!isNull _x && {alive _x} && {[_x] call MDU_fnc_isDrone}) then {
                            private _d = (getPosASL _x) distance _pPos;
                            if (_d <= _effRad) then {
                                if !([_x] call MDU_fnc_isFiberOptic) then {
                                    private _canJam = _affFriendly || {_shSide isEqualTo sideUnknown} || {[_shSide, side group _x] call BIS_fnc_sideIsEnemy};
                                    if (_canJam) then {
                                        [_x, _shooter, "EMP_GUN", "CRASH"] remoteExecCall ["MDU_fnc_jamDroneLocal", _x];
                                    };
                                } else {
                                    if (_d <= 2.5 && {!isNull _x} && {alive _x}) then {
                                        if (local _x) then {[_x, 1] call MDU_fnc_damageEngineLocal;} else {[_x, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _x];};
                                        if (!isNull _x) then {_x setDamage 1;};
                                    };
                                };
                            };
                        };
                    } forEach allUnitsUAV;
                };

                case "SWARM": {
                    // Wide 16m triple-burst anti-swarm proximity airburst flak cloud!
                    private _fx0 = createVehicle ["HelicopterExploSmall", ASLToAGL _pPos, [], 0, "CAN_COLLIDE"];
                    _fx0 setPosASL _pPos;
                    [_pPos] spawn {
                        params ["_cASL"];
                        sleep 0.06;
                        {
                            private _oASL = _cASL vectorAdd _x;
                            private _fx = createVehicle ["HelicopterExploSmall", ASLToAGL _oASL, [], 0, "CAN_COLLIDE"];
                            _fx setPosASL _oASL;
                        } forEach [[4.5, -3.5, 2.0], [-4.5, 3.5, -1.5]];
                    };
                    // Destroy all drones/UAVs caught inside the 16m swarm-flak cloud (RF & Fiber-Optic!)
                    {
                        if (!isNull _x && {alive _x} && {[_x] call MDU_fnc_isDrone} && {((getPosASL _x) distance _pPos) <= _effRad}) then {
                            if (local _x) then {[_x, 1] call MDU_fnc_damageEngineLocal;} else {[_x, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _x];};
                            if (!isNull _x) then {_x setDamage 1;};
                        };
                    } forEach allUnitsUAV;
                };

                default {
                    // Standard MICRO proximity airburst flak (5.5m)
                    private _fx = createVehicle ["HelicopterExploSmall", ASLToAGL _pPos, [], 0, "CAN_COLLIDE"];
                    _fx setPosASL _pPos;
                    if (!isNull _proxTarget && {alive _proxTarget}) then {
                        if (local _proxTarget) then {[_proxTarget, 1] call MDU_fnc_damageEngineLocal;} else {[_proxTarget, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _proxTarget];};
                        if (!isNull _proxTarget) then {_proxTarget setDamage 1;};
                    };
                };
            };

            deleteVehicle _proj;
            [_pfhId] call CBA_fnc_removePerFrameHandler;
        };

        // If fired dumbfire (no optical lock) or seeker lost target -> let projectile fly naturally (proximity fuze still armed above!)
        if (!_hasLock || {_seekerLost} || {isNull _tgt} || {!alive _tgt}) exitWith {};

        private _toTgt = _tPos vectorDiff _pPos;
        private _dirToTgt = if (_dist > 0.1) then {_toTgt vectorMultiply (1 / _dist)} else {vectorDir _proj};

        // 3) Check forward seeker cone (+/-70 deg): if missile overshoots a sharp-dodging FPV, it CANNOT pull a magic 180 U-turn!
        private _curVel = velocity _proj;
        private _curSpd = vectorMagnitude _curVel;
        private _curDir = if (_curSpd > 1) then {_curVel vectorMultiply (1 / _curSpd)} else {vectorDir _proj};

        if (_elapsed > 0.25 && {(_curDir vectorDotProduct _dirToTgt) < (cos 70)}) exitWith {
            _args set [12, true]; // Seeker gimbal limit exceeded -> realistic miss, flies inertial!
        };

        // 4) Periodic in-flight optical LOS check (every 0.10s): > 0.65s full occlusion behind hill/building breaks optical lock!
        if ((_now - _lastLosCheck) >= 0.10) then {
            _args set [11, _now];
            private _occluded = terrainIntersectASL [_pPos, _tPos vectorAdd [0, 0, 0.35]] ||
                {lineIntersects [_pPos, _tPos vectorAdd [0, 0, 0.25], _proj, _tgt]};
            if (_occluded) then {
                _losLostDur = _losLostDur + 0.10;
                _args set [10, _losLostDur];
                if (_losLostDur >= 0.65) then {
                    _args set [12, true];
                };
            } else {
                _args set [10, 0];
            };
        };
        if (_args select 12) exitWith {};

        // 5) Realistic G-limited 3D velocity-lead proportional homing
        private _accelSpd = ((_curSpd max 95) + 5.5) min _maxSpd;
        private _tLead = ((_dist / (_accelSpd max 100)) min 0.85) max 0.02;
        private _aimASL = _tPos vectorAdd ((velocity _tgt) vectorMultiply _tLead);
        private _wantDir = vectorNormalized (_aimASL vectorDiff _pPos);

        // Enforce physical max turn rate (deg/s) per 0.02s tick so close-in sharp-jinking FPVs can genuinely evade!
        private _dot = ((_curDir vectorDotProduct _wantDir) min 1) max -1;
        private _angDiff = acos _dot;
        private _maxStep = _maxTurnDeg * 0.02;
        private _newDir = if (_angDiff <= _maxStep || {_angDiff < 0.01}) then {
            _wantDir
        } else {
            private _frac = (_maxStep / _angDiff) min 1;
            vectorNormalized ((_curDir vectorMultiply (1 - _frac)) vectorAdd (_wantDir vectorMultiply _frac))
        };

        _proj setVelocity (_newDir vectorMultiply _accelSpd);
        _proj setVectorDirAndUp [_newDir, [0, 0, 1]];
    },
    0.02,
    [_proj, _tgt, _startTime, _kind, _proxRad, _effRad, _maxSpd, _maxTurnDeg, _popDir, _hasLock, 0, _startTime, false, _shooter]
] call CBA_fnc_addPerFrameHandler;
