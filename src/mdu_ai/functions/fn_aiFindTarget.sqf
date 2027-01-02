/*
 * Author: Maxwa
 * Finds the best hostile target for an MDU AI drone, factoring in Scout relays,
 * per-drone 5-category Target Filter Checkmarks (mdu_ai_targetMask:
 *   [Infantry, Light Vehicles, Heavy Armor, Helis/Air, Enemy Drones]),
 * legacy string filter ("ALL", "INFANTRY", "VEHICLES", "AIR", "DRONES"),
 * stationary/cover stealth modifiers, and optional preference for stationary targets.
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
    ["_preferStatic", false, [false]],
    ["_huntBuildings", false, [false]]
];

if (isNull _drone || {!alive _drone}) exitWith {objNull};

// Optically blinded by an MDU Optical Laser Dazzler -> cannot acquire or track any target until glare clears!
if (time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])) exitWith {objNull};

// Active high-altitude RELAY drone boosts linked RF drones' spotting reach (1.45x) & anti-stealth tracking!
private _relayBoost = time < (_drone getVariable ["mdu_ai_relayBoostUntil", -999]);
if (_relayBoost) then {
    _range = round (_range * 1.45);
};

private _filterU = toUpper _filter;
private _mask = _drone getVariable ["mdu_ai_targetMask", []];
private _hasMask = (_mask isEqualType []) && {count _mask >= 5};

// Unified candidate category matcher (honors explicit 5-checkmark mdu_ai_targetMask first, else legacy _filter)
// Role-safety: DROPPER drones never try to drop gravity bombs on airborne Air/UAV targets even when [X] DRONES is checked for Interceptors!
private _isDropperStyle = ((_drone getVariable ["mdu_ai_style", ""]) == "DROPPER");
private _matchesFilter = {
    params ["_cand"];
    if (_isDropperStyle && {_cand isKindOf "Air"} && {((getPosATL _cand) select 2) > 4.0}) exitWith {false};
    private _isUav = (unitIsUAV _cand) || {[_cand] call MDU_fnc_isDrone};
    if (_hasMask) exitWith {
        if (_isUav) exitWith {_mask select 4};
        if (_cand isKindOf "Air") exitWith {_mask select 3};
        if (_cand isKindOf "Tank" || {_cand isKindOf "Wheeled_APC_F"}) exitWith {_mask select 2};
        if (_cand isKindOf "LandVehicle" || {_cand isKindOf "Ship"} || {_cand isKindOf "StaticWeapon"}) exitWith {_mask select 1};
        if (_cand isKindOf "CAManBase") exitWith {_mask select 0};
        false
    };
    switch (_filterU) do {
        case "INFANTRY": {(!_isUav) && {_cand isKindOf "CAManBase"}};
        case "VEHICLES": {(!_isUav) && {(_cand isKindOf "LandVehicle") || {_cand isKindOf "Ship"}}};
        case "AIR":      {_cand isKindOf "Air"};
        case "DRONES":   {_isUav};
        default          {!_isUav};
    }
};

private _allowAirDrones = if (_hasMask) then {(_mask select 3) || {_mask select 4}} else {_filterU in ["AIR", "DRONES"]};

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
    {[_rTgt] call _matchesFilter}
) exitWith {
    _rTgt
};

private _dPos = getPosASL _drone;
private _types = if (_hasMask) then {
    private _t = [];
    if (_mask select 0) then {_t pushBack "CAManBase";};
    if ((_mask select 1) || {_mask select 2}) then {_t pushBack "LandVehicle"; _t pushBack "Ship"; _t pushBack "StaticWeapon";};
    if ((_mask select 3) || {_mask select 4}) then {_t pushBack "Air";};
    _t
} else {
    switch (_filterU) do {
        case "INFANTRY": {["CAManBase"]};
        case "VEHICLES": {["LandVehicle", "Ship"]};
        case "AIR":      {["Air"]};
        case "DRONES":   {["Air"]};
        default          {["CAManBase", "LandVehicle", "Ship", "Air"]};
    }
};

private _near = if (_types isEqualTo []) then {[]} else {(ASLToAGL _dPos) nearEntities [_types, _range]};

// Whenever AIR or DRONES are enabled, union with allUnitsUAV so high-altitude UAVs & UGVs are never missed
if (_allowAirDrones) then {
    {
        if (!isNull _x && {alive _x} && {_x != _drone} && {(_dPos distance (getPosASL _x)) <= _range}) then {
            _near pushBackUnique _x;
        };
    } forEach allUnitsUAV;
};

private _best = objNull;
private _bestScore = 1e9;

{
    private _cand = _x;
    if (
        !isNull _cand &&
        {alive _cand} &&
        {_cand != _drone} &&
        {!(_cand isKindOf "HeadlessClient_F")} &&
        {[_cand] call _matchesFilter}
    ) then {
        private _cSide = side group _cand;
        if (_cSide isEqualTo sideUnknown || {_cSide isEqualTo civilian}) then {
            _cSide = [east, west, independent, civilian] param [getNumber (configOf _cand >> "side"), sideUnknown];
        };

        if ([_droneSide, _cSide] call BIS_fnc_sideIsEnemy) then {
            private _cPos = getPosASL _cand;
            private _dist = _dPos distance _cPos;

            // Ground stealth: stationary crouched/prone infantry are harder to spot at max range (less effective under active RELAY!)
            private _effMax = _range;
            if (_cand isKindOf "CAManBase" && {abs (speed _cand) < 2.2} && {(stance _cand) in ["CROUCH", "PRONE"]}) then {
                _effMax = _range * (if (_relayBoost) then {0.93} else {0.84});
            };

            if (_dist <= _effMax) then {
                private _isUavCand = (unitIsUAV _cand) || {[_cand] call MDU_fnc_isDrone};
                private _isBunkerDrone = _drone getVariable ["mdu_ai_bunkerBuster", false];

                // Pre-compute non-building base score BEFORE running expensive visibility/raycast queries!
                // (Skips 80%+ of raycasts in 100-unit clan battles while preserving exact same target choice!)
                private _baseScore = _dist;
                if (_preferStatic && {abs (speed _cand) < 4}) then {
                    _baseScore = _baseScore * 0.65;
                };
                if (_allowAirDrones && {_isUavCand}) then {
                    _baseScore = _baseScore * 0.82;
                };
                private _claim = _cand getVariable ["mdu_ai_claimedBy", [objNull, -999]];
                _claim params ["_claimer", "_claimT"];
                if (!isNull _claimer && {alive _claimer} && {_claimer != _drone} && {(time - _claimT) < 14}) then {
                    _baseScore = _baseScore + 165;
                };
                if (isPlayer _cand) then {
                    _baseScore = _baseScore * 0.85;
                };
                private _minPossibleScore = if (_huntBuildings && {_isBunkerDrone} && {_cand isKindOf "CAManBase"}) then {_baseScore * 0.55} else {_baseScore};

                if (_minPossibleScore < _bestScore) then {
                    private _isSleepGnd = _drone getVariable ["mdu_ai_sleeping", false];
                    private _eyeFrom = if (_drone isKindOf "Air" && {!_isSleepGnd}) then {
                        _dPos vectorAdd [0, 0, -0.45]
                    } else {
                        _dPos vectorAdd [0, 0, if (_isSleepGnd) then {0.65} else {2.0}]
                    };
                    private _eyeTo = _cPos vectorAdd [0, 0, if (_isUavCand) then {0.25} else {1.1}];
                    private _vis = [_drone, "VIEW", _cand] checkVisibility [_eyeFrom, _eyeTo];
                    private _losClear = (_vis > 0.08) || {_dist < 55} || {
                        !terrainIntersectASL [_eyeFrom, _eyeTo] &&
                        {!(lineIntersects [_eyeFrom, _eyeTo, _drone, _cand])}
                    };

                    // Building-Hunter tracking (Droppers & 14 kg Baba Yaga Bunker-Buster):
                    // Track infantry taking shelter inside a House/Building so the Dropper can bomb the roof directly!
                    private _inBldgBonus = false;
                    if (!_losClear && {_huntBuildings} && {_cand isKindOf "CAManBase"} && {_dist <= (_effMax * 0.88)}) then {
                        private _knownIn = _isBunkerDrone || {_dist <= 185} || {(_droneSide knowsAbout _cand) > 0.35};
                        if (_knownIn) then {
                            private _roofHits = lineIntersectsSurfaces [
                                _cPos vectorAdd [0, 0, 0.8],
                                _cPos vectorAdd [0, 0, 32],
                                _cand, _drone, true, 1, "GEOM", "VIEW"
                            ];
                            if !(_roofHits isEqualTo []) then {
                                (_roofHits select 0) params ["_rPosASL", "", "_rObj"];
                                if (!isNull _rObj && {_rObj isKindOf "House" || {_rObj isKindOf "Building"}}) then {
                                    if (!terrainIntersectASL [_eyeFrom, _rPosASL vectorAdd [0, 0, 0.8]]) then {
                                        _losClear = true;
                                        _inBldgBonus = true;
                                    };
                                };
                            };
                        };
                    };

                    if (_losClear) then {
                        private _score = _baseScore;
                        if (_inBldgBonus && {_isBunkerDrone}) then {
                            _score = _score * 0.55;
                        };
                        if (_score < _bestScore) then {
                            _bestScore = _score;
                            _best = _cand;
                        };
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
