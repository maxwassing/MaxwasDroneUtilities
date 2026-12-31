/*
 * Author: Maxwa
 * Resolves live tactical anchor, effective radius, hold-fire state, forced target,
 * and transit-gate flag for any MDU AI drone so every drone cleanly supports ESCORT,
 * STRIKE, STRIKE_HARD (fly to coordinate first, check for matching targets, hover
 * tightly on station if empty!), INTERCEPT, GUARD, and HOLD_FIRE orders.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Default Home Position ASL <ARRAY>
 * 2: Default Patrol Radius <NUMBER>
 *
 * Return Value:
 * [_anchorASL, _effRad, _holdFire, _forceTarget, _transitOnly]
 */

params [
    ["_drone", objNull, [objNull]],
    ["_defaultCenter", [0, 0, 0], [[]]],
    ["_defaultRad", 180, [0]]
];

if (isNull _drone) exitWith {[_defaultCenter, _defaultRad, false, objNull, false]};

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

switch (_order) do {
    case "ESCORT": {
        private _follow = _drone getVariable ["mdu_ai_followObj", objNull];
        if (!isNull _follow && {alive _follow}) then {
            _anchor = getPosASL _follow;
            _effRad = (_defaultRad min 85) max 45;
        };
    };
    case "STRIKE": {
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            _effRad = (_defaultRad min 160) max 90;
        };
    };
    case "STRIKE_HARD": {
        // Hard Strike: fly directly to the designated map/camera coordinate FIRST without stopping en-route;
        // once within 110m, scan for matching targets — and if empty, hover tightly (~24m) right over the coordinate!
        private _sPos = _drone getVariable ["mdu_ai_strikePos", []];
        if (count _sPos >= 2) then {
            _anchor = if (count _sPos >= 3) then {_sPos} else {[_sPos select 0, _sPos select 1, getTerrainHeightASL _sPos]};
            private _distToStrike = (getPosASL _drone) distance2D _anchor;
            private _arrived = _drone getVariable ["mdu_ai_strikeArrived", false];
            if (!_arrived) then {
                if (_distToStrike <= 110) then {
                    _drone setVariable ["mdu_ai_strikeArrived", true, false];
                    _arrived = true;
                } else {
                    _transitOnly = true;
                };
            };
            _effRad = if (_arrived) then {24} else {18};
        };
    };
    default {
        // GUARD: hold home position
    };
};

[_anchor, _effRad, _holdFire, _forceTgt, _transitOnly]
