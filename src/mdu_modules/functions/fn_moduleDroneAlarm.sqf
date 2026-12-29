/*
 * Author: Maxwa
 * Eden & Zeus Module: Turns any synced loudspeaker, antenna tower, vehicle, fenAIS_moduleGroup,
 * or standalone map position into a Static Drone Alarm / FOB Early Warning Siren.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_registerDroneAlarm") exitWith {
    diag_log "[MDU] DroneAlarm module skipped: mdu_detector.pbo is not loaded.";
};

private _radius     = (_logic getVariable ["AlarmRadius", 650]) max 100;
private _sideStr    = _logic getVariable ["AlarmSide", "AUTO"];
private _soundStyle = _logic getVariable ["AlarmSound", "CRAM"];
private _audRange   = (_logic getVariable ["AudibleRange", 350]) max 60;
private _useLight   = _logic getVariable ["FlashingLight", true];
private _detFiber   = _logic getVariable ["DetectFiberOptic", false];

private _hadFenSync = ((synchronizedObjects _logic) findIf {(toLower (typeOf _x)) == "fenais_modulegroup"}) >= 0;

private _targets = [
    _logic,
    _units,
    "DRONE_ALARM",
    [_radius, _sideStr, _soundStyle, _audRange, _useLight, _detFiber],
    [],
    0
] call MDU_fnc_fenAisCollectAndHook;

if (_targets isEqualTo [] && {!_hadFenSync} && {_units isEqualTo []}) then {
    _targets = [_logic];
};

{
    if (!isNull _x) then {
        [_x, _radius, _sideStr, _soundStyle, _audRange, _useLight, _detFiber] call MDU_fnc_registerDroneAlarm;
    };
} forEach _targets;
