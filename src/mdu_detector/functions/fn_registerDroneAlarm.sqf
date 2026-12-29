/*
 * Author: Maxwa
 * Registers any loudspeaker, antenna tower, vehicle, or map position as a
 * Static Drone Alarm / FOB Early Warning Siren (server-side authoritative).
 *
 * Arguments:
 * 0: Emitter Object <OBJECT>
 * 1: Detection Radius (m) <NUMBER> (default 650)
 * 2: Protected Side ("AUTO" | "WEST" | "EAST" | "GUER" | "ALL") <STRING>
 * 3: Alarm Sound ("CRAM" | "RADAR") <STRING>
 * 4: Audible Range (m) <NUMBER> (default 850)
 * 5: Flashing Red Beacon Light <BOOL> (default true)
 * 6: Detect Fiber-Optic via short-range optical/acoustic backup <BOOL> (default false)
 */

params [
    ["_obj", objNull, [objNull]],
    ["_radius", 650, [0]],
    ["_sideStr", "AUTO", [""]],
    ["_soundStyle", "CRAM", [""]],
    ["_audibleRange", 850, [0]],
    ["_useLight", true, [true]],
    ["_detectFiber", false, [false]]
];

if (isNull _obj) exitWith {};
if (!isServer) exitWith {
    [_obj, _radius, _sideStr, _soundStyle, _audibleRange, _useLight, _detectFiber] remoteExecCall ["MDU_fnc_registerDroneAlarm", 2];
};

private _effAudible = if (_audibleRange <= 0) then {850} else {_audibleRange max 60};

private _side = switch (toUpper _sideStr) do {
    case "WEST": {west};
    case "EAST": {east};
    case "GUER": {independent};
    case "ALL":  {sideUnknown};
    default {
        private _s = side group _obj;
        if (_s in [west, east, independent]) then {_s} else {west};
    };
};

_obj setVariable ["mdu_alarm_cfg", [(_radius max 100), _side, (toUpper _soundStyle), _effAudible, _detectFiber], false];
_obj setVariable ["mdu_alarm_light", _useLight, true];
_obj setVariable ["mdu_alarm_active", false, true];
_obj setVariable ["mdu_alarm_lastSound", -999, false];
_obj setVariable ["mdu_alarm_lastSeen", -999, false];

if (isNil "mdu_detector_alarmSources") then {mdu_detector_alarmSources = [];};
mdu_detector_alarmSources pushBackUnique _obj;
publicVariable "mdu_detector_alarmSources";
