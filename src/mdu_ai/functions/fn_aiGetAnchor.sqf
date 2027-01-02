/*
 * Author: Maxwa
 * Resolves live tactical anchor, effective radius, hold-fire state, forced target,
 * transit-gate flag, and order-scoped search radius cap so every drone cleanly obeys
 * ESCORT, STRIKE, STRIKE_HARD, INTERCEPT, GUARD, and HOLD_FIRE orders without wandering off!
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Default Home Position ASL <ARRAY>
 * 2: Default Patrol Radius <NUMBER>
 *
 * Return Value:
 * [_anchorASL, _effRad, _holdFire, _forceTarget, _transitOnly, _searchCap]
 */

params [
    ["_drone", objNull, [objNull]],
    ["_defaultCenter", [0, 0, 0], [[]]],
    ["_defaultRad", 180, [0]]
];

if (isNull _drone) exitWith {[_defaultCenter, _defaultRad, false, objNull, false, 0]};

private _order = toUpper (_drone getVariable ["mdu_ai_order", "GUARD"]);
private _holdFire = _drone getVariable ["mdu_ai_holdFire", false];
private _forceTgt = _drone getVariable ["mdu_ai_forceTarget", objNull];
if (!isNull _forceTgt && {!alive _forceTgt}) then {
    _forceTgt = objNull;
    _drone setVariable ["mdu_ai_forceTarget", objNull, true];
};

private _anchor = _drone getVariable ["mdu_ai_home", _defaultCenter];
private _effRad = _defaultRad;
private _transitOnly = false;
private _searchCap = 0;

private _isPlane = _drone isKindOf "Plane";
private _isHeavyHeli = (_drone isKindOf "Helicopter") && {(sizeOf (typeOf _drone)) >= 8};

switch (_order) do {
    case "ESCORT": {
        private _follow = _drone getVariable ["mdu_ai_followObj", objNull];
        if (!isNull _follow && {alive _follow}) then {
            _anchor = getPosASL _follow;
            _effRad = if (_isPlane) then {620} else {if (_isHeavyHeli) then {220} else {(_defaultRad min 75) max 42}};
            _searchCap = if (_isPlane) then {1400} else {if (_isHeavyHeli) then {650} else {200}};
        };
    };
    case "STRIKE": {
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            _effRad = if (_isPlane) then {600} else {if (_isHeavyHeli) then {240} else {(_defaultRad min 135) max 85}};
            _searchCap = if (_isPlane) then {1400} else {if (_isHeavyHeli) then {700} else {260}};
        };
    };
    case "STRIKE_HARD": {
        // Hard Strike: fly directly to the designated map/camera coordinate FIRST without stopping en-route;
        // arrival radius scales cleanly with platform turning radius (65m quad / 160m heavy heli / 420m plane)!
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            private _distToStrike = (getPosASL _drone) distance2D _anchor;
            private _arriveDist = if (_isPlane) then {420} else {if (_isHeavyHeli) then {160} else {65}};
            private _arrived = _drone getVariable ["mdu_ai_strikeArrived", false];
            if (!_arrived) then {
                if (_distToStrike <= _arriveDist) then {
                    _drone setVariable ["mdu_ai_strikeArrived", true, false];
                    _arrived = true;
                } else {
                    _transitOnly = true;
                };
            };
            _effRad = if (_isPlane) then {580} else {if (_isHeavyHeli) then {200} else {if (_arrived) then {24} else {18}}};
            _searchCap = if (_isPlane) then {1100} else {if (_isHeavyHeli) then {550} else {165}};
        };
    };
    default {
        // GUARD: hold home position
    };
};

[_anchor, _effRad, _holdFire, _forceTgt, _transitOnly, _searchCap]
