/*
 * Author: Maxwa
 * Electronic Support Measures (ESM) scanner: detects active RF Jammer Backpacks
 * and active Static/Vehicle Jammers within 2.5x their jamming radius (min 250m),
 * because broadband jammers act as loud RF beacons far beyond their effective jam bubble!
 *
 * Arguments:
 * 0: Observer Unit <OBJECT>
 * 1: Max Search Range in meters <NUMBER> (Default 1200)
 * 2: Hostile Only <BOOL> (Default true)
 *
 * Return Value:
 * Array sorted nearest-first: [_srcObj, _dist, _bearing, _jamRad, _pwrIdx, _isHostile]
 */

params [
    ["_observer", player, [objNull]],
    ["_maxRange", 1200, [0]],
    ["_hostileOnly", true, [true]]
];

if (isNull _observer) exitWith {[]};
if !(missionNamespace getVariable ["mdu_detector_jammerEsm", true]) exitWith {[]};

private _obsPos  = getPosASL _observer;
private _obsSide = side group _observer;
private _found   = [];
private _seen    = [];

private _checkCandidate = {
    params ["_src"];
    if (isNull _src || {!alive _src} || {_src == _observer} || {_src in _seen}) exitWith {};
    private _st = _src getVariable ["mdu_jammerState", [false, 0, 0]];
    private _isBagOn = _st param [0, false];
    private _gunTx = _src getVariable ["mdu_ew_txActive", [false, 0, 0]];
    private _isGunOn = _gunTx param [0, false];
    if (!_isBagOn && {!_isGunOn}) exitWith {};

    // Use whichever active emitter on this unit/vehicle is radiating stronger right now
    private _rad = if (_isBagOn) then {_st param [1, 100]} else {0};
    private _pwrIdx = if (_isBagOn) then {_st param [2, 1]} else {0};
    if (_isGunOn) then {
        private _gRad = _gunTx param [1, 160];
        if (_gRad > _rad) then {
            _rad = _gRad;
            _pwrIdx = _gunTx param [2, 1];
        };
    };
    if (_rad <= 0) exitWith {};
    _seen pushBack _src;
    // Real EW physics: broadband jammer is detectable as an RF beacon far beyond its jam bubble
    // (LOW/MED ~2.5x min 250m; HIGH/OVERDRIVE blasts 3.25x -> 650m RF lighthouse!)
    private _esmMult = if (_pwrIdx >= 2) then {3.25} else {2.5};
    private _esmRange = (((_rad * _esmMult) max 250) min _maxRange);
    private _dist = _obsPos distance (getPosASL _src);
    if (_dist > _esmRange) exitWith {};

    private _sSide = _src getVariable ["mdu_jammerSide", side group _src];
    if (_sSide isEqualTo sideUnknown || {_sSide isEqualTo civilian}) then {
        _sSide = [east, west, independent, civilian] param [getNumber (configOf _src >> "side"), sideUnknown];
    };
    private _isHostile = [_obsSide, _sSide] call BIS_fnc_sideIsEnemy;
    if (_hostileOnly && {!_isHostile}) exitWith {};

    private _bearing = _observer getDir _src;
    _found pushBack [_dist, _src, _bearing, _rad, _pwrIdx, _isHostile];
};

// 1) Check active players + cached AI units with active Jammer Backpacks (1 Hz cache -> <0.04ms even with 200 AI!)
{[_x] call _checkCandidate;} forEach allPlayers;

private _nowJ = diag_tickTime;
if (_nowJ - (missionNamespace getVariable ["mdu_esm_aiJamCacheT", -10]) > 1.0) then {
    mdu_esm_aiJamCacheT = _nowJ;
    mdu_esm_aiJamCache = allUnits select {
        !isNull _x && {alive _x} && {!isPlayer _x} && {
            ((_x getVariable ["mdu_jammerState", [false, 0, 0]]) param [0, false]) ||
            {(_x getVariable ["mdu_ew_txActive", [false, 0, 0]]) param [0, false]}
        }
    };
};
{[_x] call _checkCandidate;} forEach (missionNamespace getVariable ["mdu_esm_aiJamCache", []]);

// 2) Check registered active Static / Vehicle Jammers (synced via publicVariable)
{[_x] call _checkCandidate;} forEach (missionNamespace getVariable ["mdu_jammer_staticSources", []]);

_found sort true;
_found apply {[_x select 1, _x select 0, _x select 2, _x select 3, _x select 4, _x select 5]}
