/*
 * Author: Maxwa
 * Smooth physics steering helper for quadcopters & FPV drones with basic
 * terrain/tree/building obstacle clearance via lineIntersectsSurfaces.
 * Must be called where _drone is local.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Target Position ASL <ARRAY>
 * 2: Max Speed (m/s) <NUMBER>
 * 3: Acceleration Blend (0..1) <NUMBER>
 * 4: Enable Obstacle Hop <BOOL>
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
private _desiredSpeed = _maxSpeed min ((_dist * 1.4) max 1.2);
private _desiredVel = _dir vectorMultiply _desiredSpeed;

// Simple forward/ground obstacle clearance so drones climb cleanly over trees & roofs
if (_avoidObs) then {
    private _lookAhead = (_desiredSpeed * 0.9) max 6;
    private _probeEnd = _pos vectorAdd (_dir vectorMultiply _lookAhead);
    private _hits = lineIntersectsSurfaces [_pos, _probeEnd, _drone, objNull, true, 1, "GEOM", "VIEW"];
    if (count _hits > 0) then {
        // Climb over obstacle + slight lateral sidestep
        private _sideVec = [-(_dir select 1), _dir select 0, 0];
        _desiredVel = (_desiredVel vectorMultiply 0.45) vectorAdd (_sideVec vectorMultiply 4.5) vectorAdd [0, 0, 8.5];
    };

    // Keep minimum safe clearance above terrain when not diving
    private _minGroundASL = (getTerrainHeightASL _pos) + 2.2;
    if ((_pos select 2) < _minGroundASL && {(_desiredVel select 2) < 1}) then {
        _desiredVel set [2, 5.0];
    };
};

private _curVel = velocity _drone;
private _newVel = (_curVel vectorMultiply (1 - _blend)) vectorAdd (_desiredVel vectorMultiply _blend);

_drone engineOn true;
_drone setVelocity _newVel;

// Orient nose smoothly toward travel direction
private _hSpd = sqrt (((_newVel select 0) ^ 2) + ((_newVel select 1) ^ 2));
if (_hSpd > 0.6) then {
    private _yaw = (_newVel select 0) atan2 (_newVel select 1);
    private _pitchTilt = -((_hSpd / (_maxSpeed max 1)) * 18) min 22;
    _drone setDir _yaw;
    private _upVec = [-(sin _yaw) * (sin _pitchTilt), -(cos _yaw) * (sin _pitchTilt), cos _pitchTilt];
    _drone setVectorUp (vectorNormalized _upVec);
} else {
    _drone setVectorUp [0, 0, 1];
};
