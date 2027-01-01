/*
 * Author: Maxwa
 * Locality-safe helper (whitelisted in CfgRemoteExec) to reveal a hostile airborne drone
 * to a local AI group on Server, Headless Client, or Player machine.
 */

params [
    ["_grp", grpNull, [grpNull]],
    ["_drone", objNull, [objNull]],
    ["_knowledge", 2.6, [0]]
];

if (isNull _grp || {isNull _drone} || {!alive _drone} || {!local _grp}) exitWith {};
if (_drone getVariable ["mdu_jammed", false] || {_drone getVariable ["mdu_trainingSafe", false]}) exitWith {};

if ((_grp knowsAbout _drone) < _knowledge) then {
    _grp reveal [_drone, _knowledge];
};
