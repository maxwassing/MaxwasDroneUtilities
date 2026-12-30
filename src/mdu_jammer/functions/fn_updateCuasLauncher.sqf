/*
 * Author: Maxwa
 * Optical Contrast Seeker for the MDU C-UAS Interceptor Launcher (MDU_Launcher_CUAS).
 * Tracks ANY airborne drone or UAV (including cold irTarget=0 Crocus FPVs, Tura, AP-5,
 * Darter, Falcon, AND RF-immune Fiber-Optic drones!) within 30-1000m (CBA configurable)
 * inside a 6.5 deg optical cone with clear visual line-of-sight!
 * Runs 100% client-side (0% server CPU).
 */

if (!hasInterface || {isNull player} || {!alive player}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
};

if ((currentWeapon player) != "MDU_Launcher_CUAS" || {visibleMap} || {dialog}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
};

// Realistic CLU rule: optical seeker ONLY operates when looking through the launcher sight (GUNNER) AND CLU battery is charged!
private _hasCluPwr = (missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false]) || {(missionNamespace getVariable ["mdu_cuas_cluCharge", 0]) > 0.1};
if (!_hasCluPwr || {cameraView != "GUNNER"}) exitWith {
    mdu_cuas_target = objNull;
    mdu_cuas_lockProg = 0;
    mdu_cuas_locked = false;
    mdu_cuas_dist = 0;
};

private _minRng   = (missionNamespace getVariable ["mdu_jammer_cuasMinRange", 30]) max 15;
private _maxRng   = (missionNamespace getVariable ["mdu_jammer_cuasRange", 1000]) max 150;
private _lockTime = (missionNamespace getVariable ["mdu_jammer_cuasLockTime", 1.35]) max 0.35;
private _minDot   = cos 6.5;
private _eyePos   = eyePos player;
private _aimDir   = player weaponDirection "MDU_Launcher_CUAS";
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

// Collect ALL airborne drones (including Fiber-Optic because this is an OPTICAL seeker!)
private _candidates = +allUnitsUAV;
private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
if !(_extra isEqualTo []) then {
    {
        if (alive _x && {_x isKindOf "Air"} && {(toLower (typeOf _x)) in _extra}) then {
            _candidates pushBackUnique _x;
        };
    } forEach vehicles;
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
    mdu_cuas_lockProg = (mdu_cuas_lockProg - 0.18) max 0;
    if (mdu_cuas_lockProg <= 0) then {
        mdu_cuas_target = objNull;
    };
    mdu_cuas_locked = false;
} else {
    if (_best isNotEqualTo mdu_cuas_target) then {
        mdu_cuas_target = _best;
        mdu_cuas_lockProg = 0.10;
        mdu_cuas_locked = false;
    } else {
        mdu_cuas_lockProg = (mdu_cuas_lockProg + (0.15 / _lockTime)) min 1.0;
        mdu_cuas_locked = (mdu_cuas_lockProg >= 1.0);
    };

    // Only play Stinger-style optical seeker tones when aiming down optics or locked!
    private _inOptics = (cameraView == "GUNNER");
    if (_inOptics || {mdu_cuas_locked}) then {
        if (mdu_cuas_locked) then {
            if ((_now - mdu_cuas_lastTone) >= 0.32) then {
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
