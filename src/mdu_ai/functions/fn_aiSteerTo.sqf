/*
 * Author: Maxwa
 * Smooth PhysX-safe velocity steering helper for quadcopters & FPV drones with
 * terrain/tree/building obstacle clearance via lineIntersectsSurfaces.
 *
 * IMPORTANT ARMA 3 ENGINE RULE:
 *   Never call setDir / setVectorUp / setVectorDirAndUp on every tick alongside setVelocity!
 *   Doing so cancels PhysX translation on that frame (making drones crawl at ~0.5 m/s while
 *   reporting 15+ m/s). Instead, apply smooth velocity only and periodically feed doMove +
 *   flyInHeight so Arma's UAV pilot naturally banks/turns the nose toward the goal!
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
private _desiredSpeed = _maxSpeed min ((_dist * 1.45) max 1.4);
private _desiredVel = _dir vectorMultiply _desiredSpeed;

// Forward & terrain obstacle clearance so drones climb cleanly over trees & roofs
if (_avoidObs) then {
    private _lookAhead = (_desiredSpeed * 0.9) max 6;
    private _probeEnd = _pos vectorAdd (_dir vectorMultiply _lookAhead);
    private _hits = lineIntersectsSurfaces [_pos, _probeEnd, _drone, objNull, true, 1, "GEOM", "VIEW"];
    if (count _hits > 0) then {
        private _sideVec = [-(_dir select 1), _dir select 0, 0];
        _desiredVel = (_desiredVel vectorMultiply 0.45) vectorAdd (_sideVec vectorMultiply 4.5) vectorAdd [0, 0, 8.5];
    };

    // Keep safe minimum terrain clearance when not in terminal dive
    private _minGroundASL = (getTerrainHeightASL _pos) + 2.5;
    if ((_pos select 2) < _minGroundASL && {(_desiredVel select 2) < 1}) then {
        _desiredVel set [2, 5.0];
    };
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
