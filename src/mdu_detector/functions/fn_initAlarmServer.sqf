/*
 * Author: Maxwa
 * Server-side supervisor for all Static Drone Alarm / FOB Early Warning Sirens.
 * Plays global 3D klaxons ONCE from the server (zero multi-client stacking),
 * synchronizes active alarm state for JIP-safe client red warning beacons, and
 * automatically stops permanently if the loudspeaker/antenna object is destroyed.
 */

if (!isServer) exitWith {};
if (missionNamespace getVariable ["mdu_detector_alarmServerDone", false]) exitWith {};
mdu_detector_alarmServerDone = true;

if (isNil "mdu_detector_alarmSources") then {
    mdu_detector_alarmSources = [];
};

[
    {
        if (mdu_detector_alarmSources isEqualTo []) exitWith {};

        // Prune dead/deleted alarm emitters
        private _beforeCount = count mdu_detector_alarmSources;
        {
            if (!isNull _x && {!alive _x} && {_x getVariable ["mdu_alarm_active", false]}) then {
                _x setVariable ["mdu_alarm_active", false, true];
            };
        } forEach mdu_detector_alarmSources;
        mdu_detector_alarmSources = mdu_detector_alarmSources select {!isNull _x && {alive _x}};
        if ((count mdu_detector_alarmSources) != _beforeCount) then {
            publicVariable "mdu_detector_alarmSources";
        };
        if (mdu_detector_alarmSources isEqualTo []) exitWith {};

        // Collect active airborne drones once per tick
        private _airDrones = [];
        private _candidates = +allUnitsUAV;
        private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
        if !(_extra isEqualTo []) then {
            {
                if (alive _x && {(toLower (typeOf _x)) in _extra}) then {
                    _candidates pushBackUnique _x;
                };
            } forEach vehicles;
        };

        {
            if (
                !isNull _x &&
                {alive _x} &&
                {_x isKindOf "Air"} &&
                {!(_x getVariable ["mdu_jammed", false])} &&
                {[_x] call MDU_fnc_isDrone} &&
                {[_x] call MDU_fnc_isDroneActive}
            ) then {
                private _dSide = side group _x;
                if (_dSide isEqualTo sideUnknown || {_dSide isEqualTo civilian}) then {
                    _dSide = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
                };
                _airDrones pushBack [_x, getPosASL _x, _dSide, [_x] call MDU_fnc_isFiberOptic];
            };
        } forEach _candidates;

        private _now = diag_tickTime;

        {
            private _alarm = _x;
            private _cfg = _alarm getVariable ["mdu_alarm_cfg", []];
            if !(_cfg isEqualTo []) then {
                _cfg params ["_rad", "_protSide", "_style", "_audDist", "_detFiber"];
                private _aPos = getPosASL _alarm;
                private _threat = false;

                {
                    _x params ["", "_dPos", "_dSide", "_isFO"];
                    private _dist = _aPos distance _dPos;
                    private _effRad = if (_isFO) then {
                        if (_detFiber) then {_rad * 0.35} else {-1}
                    } else {
                        _rad
                    };
                    if (_effRad > 0 && {_dist <= _effRad}) then {
                        private _sideMatch = (_protSide isEqualTo sideUnknown) || {[_protSide, _dSide] call BIS_fnc_sideIsEnemy};
                        if (_sideMatch) exitWith {
                            _threat = true;
                        };
                    };
                } forEach _airDrones;

                if (_threat) then {
                    _alarm setVariable ["mdu_alarm_lastSeen", _now, false];
                    if !(_alarm getVariable ["mdu_alarm_active", false]) then {
                        _alarm setVariable ["mdu_alarm_active", true, true];
                    };

                    private _lastSnd = _alarm getVariable ["mdu_alarm_lastSound", -999];
                    private _cadence = if (_style == "RADAR") then {2.05} else {2.95};
                    if ((_now - _lastSnd) >= _cadence) then {
                        _alarm setVariable ["mdu_alarm_lastSound", _now, false];
                        private _wav = if (_style == "RADAR") then {
                            "mdu_detector\sounds\mdu_alarm_radar.wav"
                        } else {
                            "mdu_detector\sounds\mdu_alarm_cram.wav"
                        };
                        private _sndPos = _aPos vectorAdd [0, 0, 2.5];
                        playSound3D [_wav, _alarm, false, _sndPos, 4.2, 1.0, _audDist max 150];
                    };
                } else {
                    // 4.5s hysteresis before clearing alarm so brief dropouts don't stutter
                    if (_alarm getVariable ["mdu_alarm_active", false] && {(_now - (_alarm getVariable ["mdu_alarm_lastSeen", -999])) >= 4.5}) then {
                        _alarm setVariable ["mdu_alarm_active", false, true];
                    };
                };
            };
        } forEach mdu_detector_alarmSources;
    },
    1.0
] call CBA_fnc_addPerFrameHandler;
