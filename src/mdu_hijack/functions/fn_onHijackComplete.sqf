/*
 * Author: Maxwa
 * Client callback after a drone/UGV is hijacked (or lost to an enemy hijacker).
 *
 * Arguments:
 * 0: Drone/UGV <OBJECT>
 * 1: True = you captured it, False = enemy hijacked your drone <BOOL>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_captured", true, [true]]
];

if (!hasInterface) exitWith {};

if (!_captured) exitWith {
    if (!isNil "MDU_fnc_onJamInterference") then {
        [_drone, 1.0, "HIJACKED", "HIJACK"] call MDU_fnc_onJamInterference;
    } else {
        if (!isNull _drone) then {
            if (!isNull (driver _drone)) then {objNull remoteControl (driver _drone);};
            if (!isNull (gunner _drone)) then {objNull remoteControl (gunner _drone);};
        };
        player switchCamera "INTERNAL";
        player connectTerminalToUAV objNull;
        hintSilent parseText "<t color='#EE4433' size='1.1'>UAV LINK COMPROMISED — DRONE HIJACKED!</t>";
    };
};

if (isNull _drone) exitWith {};

playSound3D ["mdu_hijack\sounds\mdu_hijack_ok.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.2], 1.5, 1.0, 18];

private _name = getText (configOf _drone >> "displayName");
private _hasTerm = [player] call MDU_fnc_hasUavTerminal;

if (_hasTerm && {missionNamespace getVariable ["mdu_hijack_autoConnect", true]}) then {
    player connectTerminalToUAV _drone;
    hintSilent parseText format [
        "<t color='#55EE99' size='1.15'>DRONE HIJACKED!</t><br/>%1 linked to your UAV Terminal.<br/><t color='#55DDFF'>Open UAV Terminal to fly manually or set map waypoints!</t>",
        _name
    ];
} else {
    hintSilent parseText format [
        "<t color='#55EE99' size='1.15'>DRONE HIJACKED!</t><br/>%1 switched to your side.<br/><t color='#FFCC44'>Connect with a UAV Terminal to fly manually or set map waypoints.</t>",
        _name
    ];
};
