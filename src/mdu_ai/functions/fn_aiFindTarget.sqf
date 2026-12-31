/*
 * Author: Maxwa
 * Finds the best hostile target for an MDU AI drone, factoring in Scout relays,
 * target type filter ("ALL", "INFANTRY", "VEHICLES", "AIR", "DRONES"),
 * stationary/cover stealth modifiers, and optional preference for stationary targets (for droppers).
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Drone Side <SIDE>
 * 2: Detection Range <NUMBER>
 * 3: Target Filter ("ALL", "INFANTRY", "VEHICLES", "AIR", "DRONES") <STRING>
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

private _filterU = toUpper _filter;
private _allowAirDrones = _filterU in ["AIR", "DRONES"];

// Priority 0: Explicit commanded target (e.g. from MDU Drone Command Terminal "INTERCEPT LPDA TAG")
private _forced = _drone getVariable ["mdu_ai_forceTarget", objNull];
if (!isNull _forced && {alive _forced} && {(_drone distance _forced) <= ((_range * 2.5) max 1200)}) exitWith {
    _forced
};

// Check if a friendly Scout drone or EW Specialist recently relayed a target to this drone (uses synced time across Server/HC)
private _relayed = _drone getVariable ["mdu_ai_relayedTarget", [objNull, -999]];
_relayed params ["_rTgt", "_rTime"];
if (
    !isNull _rTgt &&
    {alive _rTgt} &&
    {(time - _rTime) < 25} &&
    {(_drone distance _rTgt) <= (_range * 1.8)} &&
    {!(_filterU == "DRONES") || {unitIsUAV _rTgt || {[_rTgt] call MDU_fnc_isDrone}}} &&
    {!(_filterU == "AIR") || {_rTgt isKindOf "Air"}}
) exitWith {
    _rTgt
};

private _dPos = getPosASL _drone;
private _types = switch (_filterU) do {
    case "INFANTRY": {["CAManBase"]};
    case "VEHICLES": {["LandVehicle", "Ship"]};
    case "AIR":      {["Air"]};
    case "DRONES":   {["Air"]};
    default          {["CAManBase", "LandVehicle", "Air"]};
};

private _near = (ASLToAGL _dPos) nearEntities [_types, _range];

// For AIR / DRONES filters, union with allUnitsUAV so high-altitude UAVs are never missed
if (_allowAirDrones) then {
    {
        if (!isNull _x && {alive _x} && {_x != _drone} && {_x isKindOf "Air"} && {(_dPos distance (getPosASL _x)) <= _range}) then {
            _near pushBackUnique _x;
        };
    } forEach allUnitsUAV;
};

private _best = objNull;
private _bestScore = 1e9;

{
    private _cand = _x;
    private _isUavCand = (unitIsUAV _cand) || {[_cand] call MDU_fnc_isDrone};
    private _passesType = if (_filterU == "DRONES") then {
        _isUavCand
    } else {
        if (_allowAirDrones) then {true} else {!_isUavCand}
    };

    if (
        !isNull _cand &&
        {alive _cand} &&
        {_cand != _drone} &&
        {!(_cand isKindOf "HeadlessClient_F")} &&
        {_passesType}
    ) then {
        private _cSide = side group _cand;
        if (_cSide isEqualTo sideUnknown || {_cSide isEqualTo civilian}) then {
            _cSide = [east, west, independent, civilian] param [getNumber (configOf _cand >> "side"), sideUnknown];
        };

        if ([_droneSide, _cSide] call BIS_fnc_sideIsEnemy) then {
            private _cPos = getPosASL _cand;
            private _dist = _dPos distance _cPos;

            // Ground stealth: stationary crouched/prone infantry are harder to spot at max range
            private _effMax = _range;
            if (_cand isKindOf "CAManBase" && {abs (speed _cand) < 2.2} && {(stance _cand) in ["CROUCH", "PRONE"]}) then {
                _effMax = _range * 0.84;
            };

            if (_dist <= _effMax) then {
                private _eyeFrom = if (_drone isKindOf "Air") then {_dPos vectorAdd [0, 0, -0.45]} else {_dPos vectorAdd [0, 0, 1.5]};
                private _eyeTo = _cPos vectorAdd [0, 0, if (_isUavCand) then {0.25} else {1.1}];
                private _vis = [_drone, "VIEW", _cand] checkVisibility [_eyeFrom, _eyeTo];
                private _losClear = (_vis > 0.08) || {_dist < 55} || {
                    !terrainIntersectASL [_eyeFrom, _eyeTo] &&
                    {!(lineIntersects [_eyeFrom, _eyeTo, _drone, _cand])}
                };
                if (_losClear) then {
                    private _score = _dist;
                    // Droppers prefer slow/stationary targets in cover
                    if (_preferStatic && {abs (speed _cand) < 4}) then {
                        _score = _score * 0.65;
                    };
                    // Interceptors prioritize enemy drones/aircraft actively airborne
                    if (_allowAirDrones && {_isUavCand}) then {
                        _score = _score * 0.82;
                    };
                    // Swarm target deconfliction: strongly discourage stacking multiple drones on the same target!
                    private _claim = _cand getVariable ["mdu_ai_claimedBy", [objNull, -999]];
                    _claim params ["_claimer", "_claimT"];
                    if (!isNull _claimer && {alive _claimer} && {_claimer != _drone} && {(time - _claimT) < 14}) then {
                        _score = _score + 165;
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
        };
    };
} forEach _near;

if (!isNull _best) then {
    _best setVariable ["mdu_ai_claimedBy", [_drone, time], false];
};

_best
