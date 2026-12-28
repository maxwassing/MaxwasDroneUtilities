/*
 * Author: Maxwa
 * Eden & Zeus Module: Turns synced vehicle/object, fenAIS_moduleGroup, or module logic itself
 * into a Static / Vehicle RF Jammer bubble.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_registerStaticJammer") exitWith {
    diag_log "[MDU] StaticJammer module skipped: mdu_jammer.pbo is not loaded.";
};

private _radius = (_logic getVariable ["JammerRadius", 120]) max 10;
private _active = _logic getVariable ["ActiveOnStart", true];

private _hadFenSync = ((synchronizedObjects _logic) findIf {(toLower (typeOf _x)) == "fenais_modulegroup"}) >= 0;

private _targets = [
    _logic,
    _units,
    "STATIC_JAMMER",
    [_radius, _active],
    [],
    0
] call MDU_fnc_fenAisCollectAndHook;

// If not synced/attached to any vehicle, unit, or fenAIS group, make the module position itself the jammer emitter!
if (_targets isEqualTo [] && {!_hadFenSync} && {_units isEqualTo []}) then {
    _targets = [_logic];
};

{
    if (!isNull _x) then {
        [_x, _radius, _active] call MDU_fnc_registerStaticJammer;
    };
} forEach _targets;
