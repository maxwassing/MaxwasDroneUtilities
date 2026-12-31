/*
 * Author: Maxwa
 * Resolves live tactical anchor, effective radius, hold-fire state, and forced target
 * for any MDU AI drone so every drone cleanly supports ESCORT, STRIKE, INTERCEPT,
 * GUARD, and HOLD_FIRE orders issued via the MDU Drone Command Terminal or Zeus.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Default Home Position ASL <ARRAY>
 * 2: Default Patrol Radius <NUMBER>
 *
 * Return Value:
 * [_anchorASL, _effRad, _holdFire, _forceTarget]
 */

params [
    ["_drone", objNull, [objNull]],
    ["_defaultCenter", [0, 0, 0], [[]]],
    ["_defaultRad", 180, [0]]
];

if (isNull _drone) exitWith {[_defaultCenter, _defaultRad, false, objNull]};

private _order = toUpper (_drone getVariable ["mdu_ai_order", "GUARD"]);
private _holdFire = _drone getVariable ["mdu_ai_holdFire", false];
private _forceTgt = _drone getVariable ["mdu_ai_forceTarget", objNull];
if (!isNull _forceTgt && {!alive _forceTgt}) then {
    _forceTgt = objNull;
    _drone setVariable ["mdu_ai_forceTarget", objNull, true];
};

private _anchor = _drone getVariable ["mdu_ai_home", _defaultCenter];
private _effRad = _defaultRad;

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
    default {
        // GUARD: hold home position
    };
};

[_anchor, _effRad, _holdFire, _forceTgt]
