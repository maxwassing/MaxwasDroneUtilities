/*
 * Author: Maxwa
 * Optical Contrast Seeker & AR Datalink Pre-Lock for MDU C-UAS Interceptor Launcher (MDU_Launcher_CUAS).
 *   - Inside CLU Optics (GUNNER): tracks ANY airborne drone (incl. Crocus FPVs & Fiber-Optic) within 6.5 deg (1.35s lock).
 *   - In Hip-Fire with MDU AR Visor + CLU Battery: rapidly pre-locks (0.25s) onto any Scanner-tagged drone (yours or shared
 *     by friendly spotters within 500m) inside a 12 deg forward cone with clear LOS -> hip-fire guided launch!
 * Runs 100% client-side (0% server CPU).
 */

if (!hasInterface || {isNull player} || {!alive player}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
    mdu_cuas_acquiring = false;
    mdu_cuas_arPreLocked = false;
};

if ((currentWeapon player) != "MDU_Launcher_CUAS" || {visibleMap} || {dialog}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
    mdu_cuas_acquiring = false;
    mdu_cuas_arPreLocked = false;
};

private _hasCluPwr = (missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false]) || {(missionNamespace getVariable ["mdu_cuas_cluCharge", 0]) > 0.1};
if (!_hasCluPwr) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
    mdu_cuas_acquiring = false;
    mdu_cuas_arPreLocked = false;
    mdu_cuas_dist = 0;
};

private _inOptics = (cameraView == "GUNNER");
private _canArHip = (!_inOptics) &&
    {missionNamespace getVariable ["mdu_jammer_cuasArPreLock", true]} &&
    {[player] call MDU_fnc_hasArGoggles};

if (!_inOptics && {!_canArHip}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
    mdu_cuas_acquiring = false;
    mdu_cuas_arPreLocked = false;
    mdu_cuas_dist = 0;
};

private _minRng   = (missionNamespace getVariable ["mdu_jammer_cuasMinRange", 30]) max 15;
private _maxRng   = (missionNamespace getVariable ["mdu_jammer_cuasRange", 1000]) max 150;
private _lockTime = if (_canArHip) then {0.25} else {(missionNamespace getVariable ["mdu_jammer_cuasLockTime", 1.35]) max 0.35};
private _minDot   = if (_canArHip) then {cos 12.0} else {cos 6.5};
private _eyePos   = eyePos player;
private _aimDir   = player weaponDirection "MDU_Launcher_CUAS";
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

private _candidates = [];
if (_canArHip) then {
    // Hip-fire AR pre-lock ONLY works on drones actively tagged via Scanner Antenna (yours or shared by team!)
    private _pings = missionNamespace getVariable ["mdu_det_scnPings", nil];
    if (!isNil "_pings" && {count _pings > 0}) then {
        private _nowP = diag_tickTime;
        {
            _y params ["_d", "_exp"];
            if (!isNull _d && {alive _d} && {_nowP < _exp} && {_d isKindOf "Air"}) then {
                _candidates pushBackUnique _d;
            };
        } forEach _pings;
    };
} else {
    // Inside CLU optical sight: tracks ALL airborne drones (including untagged & Fiber-Optic!)
    _candidates = +allUnitsUAV;
    private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
    if !(_extra isEqualTo []) then {
        {
            if (alive _x && {_x isKindOf "Air"} && {(toLower (typeOf _x)) in _extra}) then {
                _candidates pushBackUnique _x;
            };
        } forEach vehicles;
    };
};

private _best = objNull;
private _bestDot = _minDot;
private _bestDist = 0;

{
    if (
        !isNull _x &&
        {alive _x} &&
        {_x isKindOf "Air"} &&
        {[_x] call MDU_fnc_isDrone} &&
        {isEngineOn _x || {((getPosATL _x) select 2) > 2.2}}
    ) then {
        private _tPos = getPosASL _x;
        private _dist = _eyePos distance _tPos;
        if (_dist >= _minRng && {_dist <= _maxRng}) then {
            private _dir = vectorNormalized (_tPos vectorDiff _eyePos);
            private _dot = _aimDir vectorDotProduct _dir;
            if (_dot > _bestDot) then {
                private _vis = [player, "VIEW", _x] checkVisibility [_eyePos, _tPos vectorAdd [0, 0, 0.25]];
                if ((_vis > 0.08) || {!terrainIntersectASL [_eyePos, _tPos vectorAdd [0, 0, 0.35]] && {!(lineIntersects [_eyePos, _tPos vectorAdd [0, 0, 0.25], player, _x])}}) then {
                    _bestDot = _dot;
                    _best = _x;
                    _bestDist = _dist;
                };
            };
        };
    };
} forEach _candidates;

private _now = diag_tickTime;
if (isNull _best) then {
    mdu_cuas_lockProg = (mdu_cuas_lockProg - 0.25) max 0;
    if (mdu_cuas_lockProg <= 0) then {
        mdu_cuas_target = objNull;
        mdu_cuas_arPreLocked = false;
    };
    mdu_cuas_locked = false;
    mdu_cuas_acquiring = false; // Instant dumbfire allowed again as soon as reticle leaves drone!
} else {
    mdu_cuas_arPreLocked = _canArHip;
    if (_best isNotEqualTo mdu_cuas_target) then {
        mdu_cuas_target = _best;
        mdu_cuas_lockProg = if (_canArHip) then {0.55} else {0.10};
        mdu_cuas_locked = false;
    } else {
        mdu_cuas_lockProg = (mdu_cuas_lockProg + (0.15 / _lockTime)) min 1.0;
        mdu_cuas_locked = (mdu_cuas_lockProg >= 1.0);
    };
    mdu_cuas_acquiring = !mdu_cuas_locked;

    // Play Stinger optical seeker tones in CLU optics, or lock confirmation tone when AR hip-fire pre-locked!
    if (_inOptics || {mdu_cuas_locked}) then {
        if (mdu_cuas_locked) then {
            if ((_now - mdu_cuas_lastTone) >= 0.36) then {
                mdu_cuas_lastTone = _now;
                playSound "MDU_CUAS_Lock";
            };
        } else {
            if ((_now - mdu_cuas_lastTone) >= 0.34) then {
                mdu_cuas_lastTone = _now;
                playSound "MDU_CUAS_Seek";
            };
        };
    };
};

mdu_cuas_dist = _bestDist;
