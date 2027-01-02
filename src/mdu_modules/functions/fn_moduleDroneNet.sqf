/*
 * Author: Maxwa
 * Eden 3DEN & Zeus Module #12: MDU: Anti-Drone Net Barrier
 * Marks any synced camouflage nets, fences, tarps, or custom props as physical Anti-Drone Net barriers
 * (even when CBA mdu_ai_camoNetsBlockDrones is off!). Can optionally mark an object as pre-torn so
 * smart enemy FPVs can discover and thread through the gap.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {!isServer}) exitWith {true};

private _stateU = toUpper (_logic getVariable ["NetState", "INTACT"]);
private _preTorn = (_stateU == "TORN") || {_logic getVariable ["PreTornGap", false]};
private _targets = +_units;

// If dropped standalone in Zeus/Eden with no synced objects, mark nearest net/fence within 15m!
if (_targets isEqualTo [] && {!isNull _logic}) then {
    private _near = nearestObjects [getPosATL _logic, ["Static", "Building", "Thing", "Wall", "Fence"], 15];
    {
        if (["IS_NET", [_x]] call MDU_fnc_aiCheckDroneNet) then {_targets pushBackUnique _x;};
    } forEach _near;
};

{
    if (!isNull _x) then {
        _x setVariable ["mdu_isDroneNet", true, true];
        _x setVariable ["mdu_net_torn", _preTorn, true];
    };
} forEach _targets;

true
