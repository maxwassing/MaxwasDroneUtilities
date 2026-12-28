/*
 * Author: Maxwa
 * Eden & Zeus Module: Mark synced/attached drone(s) or fenAIS_moduleGroup as Fiber-Optic (RF immune).
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};

private _mode = _logic getVariable ["FiberState", "ENABLE"];
private _targets = [
    _logic,
    _units,
    "FIBER_OPTIC",
    [_mode],
    ["Air", "LandVehicle", "Ship"],
    10
] call MDU_fnc_fenAisCollectAndHook;

{
    private _veh = _x;
    if (!isNull _veh) then {
        private _newState = switch (_mode) do {
            case "DISABLE": {false};
            case "TOGGLE":  {!(_veh getVariable ["mdu_isFiberOptic", false])};
            default         {true};
        };
        _veh setVariable ["mdu_isFiberOptic", _newState, true];
    };
} forEach _targets;
