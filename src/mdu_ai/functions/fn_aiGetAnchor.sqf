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

switch (_order) do {
    case "ESCORT": {
        private _follow = _drone getVariable ["mdu_ai_followObj", objNull];
        if (!isNull _follow && {alive _follow}) then {
            _anchor = getPosASL _follow;
            _effRad = (_defaultRad min 75) max 42;
            _searchCap = 200; // Defend around the squad without abandoning them 450m away!
        };
    };
    case "STRIKE": {
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            _effRad = (_defaultRad min 135) max 85;
            _searchCap = 260;
        };
    };
    case "STRIKE_HARD": {
        // Hard Strike: fly directly to the designated map/camera coordinate FIRST without stopping en-route;
        // once within 65m, scan within 165m of the target area — and hover tightly (~24m) right on station if empty!
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            private _distToStrike = (getPosASL _drone) distance2D _anchor;
            private _arrived = _drone getVariable ["mdu_ai_strikeArrived", false];
            if (!_arrived) then {
                if (_distToStrike <= 65) then {
                    _drone setVariable ["mdu_ai_strikeArrived", true, false];
                    _arrived = true;
                } else {
                    _transitOnly = true;
                };
            };
            _effRad = if (_arrived) then {24} else {18};
            _searchCap = 165;
        };
    };
    default {
        // GUARD: hold home position
    };
};

[_anchor, _effRad, _holdFire, _forceTgt, _transitOnly, _searchCap]
