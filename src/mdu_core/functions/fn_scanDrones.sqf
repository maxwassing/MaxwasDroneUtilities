/*
 * Author: Maxwa
 * Scans for all active RF-emitting drones & UGVs within range of an observer unit.
 * Uses a lightweight candidate cache to keep FPS high even in drone swarms.
 *
 * Arguments:
 * 0: Observer Unit <OBJECT>
 * 1: Max Range in meters <NUMBER>
 * 2: Hostile Only <BOOL> (Optional, default false)
 *
 * Return Value:
 * Array of contacts sorted by ascending distance:
 *   [_drone, _dist, _bearing, _category, _freqMHz, _bandLabel, _isHostile]
 */

params [
    ["_observer", player, [objNull]],
    ["_maxRange", 1000, [0]],
    ["_hostileOnly", false, [false]]
];

if (isNull _observer) exitWith {[]};

// Refresh global drone candidate cache at most twice per second
private _now = diag_tickTime;
if (_now - (missionNamespace getVariable ["mdu_core_cacheTime", -10]) > 0.45) then {
    private _candidates = +allUnitsUAV;

    // Also pick up any extra mod vehicles that did not register in allUnitsUAV
    private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
    if !(_extra isEqualTo []) then {
        {
            if (alive _x && {(toLower (typeOf _x)) in _extra}) then {
                _candidates pushBackUnique _x;
            };
        } forEach vehicles;
    };

    mdu_core_droneCache = _candidates select {
        !isNull _x && {alive _x} && {[_x] call MDU_fnc_isDrone}
    };
    mdu_core_cacheTime = _now;
};

private _obsPos = getPosASL _observer;
private _obsVeh = vehicle _observer;
private _obsSide = side group _observer;
private _contacts = [];

{
    private _drone = _x;
    if (
        !isNull _drone &&
        {alive _drone} &&
        {_drone != _obsVeh} &&
        {!([_drone] call MDU_fnc_isFiberOptic)} &&
        {[_drone] call MDU_fnc_isDroneActive}
    ) then {
        private _dist = _obsPos distance (getPosASL _drone);
        if (_dist <= _maxRange) then {
            // Determine side safely (fallback to config side if unmanned/resetting)
            private _uavSide = side group _drone;
            if (_uavSide isEqualTo sideUnknown || {_uavSide isEqualTo civilian}) then {
                private _cfgSide = getNumber (configOf _drone >> "side");
                _uavSide = [east, west, independent, civilian] param [_cfgSide, sideUnknown];
            };
            private _isHostile = [_obsSide, _uavSide] call BIS_fnc_sideIsEnemy;

            if (!_hostileOnly || {_isHostile}) then {
                private _bearing = _observer getDir _drone;
                private _cat = [_drone] call MDU_fnc_getDroneCategory;
                ([_drone] call MDU_fnc_getDroneFrequency) params ["_freqMHz", "_bandLabel"];
                _contacts pushBack [_dist, _drone, _bearing, _cat, _freqMHz, _bandLabel, _isHostile];
            };
        };
    };
} forEach (missionNamespace getVariable ["mdu_core_droneCache", []]);

// Sort nearest first
_contacts sort true;

// Return clean tuple order: [_drone, _dist, _bearing, _category, _freqMHz, _bandLabel, _isHostile]
_contacts apply {
    [_x select 1, _x select 0, _x select 2, _x select 3, _x select 4, _x select 5, _x select 6]
}
