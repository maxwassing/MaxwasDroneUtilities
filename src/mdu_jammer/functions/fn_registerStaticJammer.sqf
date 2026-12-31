/*
 * Author: Maxwa
 * Registers any vehicle or static object (e.g. pickup, APC, FOB antenna) as an active RF Jammer.
 * Safe to call from Eden modules, Zeus modules, or mission scripts.
 *
 * Arguments:
 * 0: Object <OBJECT>
 * 1: Radius in meters <NUMBER> (Default 120)
 * 2: Active immediately <BOOL> (Default true)
 * 3: Side <SIDE> (Optional)
 */

params [
    ["_obj", objNull, [objNull]],
    ["_radius", 120, [0]],
    ["_active", true, [true]],
    ["_side", sideUnknown, [sideUnknown]]
];

if (isNull _obj) exitWith {};
if (!isServer) exitWith {
    [_obj, _radius, _active, _side] remoteExecCall ["MDU_fnc_registerStaticJammer", 2];
};

if (_side isEqualTo sideUnknown) then {
    _side = side group _obj;
    if (_side isEqualTo sideUnknown || {_side isEqualTo civilian}) then {_side = west;};
};

_obj setVariable ["mdu_jammerState", [_active, _radius, 1], true];
_obj setVariable ["mdu_jammerSide", _side, true];

if (isNil "mdu_jammer_staticSources") then {mdu_jammer_staticSources = [];};
mdu_jammer_staticSources pushBackUnique _obj;
publicVariable "mdu_jammer_staticSources";
