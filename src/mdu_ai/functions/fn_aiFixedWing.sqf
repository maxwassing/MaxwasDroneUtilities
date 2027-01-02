/*
 * Author: Maxwa
 * Dedicated Fixed-Wing UCAV & Tactical Plane UAV AI ("FIXED_WING"):
 * Supports vanilla & modded fixed-wing UAVs/UCAVs across the full LowTac modpack:
 *   - MQ-9 Reaper (CUP_B_USMC_DYN_MQ9 — 8x AGM-114K Hellfire II + Laser)
 *   - YABHON-R3 / MQ-4A Greyhawk (B/O/I_UAV_02_dynamicLoadout_F — 6x Scalpel + Laser)
 *   - XQ-47B UCAV Sentinel (B_UAV_05_F — 2x GBU-12 + Laser)
 *   - QAV-80 Harpy (EF_QAV80_MJTF_* — 25mm Gatling + AA-04 + AMRAAM + AGM-65 + GBU-12)
 *   - KH-3A Fenghuang / Burraq UCAV (O_T_UAV_04_CAS_F)
 *   - Pchela-1T Recon Plane (CUP_B_Pchela1T_CDF / CUP_O_Pchela1T_RU — unarmed + Laser)
 *
 * Key Engineering Guarantees:
 *   - ZERO quadcopter setVelocity / aiSteerTo overrides — 100% native Arma 3 fixed-wing aerodynamics!
 *   - Never stalls on SWARM orders (ESCORT, INTERCEPT_AIR, STRIKE, STRIKE_HARD, INTERCEPT_TAG, GUARD).
 *   - Smart ordnance matching by target class (AA vs Air/Drones, ATGM/BOMB vs Armor/Veh, GUN vs Soft/Air)
 *     and disciplined salvo cooldowns (never dumps all 8 Hellfires on 1 rifleman!).
 *   - Active autonomous JTAC Laser Designation (creates/cleans side-matched LaserTarget on spotted
 *     ground targets for own GBU-12/Scalpel/Hellfire AND friendly 40mm Pike SAL strikes!).
 *   - Automatically pushes high-altitude AR Visor target uplinks (3500m) + LAMBS intel sharing.
 *   - Smoothly transitions to pure Recon + JTAC Laser Orbit when Winchester (0 combat ordnance left).
 */

params [
    ["_plane", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 550, [0]],
    ["_detectRange", 1600, [0]],
    ["_targetFilter", "ALL", [""]]
];

if (isNull _plane || {!alive _plane}) exitWith {};

private _grp = group driver _plane;
if (!isNull _grp) then {
    _grp setBehaviour "AWARE";
    _grp setCombatMode "YELLOW";
};

_plane setVehicleRadar 1;
if (unitIsUAV _plane) then {_plane setAutonomous true;};
if (!isEngineOn _plane) then {_plane engineOn true;};

private _isJet = ((getNumber (configOf _plane >> "maxSpeed")) >= 500) || {((toLower (typeOf _plane)) find "qav80" >= 0)} || {((toLower (typeOf _plane)) find "uav_05" >= 0)};
private _cruiseAlt = if (_isJet) then {360 + (random 70)} else {260 + (random 60)};
private _minOrbitRad = if (_isJet) then {650} else {480};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _target = objNull;
private _lastFire = -999;
private _lastRelay = -999;
private _lastWpUpdate = -999;
private _breakOffUntil = -999;
private _breakOffPos = [];
private _laserObj = objNull;
private _laserBoundTgt = objNull;

private _laserClass = switch (_side) do {
    case west:        {"LaserTargetW"};
    case east:        {"LaserTargetE"};
    case independent: {"LaserTargetI"};
    default           {"LaserTargetW"};
};

private _clearLaser = {
    if (!isNull _laserObj) then {
        detach _laserObj;
        deleteVehicle _laserObj;
        _laserObj = objNull;
    };
    _laserBoundTgt = objNull;
    if (!isNull _plane) then {
        _plane setVariable ["mdu_ai_laserTargetObj", objNull, true];
        _plane setVariable ["mdu_ai_laserTarget", objNull, true];
    };
};

// Zero-orphan guarantee if plane is deleted or destroyed by Zeus/cleanup while painting a target!
if !(_plane getVariable ["mdu_fw_ltEhAdded", false]) then {
    _plane setVariable ["mdu_fw_ltEhAdded", true, false];
    _plane addEventHandler ["Killed", {
        params ["_u"];
        private _lt = _u getVariable ["mdu_ai_laserTargetObj", objNull];
        if (!isNull _lt && {_lt isKindOf "LaserTarget"}) then {detach _lt; deleteVehicle _lt;};
        _u setVariable ["mdu_ai_laserTargetObj", objNull, true];
    }];
    _plane addEventHandler ["Deleted", {
        params ["_u"];
        private _lt = _u getVariable ["mdu_ai_laserTargetObj", objNull];
        if (!isNull _lt && {_lt isKindOf "LaserTarget"}) then {detach _lt; deleteVehicle _lt;};
    }];
};

// Choose best loaded combat weapon for a specific target class
private _pickWeaponForTarget = {
    params ["_wpnList", "_tgt"];
    private _loaded = _wpnList select {(_x select 3) > 0};
    if (_loaded isEqualTo []) exitWith {[]};

    private _isAirTgt = _tgt isKindOf "Air";
    private _isArmor = (_tgt isKindOf "Tank") || {_tgt isKindOf "Wheeled_APC_F"};
    private _isVeh = (_tgt isKindOf "LandVehicle") || {_tgt isKindOf "Ship"} || {_tgt isKindOf "StaticWeapon"};

    private _prio = if (_isAirTgt) then {
        ["AA", "GUN", "ATGM"]
    } else {
        if (_isArmor) then {
            ["ATGM", "BOMB", "ROCKET", "GUN"]
        } else {
            if (_isVeh) then {
                ["ATGM", "GUN", "ROCKET", "BOMB", "GMG"]
            } else {
                ["GUN", "ROCKET", "GMG", "ATGM", "BOMB"]
            }
        }
    };

    private _picked = [];
    {
        private _wantCat = _x;
        private _idx = _loaded findIf {(_x select 2) == _wantCat};
        if (_idx >= 0) exitWith {_picked = _loaded select _idx;};
    } forEach _prio;

    // Never drop gravity bombs on fast airborne aircraft!
    if (_picked isEqualTo [] && {!_isAirTgt}) then {
        _picked = _loaded select 0;
    };
    _picked
};

private _myTok = _plane getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _plane getVariable ["mdu_ai_orderGen", 0];

private _isStopped = {
    isNull _plane ||
    {!alive _plane} ||
    {(_plane getVariable ["mdu_ai_runToken", 0]) != _myTok} ||
    {_plane getVariable ["mdu_ai_stop", false]} ||
    {_plane getVariable ["mdu_jammed", false]} ||
    {_plane getVariable ["mdu_hijacked", false]} ||
    {private _uc = UAVControl _plane; (!isNull (_uc param [0, objNull])) && {(_uc param [1, ""]) == "DRIVER"}}
};

private _handedOff = false;
while {!(call _isStopped)} do {
    if (!local _plane) exitWith {
        _handedOff = true;
        call _clearLaser;
        private _reArgs = _plane getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_plane, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _plane];
        };
    };

    private _now = diag_tickTime;
    ([_plane, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

    // Immediate reaction to new Swarm Terminal orders
    private _ordGen = _plane getVariable ["mdu_ai_orderGen", 0];
    if (_ordGen != _seenOrdGen) then {
        _seenOrdGen = _ordGen;
        _target = objNull;
        _breakOffUntil = -999;
        call _clearLaser;
    };

    // Inspect live combat weapons + onboard laser designator
    ([_plane] call MDU_fnc_aiClassifyWeapons) params ["_combatWpns", "_totalAmmo", "_laserInfo"];
    private _isArmed = (_totalAmmo > 0) && {count _combatWpns > 0};
    private _hasLaser = !(_laserInfo isEqualTo []) || {_plane isKindOf "Plane"};
    private _fwMode = toUpper (_plane getVariable ["mdu_ai_fwMode", if (_isArmed) then {"STRIKE"} else {"RECON"}]);
    private _effFilter = if (_fwMode == "CAP") then {"AIR"} else {_targetFilter};

    if (!_isArmed && {count _combatWpns > 0} && {!(_plane getVariable ["mdu_fw_winchester", false])}) then {
        _plane setVariable ["mdu_fw_winchester", true, true];
        if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
            [format ["[MDU AI] Fixed-Wing %1 Winchester (0 ordnance) -> continuing as high-alt JTAC / Scout!", typeOf _plane]] remoteExecCall ["MDU_fnc_debugChat", 0];
        };
    };

    // Determine effective search range (Fixed-Wing sensors scan 1200-2400m!)
    private _effDetect = _detectRange max 1200;
    if (_searchCap > 0) then {
        _effDetect = _effDetect min (_searchCap max 950);
    };

    // Respect HOLD_FIRE, transit-only STRIKE_HARD, or optical laser dazzler
    private _dazzled = time < (_plane getVariable ["mdu_ai_dazzledUntil", -999]);
    if (_holdFire || {_transitOnly} || {_dazzled}) then {
        _target = objNull;
        call _clearLaser;
        if (!isNull _grp) then {_grp setCombatMode "BLUE";};
    } else {
        if (!isNull _grp) then {
            _grp setCombatMode (if (_isArmed) then {"YELLOW"} else {"BLUE"});
        };
        if (!isNull _forceTgt && {alive _forceTgt}) then {
            _target = _forceTgt;
        } else {
            private _outOfAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > ((_searchCap max 950) * 1.45)};
            if (isNull _target || {!alive _target} || {_outOfAnchor} || {(_plane distance2D _target) > (_effDetect * 1.6)}) then {
                _target = [_plane, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget;
            };
        };
    };

    // Share intel to friendly MDU swarms, LAMBS & AR Visors (3500m high-altitude datalink!)
    if ((_now - _lastRelay) >= 2.5) then {
        _lastRelay = _now;
        private _relayRad = (missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800]) max 1800;
        if (!isNull _target && {alive _target}) then {
            [_plane, _side, _target, _relayRad, (!_holdFire)] call MDU_fnc_aiShareIntel;
        } else {
            // Even when holding fire or unarmed, spot targets for AR Visor & friendly swarms!
            private _spot = [_plane, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget;
            if (!isNull _spot) then {
                [_plane, _side, _spot, _relayRad, false] call MDU_fnc_aiShareIntel;
            };
        };
    };

    // Maintain or clean up JTAC LaserTarget on ground targets (works for own GBU/Hellfire/Scalpel AND friendly 40mm Pike SAL!)
    private _wantLaserOn = (!isNull _target) && {alive _target} && {!_holdFire} && {!_dazzled} && {!(_target isKindOf "Air")} && {_hasLaser} && {!(_plane getVariable ["mdu_trainingSafe", false])};
    if (_wantLaserOn) then {
        private _pASL = getPosASL _plane;
        private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.0];
        private _los = !terrainIntersectASL [_pASL, _tASL];
        if (_los && {(_pASL distance _tASL) <= 2600}) then {
            if (isNull _laserObj || {!alive _laserObj}) then {
                _laserObj = createVehicle [_laserClass, ASLToAGL _tASL, [], 0, "CAN_COLLIDE"];
                _plane setVariable ["mdu_ai_laserTargetObj", _laserObj, true];
                _laserBoundTgt = objNull;
            };
            if (!isNull _laserObj) then {
                // Attach smoothly so moving convoys stay painted at 60 FPS with 0 jitter!
                if (_laserBoundTgt isNotEqualTo _target) then {
                    detach _laserObj;
                    _laserObj attachTo [_target, [0, 0, 1.0]];
                    _laserBoundTgt = _target;
                };
                _plane setVariable ["mdu_ai_laserTarget", _target, true];
            };
            private _gun = gunner _plane;
            if (!isNull _gun && {alive _gun}) then {
                if (!isNull _grp) then {_grp reveal [_target, 4];};
                _gun doWatch _target;
            };
        } else {
            call _clearLaser;
        };
    } else {
        call _clearLaser;
    };

    // =========================================================================
    // FLIGHT & WEAPON ENGAGEMENT (100% NATIVE FIXED-WING AERODYNAMICS!)
    // =========================================================================
    private _orbRad = (_curRad max _minOrbitRad);
    private _drv = driver _plane;
    private _gun = gunner _plane;
    _plane flyInHeight _cruiseAlt;

    // Pick best combat weapon for current target (if armed & not trainingSafe)
    private _pickedWpn = if (_isArmed && {!isNull _target} && {alive _target} && {!(_plane getVariable ["mdu_trainingSafe", false])}) then {
        [_combatWpns, _target] call _pickWeaponForTarget
    } else {[]};

    private _hasPilotOnlyWpn = (!(_pickedWpn isEqualTo [])) && {((_pickedWpn select 1) isEqualTo [-1]) || {isNull _gun}};

    if (_transitOnly) then {
        // Direct high-speed transit to STRIKE_HARD area (plane never stalls!)
        if ((_now - _lastWpUpdate) >= 2.0) then {
            _lastWpUpdate = _now;
            if (!isNull _drv) then {
                _drv doMove [_curCenter select 0, _curCenter select 1, _cruiseAlt];
            };
        };
    } else {
        if (!(_pickedWpn isEqualTo []) && {_now >= _breakOffUntil}) then {
            _pickedWpn params ["_wpn", "_wpnTp", "_wpnCat", "_wpnAmmo"];
            private _d2d = _plane distance2D _target;
            private _pASL = getPosASL _plane;
            private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.0];
            private _losOk = !terrainIntersectASL [_pASL, _tASL];

            if (!isNull _grp) then {_grp reveal [_target, 4];};

            private _minEnv = switch (_wpnCat) do {
                case "BOMB":   {350};
                case "AA":     {300};
                case "ATGM":   {320};
                case "GUN":    {220};
                default        {250};
            };
            private _maxEnv = switch (_wpnCat) do {
                case "BOMB":   {1400};
                case "AA":     {2400};
                case "ATGM":   {2200};
                case "GUN":    {1100};
                default        {1500};
            };
            private _salvoCd = switch (_wpnCat) do {
                case "BOMB":   {11.0};
                case "ATGM":   {9.0};
                case "AA":     {7.5};
                case "GUN":    {4.0};
                default        {7.0};
            };

            // Determine attack flight vector:
            // - Turret UCAVs (MQ-9, Greyhawk, Sentinel): smooth wide standoff orbit around target so turret stays aimed!
            // - Fixed-nose UCAVs (QAV-80 Harpy): fly direct attack leg onto target, fire when nose aligns, then egress!
            if (_hasPilotOnlyWpn) then {
                if (_d2d > _minEnv) then {
                    if ((_now - _lastWpUpdate) >= 1.5) then {
                        _lastWpUpdate = _now;
                        private _runAlt = if (_target isKindOf "Air") then {(((getPosATL _target) select 2) + 40) max 220} else {_cruiseAlt};
                        _plane flyInHeight _runAlt;
                        if (!isNull _drv) then {
                            private _passPt = (getPosASL _target) vectorAdd ((vectorNormalized ((getPosASL _target) vectorDiff _pASL)) vectorMultiply 300);
                            _drv doMove [_passPt select 0, _passPt select 1, _runAlt];
                        };
                    };
                } else {
                    // Too close -> break off cleanly for next attack run!
                    _breakOffUntil = _now + 11.0;
                    private _egDir = (_target getDir _plane) + (35 * _orbitDir);
                    _breakOffPos = (ASLToAGL (getPosASL _target)) getPos [(_minOrbitRad + 350), _egDir];
                    _breakOffPos set [2, _cruiseAlt];
                    if (!isNull _drv) then {_drv doMove _breakOffPos;};
                };
            } else {
                // Turret UCAV: maintain smooth wide pylon orbit centered over target!
                if ((_now - _lastWpUpdate) >= 2.2) then {
                    _lastWpUpdate = _now;
                    _orbitAng = (_orbitAng + 36 * _orbitDir) mod 360;
                    private _tPos = getPosASL _target;
                    private _orbWP = [
                        (_tPos select 0) + (sin _orbitAng) * (_minOrbitRad max 620),
                        (_tPos select 1) + (cos _orbitAng) * (_minOrbitRad max 620),
                        _cruiseAlt
                    ];
                    if (!isNull _drv) then {_drv doMove _orbWP;};
                };
            };

            // Aim & fire disciplined ordnance release when inside envelope with clean LOS!
            private _fireUnit = if (_hasPilotOnlyWpn) then {_drv} else {_gun};
            if (!isNull _fireUnit && {alive _fireUnit}) then {
                if (_hasPilotOnlyWpn) then {
                    _plane selectWeapon _wpn;
                } else {
                    _plane selectWeaponTurret [_wpn, _wpnTp];
                };
                _fireUnit doWatch _target;
                _fireUnit doTarget _target;

                private _toTgtV = vectorNormalized (_tASL vectorDiff _pASL);
                private _noseDot = (vectorNormalized (vectorDir _plane)) vectorDotProduct _toTgtV;
                private _aligned = if (_hasPilotOnlyWpn) then {_noseDot >= (cos 20)} else {true};
                private _fireTgtObj = if (_wpnCat in ["BOMB", "ATGM"] && {!isNull _laserObj} && {!(_target isKindOf "Air")}) then {_laserObj} else {_target};

                if (_losOk && {_aligned} && {_d2d >= _minEnv} && {_d2d <= _maxEnv} && {(_now - _lastFire) >= _salvoCd}) then {
                    _lastFire = _now;
                    private _shots = if (_wpnCat == "GUN") then {6} else {1};
                    private _wpnIdx = if (_hasPilotOnlyWpn) then {
                        private _dw = _plane weaponsTurret [-1];
                        if (_dw isEqualTo []) then {(weapons _plane) find _wpn} else {_dw find _wpn}
                    } else {
                        (_plane weaponsTurret _wpnTp) find _wpn
                    };

                    for "_s" from 1 to _shots do {
                        if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                        private _beforeA = _plane ammo _wpn;
                        _plane fireAtTarget [_fireTgtObj, _wpn];
                        if ((_plane ammo _wpn) >= _beforeA) then {
                            _plane fireAtTarget [_target, _wpn];
                        };
                        if (
                            (_plane ammo _wpn) >= _beforeA &&
                            {_wpnIdx >= 0} &&
                            {local _fireUnit} &&
                            {_hasPilotOnlyWpn || {(_plane turretLocal _wpnTp) && {(_plane currentWeaponTurret _wpnTp) == _wpn}}}
                        ) then {
                            _plane action ["useWeapon", _plane, _fireUnit, _wpnIdx];
                        };
                        if (_s < _shots) then {sleep 0.08;};
                    };

                    _plane setVariable ["mdu_fw_salvos", (_plane getVariable ["mdu_fw_salvos", 0]) + 1, true];
                    if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                        [format ["[MDU AI] Fixed-Wing %1 engaged %2 with %3 (%4) at %5m", typeOf _plane, typeOf _target, _wpn, _wpnCat, round _d2d]] remoteExecCall ["MDU_fnc_debugChat", 0];
                    };

                    if (_hasPilotOnlyWpn) then {
                        _breakOffUntil = _now + 10.5;
                        private _egDir = (_target getDir _plane) + (40 * _orbitDir);
                        _breakOffPos = (ASLToAGL (getPosASL _target)) getPos [(_minOrbitRad + 400), _egDir];
                        _breakOffPos set [2, _cruiseAlt];
                        if (!isNull _drv) then {_drv doMove _breakOffPos;};
                    };
                };
            };
        } else {
            // Smooth continuous orbit around anchor (or egress leg after a fixed-nose pass!)
            if ((_now - _lastWpUpdate) >= 2.2) then {
                _lastWpUpdate = _now;
                if (_now < _breakOffUntil && {!(_breakOffPos isEqualTo [])}) then {
                    if (!isNull _drv) then {_drv doMove _breakOffPos;};
                } else {
                    _orbitAng = (_orbitAng + 36 * _orbitDir) mod 360;
                    private _wp = [
                        (_curCenter select 0) + (sin _orbitAng) * _orbRad,
                        (_curCenter select 1) + (cos _orbitAng) * _orbRad,
                        _cruiseAlt
                    ];
                    if (!isNull _drv) then {_drv doMove _wp;};
                };
            };
        };
    };

    sleep 0.75;
};

call _clearLaser;
if (!isNull _plane && {!_handedOff} && {(_plane getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    _plane setVariable ["mdu_ai_running", false, true];
};
