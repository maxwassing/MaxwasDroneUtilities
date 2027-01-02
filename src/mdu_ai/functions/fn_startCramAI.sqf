/*
 * Author: Maxwa
 * C-RAM / Counter-UAS Anti-Drone Turret AI (MP & Headless Client locality-safe!).
 *
 * Designed specifically to upgrade Praetorian 1C (B_AAA_System_01_F — which lacks a VisualSensor
 * and cannot track radarTarget=0 Crocus FPVs in vanilla Arma) and ANY synced AA turret/vehicle
 * (Cheetah, Tigris, ZU-23, HMG technicals, Mk30A).
 *
 * Features:
 *   - Runs strictly where the turret is LOCAL (auto-hands off on Zeus/HC ownership transfers!).
 *   - Tracks micro-UAVs including Crocus FPVs (irTarget=0, radarTarget=0), Tura, Darter, etc.
 *   - Enforces minimum safe elevation angle (default +5 deg) so it never shreds friendly ground troops.
 *   - Consumes real onboard magazines (stops cleanly when winchester).
 *   - Optional C-RAM incoming warning klaxon + realistic timed proximity airburst (flak) bursts.
 *
 * Arguments:
 * 0: Turret / AA Vehicle <OBJECT>
 * 1: Engage Range (m) <NUMBER> (default 1000; <= 0 uses CBA mdu_ai_cramDefaultRange)
 * 2: Minimum Safe Elevation (deg) <NUMBER> (default 5)
 * 3: Enable Proximity Airburst Flak <BOOL> (default true)
 * 4: Play C-RAM Warning Siren <BOOL> (default true)
 * 5: Track Fiber-Optic Optically (50% range) <BOOL> (default true)
 * 6: Target Filter ("DRONES" | "AIR") <STRING> (default "DRONES")
 * 7: Unlimited Ammo <BOOL> (default false; optional auto-replenish when low)
 */

params [
    ["_turret", objNull, [objNull]],
    ["_engageRange", 0, [0]],
    ["_minElev", 5, [0]],
    ["_useAirburst", true, [true]],
    ["_playSiren", true, [true]],
    ["_detectFiber", true, [true]],
    ["_filter", "DRONES", [""]],
    ["_unlimitedAmmo", false, [false]],
    ["_isHandoff", false, [false]]
];

if (_engageRange <= 0) then {
    _engageRange = missionNamespace getVariable ["mdu_ai_cramDefaultRange", 500];
};

if (isNull _turret || {!alive _turret}) exitWith {};
if (!local _turret) exitWith {
    [_turret, _engageRange, _minElev, _useAirburst, _playSiren, _detectFiber, _filter, _unlimitedAmmo, _isHandoff] remoteExecCall ["MDU_fnc_startCramAI", _turret];
};
if (!_isHandoff && {_turret getVariable ["mdu_cram_running", false]}) exitWith {};

// Ensure autonomous turret has an AI gunner crew
if (isNull (gunner _turret) && {count crew _turret == 0}) then {
    createVehicleCrew _turret;
};

// Pick primary AA/HMG turret path and gun weapon across [0] and any other turrets (works on Praetorian, Cheetah, Fennek HMG, technicals!)
private _nonGuns = ["Laserdesignator_mounted", "CMFlareLauncher", "SmokeLauncher", "Laserdesignator_pilotCamera"];
private _candTurrets = [[0]] + ((allTurrets [_turret, false]) - [[0]]);
private _turretPath = [0];
private _gunWpn = "";
{
    private _tp = _x;
    private _wpns = (_turret weaponsTurret _tp) - _nonGuns;
    private _picked = "";
    {
        private _wl = toLower _x;
        if (_wl find "missile" < 0 && {_wl find "titan" < 0} && {_wl find "horn" < 0} && {_wl find "smoke" < 0} && {_wl find "flare" < 0} && {_wl find "laser" < 0}) exitWith {
            _picked = _x;
        };
    } forEach _wpns;
    if (_picked == "" && {count _wpns > 0}) then {
        private _nonHorn = _wpns findIf {private _l = toLower _x; (_l find "horn" < 0) && {_l find "smoke" < 0}};
        if (_nonHorn >= 0) then {_picked = _wpns select _nonHorn;};
    };
    if (_picked != "") exitWith {
        _turretPath = _tp;
        _gunWpn = _picked;
    };
} forEach _candTurrets;

private _gunner = _turret turretUnit _turretPath;
if (isNull _gunner) then {_gunner = gunner _turret;};
if (isNull _gunner) exitWith {};

private _tSide = side group _turret;
if (_tSide isEqualTo sideUnknown || {_tSide isEqualTo civilian}) then {
    _tSide = [east, west, independent, west] param [getNumber (configOf _turret >> "side"), west];
};

private _grp = group _gunner;
if (!isNull _grp) then {
    _grp setBehaviour "COMBAT";
    _grp setCombatMode "RED";
};

// Enable vehicle active radar if present (setAutonomous only for UAV turrets)
_turret setVehicleRadar 1;
if (unitIsUAV _turret) then {_turret setAutonomous true;};

// Determine realistic projectile muzzle velocity from weapon/magazine config (fallback 1050 m/s for 20mm Phalanx)
private _muzzleVel = 1050;
if (_gunWpn != "") then {
    private _mags = _turret magazinesTurret _turretPath;
    if (count _mags > 0) then {
        private _initSpd = getNumber (configFile >> "CfgMagazines" >> (_mags select 0) >> "initSpeed");
        if (_initSpd > 200) then {_muzzleVel = _initSpd;};
    };
};

private _cramGen = (_turret getVariable ["mdu_cram_gen", 0]) + 1;
_turret setVariable ["mdu_cram_gen", _cramGen, false];
_turret setVariable ["mdu_cram_running", true, true];
_turret setVariable ["mdu_cram_stop", false, true];
_turret setVariable ["mdu_cram_args", [_engageRange, _minElev, _useAirburst, _playSiren, _detectFiber, _filter, _unlimitedAmmo], true];

private _cramHdl = [_turret, _tSide, _engageRange max 150, _minElev max 0, _useAirburst, _playSiren, _detectFiber, toUpper _filter, _gunWpn, _turretPath, _muzzleVel, _unlimitedAmmo, _cramGen] spawn {
    params ["_turret", "_tSide", "_engageRange", "_minElev", "_useAirburst", "_playSiren", "_detectFiber", "_filterU", "_gunWpn", "_turretPath", "_muzzleVel", "_unlimitedAmmo", "_myCramGen"];

    private _target = objNull;
    private _lastSiren = -999;
    private _lastFlak = -999;
    private _burstOnTarget = 0;

    private _isStopped = {
        private _gNow = _turret turretUnit _turretPath;
        if (isNull _gNow) then {_gNow = gunner _turret;};
        isNull _turret ||
        {!alive _turret} ||
        {!alive _gNow} ||
        {(_turret getVariable ["mdu_cram_gen", _myCramGen]) != _myCramGen} ||
        {_turret getVariable ["mdu_cram_stop", false]} ||
        {_turret getVariable ["mdu_jammed", false]} ||
        {!isNull ((UAVControl _turret) param [0, objNull])}
    };

    private _findBestAirThreat = {
        private _tPos = getPosASL _turret;
        private _eyePos = _tPos vectorAdd [0, 0, 2.4];
        private _best = objNull;
        private _bestDist = 1e9;

        private _pool = +allUnitsUAV;
        if (_filterU == "AIR") then {
            {
                _pool pushBackUnique _x;
            } forEach ((ASLToAGL _tPos) nearEntities ["Air", _engageRange]);
        };

        {
            private _cand = _x;
            if (
                !isNull _cand &&
                {alive _cand} &&
                {_cand != _turret} &&
                {_cand isKindOf "Air"} &&
                {!(_cand getVariable ["mdu_jammed", false])} &&
                {isEngineOn _cand || {((getPosATL _cand) select 2) > 3.5}}
            ) then {
                private _isUav = (unitIsUAV _cand) || {[_cand] call MDU_fnc_isDrone};
                if (_filterU == "AIR" || {_isUav}) then {
                    private _cSide = side group _cand;
                    if (_cSide isEqualTo sideUnknown || {_cSide isEqualTo civilian}) then {
                        _cSide = [east, west, independent, civilian] param [getNumber (configOf _cand >> "side"), sideUnknown];
                    };
                    if ([_tSide, _cSide] call BIS_fnc_sideIsEnemy) then {
                        private _cPos = getPosASL _cand;
                        private _dist = _eyePos distance _cPos;
                        private _isFO = [_cand] call MDU_fnc_isFiberOptic;
                        private _maxAllowed = if (_isFO) then {
                            if (_detectFiber) then {_engageRange * 0.50} else {-1}
                        } else {
                            _engageRange
                        };

                        if (_maxAllowed > 0 && {_dist <= _maxAllowed} && {_dist >= 22} && {_dist < _bestDist}) then {
                            // Enforce safe minimum elevation angle so turret never shoots into friendly ground area
                            private _dz = (_cPos select 2) - (_eyePos select 2);
                            private _hDist = (_eyePos distance2D _cPos) max 0.1;
                            private _elevDeg = _dz atan2 _hDist;

                            if (_elevDeg >= _minElev) then {
                                private _los = !terrainIntersectASL [_eyePos, _cPos] &&
                                    {([_turret, "FIRE", _cand] checkVisibility [_eyePos, _cPos]) > 0.08};
                                if (_los) then {
                                    _bestDist = _dist;
                                    _best = _cand;
                                };
                            };
                        };
                    };
                };
            };
        } forEach _pool;
        _best
    };

    private _handedOff = false;
    while {!(call _isStopped)} do {
        // Seamless MP / HC locality handoff if Zeus or HC transfers turret ownership
        if (!local _turret) exitWith {
            _handedOff = true;
            private _re = _turret getVariable ["mdu_cram_args", []];
            if !(_re isEqualTo []) then {
                ([_turret] + _re + [true]) remoteExecCall ["MDU_fnc_startCramAI", _turret];
            };
        };

        // Optional Unlimited Ammo (per-module or global CBA setting; runs strictly where _turret is local!)
        private _infAmmo = _unlimitedAmmo || {missionNamespace getVariable ["mdu_ai_cramUnlimitedAmmo", false]};
        if (_infAmmo && {(_gunWpn != "" && {(_turret ammo _gunWpn) < 80}) || {!someAmmo _turret}}) then {
            _turret setVehicleAmmo 1;
        };

        // Check real onboard ammo (stops cleanly when winchester if Unlimited Ammo is off)
        private _hasAmmo = if (_gunWpn != "") then {(_turret ammo _gunWpn) > 0 || {someAmmo _turret}} else {someAmmo _turret};
        if (!_hasAmmo) then {
            sleep 2.0;
        } else {
            // Re-acquire or validate active air target
            private _needNew = isNull _target || {!alive _target} || {_target getVariable ["mdu_jammed", false]};
            if (!_needNew) then {
                private _ePos = (getPosASL _turret) vectorAdd [0, 0, 2.4];
                private _cPos = getPosASL _target;
                private _d = _ePos distance _cPos;
                private _elev = ((_cPos select 2) - (_ePos select 2)) atan2 ((_ePos distance2D _cPos) max 0.1);
                if (_d > (_engageRange * 1.1) || {_d < 20} || {_elev < _minElev} || {terrainIntersectASL [_ePos, _cPos]}) then {
                    _needNew = true;
                };
            };

            if (_needNew) then {
                _target = call _findBestAirThreat;
                _burstOnTarget = 0;
            };

            if (isNull _target) then {
                sleep 0.35;
            } else {
                private _now = diag_tickTime;
                private _gunner = _turret turretUnit _turretPath;
                if (isNull _gunner) then {_gunner = gunner _turret;};
                private _grp = group _gunner;

                // Optional authentic C-RAM incoming warning klaxon! (300m balanced carry)
                if (_playSiren && {(_now - _lastSiren) >= 3.2} && {isClass (configFile >> "CfgPatches" >> "mdu_detector")}) then {
                    _lastSiren = _now;
                    playSound3D ["mdu_detector\sounds\mdu_alarm_cram.wav", _turret, false, (getPosASL _turret) vectorAdd [0, 0, 2.6], 3.5, 1.0, 300];
                };

                // Compute 3D velocity-lead aim point
                private _tPos = (getPosASL _turret) vectorAdd [0, 0, 2.4];
                private _cPos = getPosASL _target;
                private _dist = _tPos distance _cPos;
                private _tof = (_dist / (_muzzleVel max 400)) min 1.4;
                private _leadASL = _cPos vectorAdd ((velocity _target) vectorMultiply _tof);

                if (!isNull _grp) then {_grp reveal [_target, 4];};
                _gunner doWatch (ASLToAGL _leadASL);
                _gunner doTarget _target;

                // Verify real barrel alignment before opening fire (never shoot backward while slewing!)
                private _aimVec = vectorNormalized (_leadASL vectorDiff _tPos);
                private _muzzleDir = if (_gunWpn != "") then {
                    vectorNormalized (_turret weaponDirection _gunWpn)
                } else {
                    _aimVec
                };
                private _dot = (_muzzleDir vectorDotProduct _aimVec) min 1 max -1;
                private _angErr = acos _dot;

                if (_angErr <= 11.5) then {
                    // Fire authentic real turret burst (genuinely expends real 20mm/35mm/12.7mm ammo; never fires SmokeLauncher!)
                    private _wpnIdx = -1;
                    if (_gunWpn != "") then {
                        _turret selectWeaponTurret [_gunWpn, _turretPath];
                        _wpnIdx = (_turret weaponsTurret _turretPath) find _gunWpn;
                    };
                    for "_b" from 1 to 4 do {
                        if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                        if (_gunWpn != "") then {
                            private _beforeA = _turret ammo _gunWpn;
                            _turret fireAtTarget [_target, _gunWpn];
                            if ((_turret ammo _gunWpn) >= _beforeA && {_wpnIdx >= 0}) then {
                                _turret action ["useWeapon", _turret, _gunner, _wpnIdx];
                            };
                        } else {
                            _gunner doFire _target;
                        };
                        sleep 0.055;
                    };

                    // Optional C-RAM Proximity Airburst (Flak / AHEAD timed shrapnel against tiny drones!)
                    if (_useAirburst && {_angErr <= 8.5} && {(_now - _lastFlak) >= 0.55}) then {
                        _lastFlak = _now;
                        _burstOnTarget = _burstOnTarget + 1;

                        [_target, _leadASL, _tof, _burstOnTarget, _dist] spawn {
                            params ["_tgt", "_aimASL", "_delay", "_burstIdx", "_rng"];
                            sleep (_delay max 0.08);
                            if (isNull _tgt || {!alive _tgt}) exitWith {};

                            // Tightening flak bracketing with consecutive aligned bursts
                            private _spread = (6.5 - (_burstIdx * 1.4) + (_rng / 450)) max 1.2;
                            private _tgtNow = getPosASL _tgt;
                            private _flakPos = _tgtNow vectorAdd [
                                (random (2 * _spread)) - _spread,
                                (random (2 * _spread)) - _spread,
                                (random (1.6 * _spread)) - (0.8 * _spread)
                            ];

                            // Compact visual + shrapnel airburst puff (no heavy ground craters!)
                            private _fx = createVehicle ["HelicopterExploSmall", ASLToAGL _flakPos, [], 0, "CAN_COLLIDE"];
                            _fx setPosASL _flakPos;

                            // Proximity shrapnel hit against tiny micro-UAV hitbox
                            if (!isNull _tgt && {alive _tgt}) then {
                                private _missDist = _flakPos distance _tgtNow;
                                private _isMicroUav = (unitIsUAV _tgt) || {[_tgt] call MDU_fnc_isDrone};
                                if (_isMicroUav && {_missDist <= 5.2 || {_burstIdx >= 3 && {_missDist <= 7.5}}}) then {
                                    if (!isNull _tgt) then {
                                        if (local _tgt) then {
                                            [_tgt, 1] call MDU_fnc_damageEngineLocal;
                                        } else {
                                            [_tgt, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _tgt];
                                        };
                                    };
                                    if (!isNull _tgt) then {_tgt setDamage 1;};
                                };
                            };
                        };
                    };
                } else {
                    sleep 0.14;
                };
            };
        };
    };

    if (!isNull _turret && {!_handedOff} && {(_turret getVariable ["mdu_cram_gen", _myCramGen]) == _myCramGen}) then {
        _turret setVariable ["mdu_cram_running", false, true];
    };
};
_turret setVariable ["mdu_cram_localScript", _cramHdl, false];
