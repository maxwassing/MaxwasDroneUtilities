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

// Immediately flip any existing AR Visor / RD-1 Scanner tag from red [OPFOR] -> friendly alliance color on frame 0 (and sync teammates!)
private _pSide = side group player;
private _allyMeta = switch (_pSide) do {
    case east:        {["OPFOR",  [1.00, 0.34, 0.28, 1]]};
    case west:        {["BLUFOR", [0.36, 0.78, 1.00, 1]]};
    case independent: {["INDEP",  [0.36, 0.96, 0.52, 1]]};
    default           {["FRIENDLY", [0.42, 0.94, 0.62, 1]]};
};
_allyMeta params ["_newTag", "_newCol"];
private _dKey = if (isMultiplayer) then {netId _drone} else {str _drone};
if (_dKey isEqualTo "" || {_dKey isEqualTo "0:0"}) then {_dKey = str _drone;};

if (!isNil "mdu_det_scnPings" && {_dKey in mdu_det_scnPings}) then {
    private _entry = mdu_det_scnPings get _dKey;
    _entry set [2, _newTag];
    _entry set [3, _newCol];
    private _lp = missionNamespace getVariable ["mdu_det_lastPing", []];
    if ((count _lp >= 4) && {(_lp select 0) isEqualTo _drone}) then {
        _lp set [2, _newTag];
        _lp set [3, _newCol];
    };
    if (!isNil "MDU_fnc_receiveSharedArTag") then {
        private _remDur = ((_entry select 1) - diag_tickTime) max 15;
        [_drone, player, _newTag, _newCol, _entry param [4, getText (configOf _drone >> "displayName")], _entry param [5, "UAV"], _entry param [6, "AIR_UAV"], _remDur, 1500] remoteExecCall ["MDU_fnc_receiveSharedArTag", _pSide];
    };
};

private _name = getText (configOf _drone >> "displayName");
private _hasTerm = [player] call MDU_fnc_hasUavTerminal;

if (_hasTerm && {missionNamespace getVariable ["mdu_hijack_autoConnect", true]}) then {
    player connectTerminalToUAV _drone;
    hintSilent parseText format [
        "<t color='#55EE99' size='1.15'>DRONE HIJACKED!</t><br/>%1 linked to your UAV Terminal.<br/><t color='#55DDFF'>Press Right Ctrl + O (or click MDU SWARM COMMAND in Terminal) for autonomous orders!</t>",
        _name
    ];
} else {
    hintSilent parseText format [
        "<t color='#55EE99' size='1.15'>DRONE HIJACKED!</t><br/>%1 switched to your side.<br/><t color='#FFCC44'>Connect with a UAV Terminal or press Right Ctrl + O for swarm orders.</t>",
        _name
    ];
};
