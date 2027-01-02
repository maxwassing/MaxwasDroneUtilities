/*
 * Author: Maxwa
 * Automated Vehicle / Static High-Energy Laser (HEL) C-UAS Turret AI (DragonFire / DE M-SHORAD style).
 * Sync to any turret, radar vehicle, tripod, or remote designator via MDU: HEL Anti-Drone Laser Turret.
 *
 * Authentic HEL C-UAS characteristics (runs strictly where _turret is local — Server/HC safe!):
 *   - Automated precision optical tracking of micro-UAVs & RF-immune FIBER-OPTIC drones (0 ammo, silent!)
 *   - Engages 1 drone at a time above safe minimum elevation (+4 deg default), holding a steady
 *     IR + optional crimson thermal beam (drawLaser on all clients) until motor/battery cook-off!
 *   - Realistic environmental trade-offs: fog/rain attenuate burn speed, nearby SmokeShell clouds
 *     block the optical beam, and sustained firing builds capacitor heat (8s thermal cooldown at 100%).
 *   - Stops cleanly and clears beam if destroyed.
 *
 * Arguments:
 * 0: Turret / Vehicle <OBJECT>
 * 1: Max Engagement Range (m) <NUMBER> (0 = use CBA mdu_ai_laserTurretRange default 700m)
 * 2: Minimum Safe Elevation (deg) <NUMBER> (Default 4)
 * 3: Base Burn-Through Time at <=250m (s) <NUMBER> (Default 2.6)
 * 4: Target Filter ("DRONES" or "AIR") <STRING> (Default "DRONES")
 */

params [
    ["_turret", objNull, [objNull]],
    ["_range", 0, [0]],
    ["_minElev", 4, [0]],
    ["_burnSec", 2.6, [0]],
    ["_filter", "DRONES", [""]],
    ["_isHandoff", false, [false]]
];

if (isNull _turret || {!alive _turret}) exitWith {};
if (!local _turret) exitWith {
    [_turret, _range, _minElev, _burnSec, _filter, _isHandoff] remoteExecCall ["MDU_fnc_startLaserTurret", _turret];
};
if (!_isHandoff && {_turret getVariable ["mdu_hel_running", false]}) exitWith {};

if (_range <= 0) then {
    _range = missionNamespace getVariable ["mdu_ai_laserTurretRange", 700];
};
_range = _range max 150;
_burnSec = _burnSec max 1.0;

private _gen = (_turret getVariable ["mdu_hel_gen", 0]) + 1;
_turret setVariable ["mdu_hel_gen", _gen, true];
_turret setVariable ["mdu_hel_running", true, true];
_turret setVariable ["mdu_hel_args", [_range, _minElev, _burnSec, _filter], true];

// Register in authoritative global laser turret list (Server-owned to prevent HC handoffs overwriting list!)
if (isServer) then {
    if (isNil "mdu_laser_turretSources") then {mdu_laser_turretSources = [];};
    mdu_laser_turretSources = (mdu_laser_turretSources select {!isNull _x && {alive _x}});
    mdu_laser_turretSources pushBackUnique _turret;
    publicVariable "mdu_laser_turretSources";
} else {
    if (!_isHandoff && {!(_turret in (missionNamespace getVariable ["mdu_laser_turretSources", []]))}) then {
        if (isNil "mdu_laser_turretSources") then {mdu_laser_turretSources = [];};
        mdu_laser_turretSources pushBackUnique _turret;
        publicVariable "mdu_laser_turretSources";
    };
};

private _helHdl = [_turret, _range, _minElev, _burnSec, toUpper _filter, _gen] spawn {
    params ["_t", "_maxR", "_minEl", "_baseBurn", "_flt", "_myGen"];

    private _side = side group _t;
    if (_side isEqualTo sideUnknown || {_side isEqualTo civilian}) then {
        _side = [east, west, independent, west] param [getNumber (configOf _t >> "side"), west];
    };

    private _curTgt = objNull;
    private _burnProg = 0;
    private _capHeat = 0;           // 0..1 capacitor thermal load (overheats after ~3-4 rapid kills!)
    private _coolUntil = -1;
    private _beamOn = false;
    private _lastBeamSyncT = -10;
    private _lastBeamTgt = objNull;
    private _lastHum = -10;
    private _lastDazzle = -10;
    private _handedOff = false;

    private _clearHelBeam = {
        if (_beamOn) then {
            _beamOn = false;
            _lastBeamTgt = objNull;
            _lastBeamSyncT = -10;
            if (!isNull _t) then {_t setVariable ["mdu_laser_beam", [false], true];};
        };
    };

    while {!isNull _t && {alive _t} && {_t getVariable ["mdu_hel_running", false]} && {(_t getVariable ["mdu_hel_gen", _myGen]) == _myGen}} do {
        if (!local _t) exitWith {
            _handedOff = true;
            call _clearHelBeam;
            private _a = _t getVariable ["mdu_hel_args", [_maxR, _minEl, _baseBurn, _flt]];
            [_t, _a select 0, _a select 1, _a select 2, _a select 3, true] remoteExecCall ["MDU_fnc_startLaserTurret", _t];
        };

        private _now = diag_tickTime;
        private _bb = boundingBoxReal _t;
        private _origASL = (getPosASL _t) vectorAdd [0, 0, (((_bb select 1) select 2) + 0.85) max 2.3];

        // Thermal cooldown period after capacitor hits 100% heat
        if (_now < _coolUntil) then {
            call _clearHelBeam;
            _curTgt = objNull;
            _burnProg = 0;
            _capHeat = (_capHeat - 0.04) max 0;
            sleep 0.35;
        } else {
            // Validate current target or pick nearest hostile airborne drone/aircraft inside envelope (incl. Fiber-Optic!)
            private _isValidTgt = {
                params ["_cand"];
                if (isNull _cand || {!alive _cand} || {_cand getVariable ["mdu_jammed", false]}) exitWith {false};
                if (!(_cand isKindOf "Air")) exitWith {false};
                private _isUav = (unitIsUAV _cand) || {[_cand] call MDU_fnc_isDrone};
                if (_flt == "DRONES" && {!_isUav}) exitWith {false};
                private _cSide = side group _cand;
                if (_cSide isEqualTo sideUnknown || {_cSide isEqualTo civilian}) then {
                    _cSide = [east, west, independent, civilian] param [getNumber (configOf _cand >> "side"), sideUnknown];
                };
                if !([_side, _cSide] call BIS_fnc_sideIsEnemy) exitWith {false};

                private _cPos = (getPosASL _cand) vectorAdd [0, 0, 0.15];
                private _dist = _origASL distance _cPos;
                if (_dist < 15 || {_dist > _maxR}) exitWith {false};
                private _elev = asin ((((_cPos select 2) - (_origASL select 2)) / (_dist max 1)) min 1 max -1);
                if (_elev < _minEl) exitWith {false};
                if (terrainIntersectASL [_origASL, _cPos] || {lineIntersects [_origASL, _cPos, _t, _cand]}) exitWith {false};
                // Realistic optical countermeasure: thick smoke shell around turret blocks laser beam!
                if !(((ASLToAGL _origASL) nearObjects ["SmokeShell", 16]) isEqualTo []) exitWith {false};
                true
            };

            if !([_curTgt] call _isValidTgt) then {
                _curTgt = objNull;
                _burnProg = 0;
                private _bestD = 1e9;
                private _pool = +allUnitsUAV;
                if (_flt == "AIR") then {
                    {if (alive _x && {_x isKindOf "Air"}) then {_pool pushBackUnique _x;};} forEach vehicles;
                };
                {
                    if ([_x] call _isValidTgt) then {
                        private _dd = _origASL distance (getPosASL _x);
                        if (_dd < _bestD) then {
                            _bestD = _dd;
                            _curTgt = _x;
                        };
                    };
                } forEach _pool;
            };

            if (isNull _curTgt) then {
                call _clearHelBeam;
                _capHeat = (_capHeat - 0.03) max 0;
                sleep 0.40;
            } else {
                // Automated silent optical tracking (doWatch aims turret smoothly without firing loud cannons!)
                private _gun = gunner _t;
                if (!isNull _gun && {alive _gun}) then {
                    _gun doWatch (ASLToAGL (getPosASL _curTgt));
                };

                private _dist = _origASL distance (getPosASL _curTgt);
                // Distance & weather attenuation (fog/rain reduce laser power realistically!)
                private _distFactor = 1.0 + (((_dist - 250) max 0) / 700);
                private _weatherFactor = 1.0 + (fog * 1.2) + (rain * 0.75);
                private _effBurnSec = _baseBurn * _distFactor * _weatherFactor;

                _burnProg = (_burnProg + (0.25 / _effBurnSec)) min 1.0;
                _capHeat = (_capHeat + 0.030) min 1.0;

                // Broadcast live 3D beam immediately on ON/target switch, then throttled at 2 Hz for smooth heat sync (halves MP traffic!)
                if (!_beamOn || {_curTgt isNotEqualTo _lastBeamTgt} || {(_now - _lastBeamSyncT) >= 0.50}) then {
                    _beamOn = true;
                    _lastBeamTgt = _curTgt;
                    _lastBeamSyncT = _now;
                    _t setVariable ["mdu_laser_beam", [true, "HEL", _curTgt, _burnProg, _maxR], true];
                };

                // Subtle capacitor hum & optical dazzle warning while heating
                if (_now - _lastHum >= 0.48) then {
                    _lastHum = _now;
                    playSound3D ["mdu_jammer\sounds\mdu_laser_hum.wav", _t, false, _origASL, 1.15, 0.82, 42];
                };
                if (_now - _lastDazzle >= 0.65 && {_burnProg < 1.0}) then {
                    _lastDazzle = _now;
                    [_curTgt, _t, 4.0, false] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _curTgt];
                };

                if (_burnProg >= 1.0) then {
                    // Thermal motor/battery cook-off! Kills both RF & Fiber-Optic drones silently with 0 ammo!
                    [_curTgt, _t, 6.5, true] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _curTgt];
                    if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                        [format ["[MDU HEL LASER] Burned through %1 at %2m (heat %3%%)", getText (configOf _curTgt >> "displayName"), round _dist, round (_capHeat * 100)]] remoteExecCall ["MDU_fnc_debugChat", 0];
                    };
                    _curTgt = objNull;
                    _burnProg = 0;
                    call _clearHelBeam;
                };

                if (_capHeat >= 1.0) then {
                    _coolUntil = _now + 8.0;
                    call _clearHelBeam;
                    _curTgt = objNull;
                    _burnProg = 0;
                };

                sleep 0.25;
            };
        };
    };

    if (!_handedOff && {(_t getVariable ["mdu_hel_gen", _myGen]) == _myGen}) then {
        call _clearHelBeam;
        if (!isNull _t) then {
            _t setVariable ["mdu_hel_running", false, true];
        };
    };
};
_turret setVariable ["mdu_hel_localScript", _helHdl, false];
