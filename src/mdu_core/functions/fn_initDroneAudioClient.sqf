/*
 * Author: Maxwa
 * 100% Client-Side 3D Drone Acoustic Buzz Enhancer (0% server CPU, 0 network traffic!).
 *
 * Uses local-effect `say3D` (EL) attached directly to nearby airborne drones so:
 *   - No network broadcast or multi-player sound stacking occurs on large clan servers.
 *   - Works across ALL mods (Crocus + JSRS 2025, Western Sahara Tura/Bustard, vanilla Darter).
 *   - Works on RF-immune Fiber-Optic drones too — making listening a genuine counter!
 *   - Pitch dynamically scales with drone 3D speed (a diving FPV screams dramatically higher).
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_core_droneAudioInitDone", false]) exitWith {};
mdu_core_droneAudioInitDone = true;

mdu_core_buzzSources = createHashMap;

[
    {
        private _level = missionNamespace getVariable ["mdu_core_droneAudioLevel", 2];
        if (_level <= 0) exitWith {
            if (count mdu_core_buzzSources > 0) then {
                {
                    _y params ["_sndObj"];
                    if (!isNull _sndObj) then {deleteVehicle _sndObj;};
                } forEach mdu_core_buzzSources;
                mdu_core_buzzSources = createHashMap;
            };
        };

        private _maxDist = (missionNamespace getVariable ["mdu_core_droneAudioRange", 220]) max 60;
        private _camPos = AGLToASL (positionCameraToWorld [0, 0, 0]);
        private _now = diag_tickTime;

        private _candidates = +allUnitsUAV;
        private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
        if !(_extra isEqualTo []) then {
            {
                if (alive _x && {_x isKindOf "Air"} && {(toLower (typeOf _x)) in _extra}) then {
                    _candidates pushBackUnique _x;
                };
            } forEach vehicles;
        };

        // Collect up to 8 closest active airborne drones (including Fiber-Optic!)
        private _nearList = [];
        {
            private _d = _x;
            if (
                !isNull _d &&
                {alive _d} &&
                {_d isKindOf "Air"} &&
                {!(_d isKindOf "Plane")} &&
                {!(_d getVariable ["mdu_jammed", false])} &&
                {isEngineOn _d || {((getPosATL _d) select 2) > 1.8}}
            ) then {
                private _dist = _camPos distance (getPosASL _d);
                if (_dist <= (_maxDist + 30)) then {
                    _nearList pushBack [_dist, _d];
                };
            };
        } forEach _candidates;

        _nearList sort true;
        if (count _nearList > 8) then {
            _nearList resize 8;
        };

        private _activeKeys = createHashMap;
        private _tier = switch (_level) do {
            case 1:  {"Low"};
            case 3:  {"High"};
            default  {"Med"};
        };

        {
            _x params ["", "_drone"];
            private _key = if (isMultiplayer) then {netId _drone} else {str _drone};
            if (_key == "" || {_key == "0:0"}) then {_key = str _drone;};
            _activeKeys set [_key, true];

            private _entry = mdu_core_buzzSources getOrDefault [_key, [objNull, -999]];
            _entry params ["_sndObj", "_nextTime"];

            // Smoothly re-trigger every ~0.96s (WAV is 1.15s with smooth Hann crossfade -> seamless buzz!)
            if (_now >= _nextTime || {isNull _sndObj}) then {
                private _cat = [_drone] call MDU_fnc_getDroneCategory;
                private _isFpv = (_cat == "FPV");
                private _sndClass = format ["MDU_Drone_Buzz_%1_%2", if (_isFpv) then {"FPV"} else {"UAV"}, _tier];

                // Speed-modulated pitch: hovering ~0.88 -> cruising ~1.12 -> terminal dive ~1.44!
                private _spd = vectorMagnitude (velocity _drone);
                private _pitch = if (_isFpv) then {
                    (0.90 + (_spd / 62)) min 1.48
                } else {
                    (0.86 + (_spd / 78)) min 1.28
                };
                private _effDist = if (_isFpv) then {_maxDist} else {_maxDist * 0.85};

                private _newSnd = _drone say3D [_sndClass, _effDist, _pitch, false, 0];
                mdu_core_buzzSources set [_key, [_newSnd, _now + 0.96]];
            };
        } forEach _nearList;

        // Clean up stopped/out-of-range sound sources
        private _toDel = [];
        {
            if !(_x in _activeKeys) then {
                _y params ["_sndObj"];
                if (!isNull _sndObj) then {deleteVehicle _sndObj;};
                _toDel pushBack _x;
            };
        } forEach mdu_core_buzzSources;
        {mdu_core_buzzSources deleteAt _x;} forEach _toDel;
    },
    0.45
] call CBA_fnc_addPerFrameHandler;
