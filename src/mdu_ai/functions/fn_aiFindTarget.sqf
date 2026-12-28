/*
 * Author: Maxwa
 * Finds the best hostile target for an MDU AI drone, factoring in Scout relays,
 * target type filter, and optional preference for stationary/in-cover targets (for droppers).
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Drone Side <SIDE>
 * 2: Detection Range <NUMBER>
 * 3: Target Filter ("ALL", "INFANTRY", "VEHICLES", "AIR") <STRING>
 * 4: Prefer Stationary Targets <BOOL>
 *
 * Return Value:
 * <OBJECT> Target or objNull
 */

params [
    ["_drone", objNull, [objNull]],
    ["_droneSide", east, [east]],
    ["_range", 350, [0]],
    ["_filter", "ALL", [""]],
    ["_preferStatic", false, [false]]
];

if (isNull _drone || {!alive _drone}) exitWith {objNull};

// Check if a friendly Scout drone recently relayed a target to this drone
private _relayed = _drone getVariable ["mdu_ai_relayedTarget", [objNull, -999]];
_relayed params ["_rTgt", "_rTime"];
if (!isNull _rTgt && {alive _rTgt} && {(diag_tickTime - _rTime) < 25} && {(_drone distance _rTgt) <= (_range * 1.8)}) exitWith {
    _rTgt
};

private _dPos = getPosASL _drone;
private _types = switch (toUpper _filter) do {
    case "INFANTRY": {["CAManBase"]};
    case "VEHICLES": {["LandVehicle", "Ship"]};
    case "AIR":      {["Air"]};
    default          {["CAManBase", "LandVehicle", "Air"]};
};

private _near = (ASLToAGL _dPos) nearEntities [_types, _range];
private _best = objNull;
private _bestScore = 1e9;

{
    private _cand = _x;
    if (
        !isNull _cand &&
        {alive _cand} &&
        {_cand != _drone} &&
        {!(_cand isKindOf "HeadlessClient_F")} &&
        {!(unitIsUAV _cand)} &&
        {[_droneSide, side group _cand] call BIS_fnc_sideIsEnemy}
    ) then {
        private _dist = _dPos distance (getPosASL _cand);
        private _vis = [_drone, "VIEW", _cand] checkVisibility [_dPos vectorAdd [0, 0, -0.3], (getPosASL _cand) vectorAdd [0, 0, 1.0]];
        if (_vis > 0.08 || {_dist < 55}) then {
            private _score = _dist;
            // Droppers prefer slow/stationary targets in cover
            if (_preferStatic && {abs (speed _cand) < 4}) then {
                _score = _score * 0.65;
            };
            // Slight priority for player targets
            if (isPlayer _cand) then {
                _score = _score * 0.85;
            };
            if (_score < _bestScore) then {
                _bestScore = _score;
                _best = _cand;
            };
        };
    };
} forEach _near;

_best
