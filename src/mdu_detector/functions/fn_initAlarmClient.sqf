/*
 * Author: Maxwa
 * 100% Client-side JIP-safe visual red flashing strobe light for active Static Drone Alarms.
 * Runs locally with zero server CPU load and cleans up lightpoints automatically.
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_detector_alarmClientDone", false]) exitWith {};
mdu_detector_alarmClientDone = true;

mdu_det_alarmLights = createHashMap;
mdu_det_alarmPulsePhase = false;

[
    {
        private _alarms = missionNamespace getVariable ["mdu_detector_alarmSources", []];
        if (_alarms isEqualTo [] && {count mdu_det_alarmLights == 0}) exitWith {};

        mdu_det_alarmPulsePhase = !mdu_det_alarmPulsePhase;
        private _camPos = AGLToASL (positionCameraToWorld [0, 0, 0]);
        private _wantKeys = createHashMap;

        {
            if (
                !isNull _x &&
                {alive _x} &&
                {_x getVariable ["mdu_alarm_active", false]} &&
                {_x getVariable ["mdu_alarm_light", true]} &&
                {(_camPos distance (getPosASL _x)) <= 650}
            ) then {
                private _key = if (isMultiplayer) then {netId _x} else {str _x};
                if (_key == "" || {_key == "0:0"}) then {_key = str _x;};
                _wantKeys set [_key, true];

                private _lp = mdu_det_alarmLights getOrDefault [_key, objNull];
                if (isNull _lp) then {
                    private _box = boundingBoxReal _x;
                    private _topZ = (((_box select 1) select 2) max 1.2) + 0.35;
                    _lp = "#lightpoint" createVehicleLocal (getPosATL _x);
                    _lp setLightColor [1.0, 0.08, 0.03];
                    _lp setLightAmbient [0.35, 0.02, 0.01];
                    _lp setLightUseFlare true;
                    _lp setLightFlareSize 1.4;
                    _lp setLightFlareMaxDistance 450;
                    _lp setLightDayLight true;
                    _lp setLightAttenuation [0.5, 1, 0.5, 0.01];
                    _lp attachTo [_x, [0, 0, _topZ]];
                    mdu_det_alarmLights set [_key, _lp];
                };

                _lp setLightBrightness (if (mdu_det_alarmPulsePhase) then {1.8} else {0.15});
            };
        } forEach _alarms;

        private _toDel = [];
        {
            if !(_x in _wantKeys) then {
                if (!isNull _y) then {deleteVehicle _y;};
                _toDel pushBack _x;
            };
        } forEach mdu_det_alarmLights;
        {mdu_det_alarmLights deleteAt _x;} forEach _toDel;
    },
    0.45
] call CBA_fnc_addPerFrameHandler;
