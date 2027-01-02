/*
 * Author: Maxwa
 * 40mm Raytheon Pike Semi-Active Laser (SAL) Mini-Missile Guidance (up to 2000m, UGL-fired!).
 *
 * Authentic 2-stage Pike flight profile:
 *   1) Soft-launch (~0.26s / ~13m safely ahead of barrel — zero backblast on grenadier!).
 *   2) Mid-air rocket motor ignition (MDU_Ammo_40mm_Pike_Motor + 3D ignition roar & exhaust flash).
 *   3) Proportional SAL guidance (33 Hz, client-local, 0 server CPU) homing onto any active
 *      friendly LaserTarget (handheld Laserdesignator, SOFLAM, Drone40 Recon UAV laser, ACE laser!)
 *      within 2000m and +/-48 deg forward seeker cone (68 deg/s realistic turn limit).
 *   4) If no laser is lit, flies straight & flat as an unguided 40mm micro-rocket!
 */

params [
    ["_shooter", objNull, [objNull]],
    ["_launchProj", objNull, [objNull]]
];

if (isNull _shooter || {isNull _launchProj}) exitWith {};

[_shooter, _launchProj] spawn {
    params ["_unit", "_shell"];
    private _side = side group _unit;
    private _maxRange = (missionNamespace getVariable ["mdu_jammer_pikeMaxRange", 2000]) max 400;

    // Stage 1: Safe soft-launch glide (~0.24s / ~12m clear of shooter's face!)
    private _tIgn = diag_tickTime + 0.24;
    private _ignASL = getPosASL _shell;
    private _ignDir = vectorNormalized (velocity _shell);
    if (_ignDir isEqualTo [0, 0, 0]) then {_ignDir = getCameraViewDirection _unit;};

    while {!isNull _shell && {diag_tickTime < _tIgn}} do {
        _ignASL = getPosASL _shell;
        private _v = velocity _shell;
        if (vectorMagnitude _v > 1.0) then {_ignDir = vectorNormalized _v;};
        uiSleep 0.02;
    };

    // Abort cleanly if the soft-launch shell impacted a wall/obstacle before safe arming distance
    if (isNull _shell) exitWith {};
    deleteVehicle _shell;

    // Stage 2: Ignite Pike rocket motor!
    ["PIKE_IGNITE", _ignASL] remoteExecCall ["MDU_fnc_drone40Fx", 0];

    private _msl = createVehicle ["MDU_Ammo_40mm_Pike_Motor", ASLToAGL _ignASL, [], 0, "CAN_COLLIDE"];
    if (isNull _msl) exitWith {};
    _msl setPosASL _ignASL;
    private _curDir = vectorNormalized _ignDir;
    private _curSpd = 92;
    _msl setVectorDirAndUp [_curDir, [0, 0, 1]];
    _msl setVelocity (_curDir vectorMultiply _curSpd);

    private _sideLaserCls = switch (_side) do {
        case east:        {"LaserTargetE"};
        case independent: {"LaserTargetI"};
        default           {"LaserTargetW"};
    };

    private _tEnd = diag_tickTime + 15.0;
    private _announcedLock = false;
    private _lockedLaser = objNull;

    // Stage 3: Smooth adaptive-rate Semi-Active Laser (SAL) guidance loop (33 Hz cruise -> 66 Hz terminal precision!)
    while {!isNull _msl && {diag_tickTime < _tEnd}} do {
        private _mASL = getPosASL _msl;
        private _dt = 0.03;

        // Scan for best active LaserTarget inside +/-48 deg forward seeker cone (prefers friendly side!)
        private _bestLaser = objNull;
        private _bestScore = 1e9;
        private _bestDist = 9999;
        {
            if (!isNull _x) then {
                private _lASL = getPosASL _x;
                private _toL = _lASL vectorDiff _mASL;
                private _dist = vectorMagnitude _toL;
                if (_dist > 1.5 && {_dist <= _maxRange}) then {
                    private _toDir = _toL vectorMultiply (1 / _dist);
                    private _dot = _curDir vectorDotProduct _toDir;
                    if (_dot >= 0.65) then { // ~49 deg half-angle SAL seeker FOV
                        private _isOwn = (_x isKindOf _sideLaserCls);
                        private _score = _dist * (if (_isOwn) then {0.5} else {1.0});
                        if (_score < _bestScore) then {
                            _bestScore = _score;
                            _bestLaser = _x;
                            _bestDist = _dist;
                        };
                    };
                };
            };
        } forEach (entities "LaserTarget");

        if (!isNull _bestLaser && {_bestDist < 65}) then {_dt = 0.015;};
        _curSpd = (_curSpd + (68 * _dt)) min 165;
        private _maxTurn = (if (_bestDist < 85) then {96} else {82}) * _dt;

        if (!isNull _bestLaser) then {
            _lockedLaser = _bestLaser;
            if (!_announcedLock) then {
                _announcedLock = true;
                _unit setVariable ["mdu_pike_lastGuided", [true, _bestLaser, diag_tickTime], true];
                if (hasInterface && {_unit == player}) then {
                    systemChat format ["[MDU Pike 40mm] SAL LASER LOCKED (%1m) — guiding to impact!", round _bestDist];
                };
            };

            private _wantDir = vectorNormalized ((getPosASL _bestLaser) vectorDiff _mASL);
            private _cosAng = ((_curDir vectorDotProduct _wantDir) max -1) min 1;
            private _ang = acos _cosAng;
            if (_ang > 0.12) then {
                private _frac = (_maxTurn / _ang) min 1;
                _curDir = vectorNormalized ((_curDir vectorMultiply (1 - _frac)) vectorAdd (_wantDir vectorMultiply _frac));
            } else {
                _curDir = _wantDir;
            };
        };

        // Keep stable up-vector and nose-aligned velocity (gravity-compensated for pinpoint laser impact!)
        private _right = _curDir vectorCrossProduct [0, 0, 1];
        private _up = if (vectorMagnitude _right < 0.05) then {[0, 1, 0]} else {vectorNormalized (_right vectorCrossProduct _curDir)};
        _msl setVectorDirAndUp [_curDir, _up];
        private _velCmd = (_curDir vectorMultiply _curSpd) vectorAdd [0, 0, 9.81 * _dt * 0.5];
        _msl setVelocity _velCmd;
        uiSleep _dt;
    };
};
