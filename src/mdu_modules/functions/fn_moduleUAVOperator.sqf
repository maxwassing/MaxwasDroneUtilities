/*
 * Author: Maxwa
 * Eden & Zeus Module: Turns synced soldiers, Zeus-attached soldiers, OR a synced fenAIS_moduleGroup
 * into MDU UAV Operators who periodically launch drones until eliminated.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_startUAVOperator") exitWith {
    diag_log "[MDU] UAVOperator module skipped: mdu_ai.pbo is not loaded.";
};

private _preset     = _logic getVariable ["DronePreset", "O_Crocus_AP"];
private _custom     = trim (_logic getVariable ["CustomClass", ""]);
private _droneClass = if (_preset == "CUSTOM" && {_custom != ""}) then {_custom} else {_preset};
private _style      = _logic getVariable ["LaunchStyle", "AUTO"];
private _stock      = _logic getVariable ["DroneStock", 4];
private _maxSim     = (_logic getVariable ["MaxSimultaneous", 2]) max 1;
private _interval   = (_logic getVariable ["LaunchInterval", 35]) max 8;
private _range      = (_logic getVariable ["ThreatRange", 700]) max 100;
private _cutOnDeath = _logic getVariable ["CutLinkOnDeath", true];

private _targets = [
    _logic,
    _units,
    "UAV_OP",
    [_droneClass, _style, _stock, _maxSim, _interval, _range, _cutOnDeath],
    ["CAManBase"],
    8
] call MDU_fnc_fenAisCollectAndHook;

{
    private _op = _x;
    if (!isNull _op && {alive _op} && {_op isKindOf "CAManBase"} && {!isPlayer _op}) then {
        [_op, _droneClass, _style, _stock, _maxSim, _interval, _range, _cutOnDeath] call MDU_fnc_startUAVOperator;
    };
} forEach _targets;
