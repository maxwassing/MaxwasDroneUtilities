/*
 * Author: Maxwa
 * MP-safe local refuel helper (replaces raw remoteExec of setFuel for strict CfgRemoteExec servers).
 */

params [
    ["_uav", objNull, [objNull]],
    ["_fuel", 1, [0]]
];

if (isNull _uav || {!alive _uav}) exitWith {};
if (!local _uav) exitWith {
    [_uav, _fuel] remoteExecCall ["MDU_fnc_refuelDroneLocal", _uav];
};

_uav setFuel (_fuel max 0 min 1);
