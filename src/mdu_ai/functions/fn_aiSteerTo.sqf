/*
 * Author: Maxwa
 * Smooth PhysX-safe velocity steering helper for quadcopters & FPV drones with:
 *   1) 5-Ray 3D Forest & Building Obstacle Slalom (forward + left/right 32 deg gap checks + roof/canopy hop)
 *   2) 3D Boids Anti-Chain-Reaction Swarm Separation (keeps >= 24m horizontal/vertical spacing between
 *      friendly airborne drones so one shotgun kill never chain-detonates an entire swarm!)
 *
 * IMPORTANT ARMA 3 ENGINE RULE:
 *   Never call setDir / setVectorUp / setVectorDirAndUp on every tick alongside setVelocity!
 *   Doing so cancels PhysX translation on that frame. Instead, apply smooth velocity only and
 *   periodically feed doMove + flyInHeight so Arma's UAV pilot naturally banks/turns the nose!
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Target Position ASL <ARRAY>
 * 2: Max Speed (m/s) <NUMBER>
 * 3: Acceleration Blend (0..1) <NUMBER>
 * 4: Enable Obstacle Avoidance & Swarm Separation <BOOL>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_goalASL", [0, 0, 0], [[]]],
    ["_maxSpeed", 20, [0]],
    ["_blend", 0.28, [0]],
    ["_avoidObs", true, [true]]
];

if (isNull _drone || {!alive _drone} || {!local _drone}) exitWith {};

private _pos = getPosASL _drone;
private _diff = _goalASL vectorDiff _pos;
private _dist = vectorMagnitude _diff;
if (_dist < 0.05) exitWith {
    _drone setVelocity ((velocity _drone) vectorMultiply 0.65);
};

private _dir = _diff vectorMultiply (1 / _dist);
private _desiredSpeed = _maxSpeed min ((_dist * 1.45) max 1.4);
private _desiredVel = _dir vectorMultiply _desiredSpeed;

// 1) 5-Ray 3D Forest & Building Obstacle Slalom (slaloms around tree trunks & walls before climbing!)
if (_avoidObs) then {
    private _lookAhead = ((_desiredSpeed * 0.95) max 8) min 24;
    private _probeEnd = _pos vectorAdd (_dir vectorMultiply _lookAhead);
    private _hits = lineIntersectsSurfaces [_pos, _probeEnd, _drone, objNull, true, 1, "GEOM", "VIEW"];

    if (count _hits > 0) then {
        // Horizontal unit vectors for left/right 32 deg gap probing between trees & buildings
        private _flat = [_dir select 0, _dir select 1, 0];
        private _fMag = vectorMagnitude _flat;
        if (_fMag > 0.05) then {
            _flat = _flat vectorMultiply (1 / _fMag);
        } else {
            _flat = [0, 1, 0];
        };
        private _right = [_flat select 1, -(_flat select 0), 0];
        private _left  = _right vectorMultiply -1;

        private _gapLen = (_lookAhead * 0.95) max 8;
        private _dirL = vectorNormalized ((_flat vectorMultiply 0.85) vectorAdd (_left vectorMultiply 0.53));
        private _dirR = vectorNormalized ((_flat vectorMultiply 0.85) vectorAdd (_right vectorMultiply 0.53));

        private _hitL = lineIntersectsSurfaces [_pos, _pos vectorAdd (_dirL vectorMultiply _gapLen), _drone, objNull, true, 1, "GEOM", "VIEW"];
        private _hitR = lineIntersectsSurfaces [_pos, _pos vectorAdd (_dirR vectorMultiply _gapLen), _drone, objNull, true, 1, "GEOM", "VIEW"];

        private _clearL = if (_hitL isEqualTo []) then {_gapLen + 10} else {_pos distance ((_hitL select 0) select 0)};
        private _clearR = if (_hitR isEqualTo []) then {_gapLen + 10} else {_pos distance ((_hitR select 0) select 0)};

        if (_clearL > 7.5 || {_clearR > 7.5}) then {
            // Slalom cleanly through the wider gap between trees/buildings with gentle lift!
            private _latVec = if (_clearL >= _clearR) then {_left} else {_right};
            _desiredVel = (_desiredVel vectorMultiply 0.42) vectorAdd (_latVec vectorMultiply ((_desiredSpeed * 0.62) max 6.5)) vectorAdd [0, 0, 2.4];
        } else {
            // Both sides blocked (solid building wall or dense forest canopy) -> climb up and over!
            private _sidePick = if ((_drone getVariable ["mdu_ai_avoidBias", 1]) >= 0) then {_right} else {_left};
            _desiredVel = (_desiredVel vectorMultiply 0.30) vectorAdd (_sidePick vectorMultiply 3.5) vectorAdd [0, 0, 9.5];
        };
    } else {
        // Gentle forward-down probe to avoid clipping roofs/treetops while descending
        private _downDir = vectorNormalized (_dir vectorAdd [0, 0, -0.35]);
        private _hitDn = lineIntersectsSurfaces [_pos, _pos vectorAdd (_downDir vectorMultiply 6.5), _drone, objNull, true, 1, "GEOM", "VIEW"];
        if (count _hitDn > 0 && {(_desiredVel select 2) < 1.5}) then {
            _desiredVel set [2, ((_desiredVel select 2) max 0) + 4.5];
        };
    };

    // Keep safe minimum terrain clearance when not in final terminal impact
    private _minGroundASL = (getTerrainHeightASL _pos) + 2.6;
    if ((_pos select 2) < _minGroundASL && {(_desiredVel select 2) < 1}) then {
        _desiredVel set [2, 5.2];
    };
};

// 2) 3D Boids Anti-Chain-Reaction Swarm Separation (prevents friendly drones bunching inside blast radius!)
// Explosive FPV drones keep a wider 34m safety bubble so one shotgun/flak kill never chain-detonates an entire swarm!
private _isExplosiveFpv = ((_drone getVariable ["mdu_ai_style", ""]) in ["BLITZ", "STALKER"]);
private _minSepCheck = if (_isExplosiveFpv) then {12} else {10};
if (_avoidObs && {_dist > _minSepCheck}) then {
    private _mySide = _drone getVariable ["mdu_ai_side", side group _drone];
    private _sepDist = if (_isExplosiveFpv) then {34} else {24};
    private _sepDistSqr = _sepDist * _sepDist;
    private _sepGain = if (_isExplosiveFpv) then {14.5} else {11.5};
    private _sepVec = [0, 0, 0];
    private _sepCount = 0;

    {
        if (
            !isNull _x &&
            {_x != _drone} &&
            {alive _x} &&
            {_x isKindOf "Air"} &&
            {!(_x getVariable ["mdu_jammed", false])}
        ) then {
            private _oPos = getPosASL _x;
            if ((_pos distanceSqr _oPos) < _sepDistSqr && {((_x getVariable ["mdu_ai_side", side group _x]) isEqualTo _mySide)}) then {
                private _away = _pos vectorDiff _oPos;
                private _dOther = vectorMagnitude _away;
                if (_dOther > 0.1) then {
                    private _w = (1 - (_dOther / _sepDist)) ^ 1.35;
                    private _horiz = [_away select 0, _away select 1, 0];
                    private _hMag = vectorMagnitude _horiz;
                    if (_hMag < 0.2) then {
                        private _a = (random 360);
                        _horiz = [sin _a, cos _a, 0];
                    } else {
                        _horiz = _horiz vectorMultiply (1 / _hMag);
                    };
                    private _zPush = if ((_pos select 2) >= (_oPos select 2)) then {0.42} else {-0.24};
                    _sepVec = _sepVec vectorAdd ((_horiz vectorMultiply (_sepGain * _w)) vectorAdd [0, 0, 6.5 * _w * _zPush]);
                    _sepCount = _sepCount + 1;
                };
            };
        };
    } forEach allUnitsUAV;

    if (_sepCount > 0) then {
        _desiredVel = _desiredVel vectorAdd (_sepVec vectorMultiply (1 / (_sepCount min 3)));
    };
};

// Clamp total velocity to safe aerodynamic envelope
private _vMag = vectorMagnitude _desiredVel;
private _capSpd = (_maxSpeed * 1.18) max 10;
if (_vMag > _capSpd) then {
    _desiredVel = _desiredVel vectorMultiply (_capSpd / _vMag);
};

// Smooth velocity blend (respects Arma helicopter/quadcopter rotor inertia instead of snapping!)
private _curVel = velocity _drone;
private _safeBlend = (_blend min 0.45) max 0.05;
private _newVel = (_curVel vectorMultiply (1 - _safeBlend)) vectorAdd (_desiredVel vectorMultiply _safeBlend);

if (!isEngineOn _drone) then {
    _drone engineOn true;
};

// Velocity ONLY (never setDir/setVectorUp here or PhysX cancels translation!)
_drone setVelocity _newVel;

// Periodically update AI pilot doMove/flyInHeight so the UAV naturally faces its flight path
private _now = diag_tickTime;
if (_now >= (_drone getVariable ["mdu_ai_nextPilotHint", 0])) then {
    _drone setVariable ["mdu_ai_nextPilotHint", _now + 1.2];
    private _goalAGL = ASLToAGL _goalASL;
    private _wantH = ((_goalAGL select 2) max 5);
    _drone flyInHeight [_wantH, true];
    private _drv = driver _drone;
    if (!isNull _drv) then {
        _drv doMove _goalAGL;
    };
};
