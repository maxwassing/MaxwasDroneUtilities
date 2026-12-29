/*
 * Author: Maxwa
 * MP-safe local engine hitpoint damage helper (setHitPointDamage is AL - Argument Local).
 */

params [
    ["_tgt", objNull, [objNull]],
    ["_dmg", 1, [0]]
];

if (isNull _tgt || {!alive _tgt}) exitWith {};
if (!local _tgt) exitWith {
    [_tgt, _dmg] remoteExecCall ["MDU_fnc_damageEngineLocal", _tgt];
};

_tgt setHitPointDamage ["HitEngine", _dmg max 0 min 1];
