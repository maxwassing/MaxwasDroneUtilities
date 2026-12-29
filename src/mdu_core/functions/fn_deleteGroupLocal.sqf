/*
 * Author: Maxwa
 * MP-safe local empty group cleanup helper (deleteGroup is AL - Argument Local).
 */

params [["_grp", grpNull, [grpNull]]];

if (isNull _grp) exitWith {};
if (!local _grp) exitWith {
    [_grp] remoteExecCall ["MDU_fnc_deleteGroupLocal", groupOwner _grp];
};

if ((count units _grp) == 0) then {
    deleteGroup _grp;
};
