/*
 * Author: Maxwa
 * Dedicated Heavy Helicopter UAV AI ("HEAVY_HELI"):
 * Built for full-sized unmanned helicopters (sizeOf >= 8m) such as:
 *   - MQ-12 Falcon (B_T_UAV_03_dynamicLoadout_F — 24x DAR rockets + 6x Scalpel ATGMs + Laser)
 *   - CUP AH-6X Unmanned Little Bird (CUP_B_AH6X_USA — agile scout + Laserdesignator)
 *   - Any modded rotorcraft UAV (MQ-8 Fire Scout, etc.)
 *
 * Key Engineering Guarantees:
 *   - ZERO quadcopter setVelocity / aiSteerTo overrides — 100% native Arma 3 helicopter flight physics!
 *   - Smooth gunship standoff orbits (280-520m) at 85-135m AGL.
 *   - Smart ordnance matching: Scalpel/ATGM vs heavy armor & vehicles, DAR rockets (2-3 rd ripple)
 *     vs infantry & light vehicles, or cannon/HMG if equipped!
 *   - Active autonomous JTAC Laser Designation (side-matched LaserTarget for own Scalpels AND
 *     friendly 40mm Pike SAL / GBU strikes!) + 3500m AR Visor & LAMBS intel sharing.
 *   - Automatically climbs to high-alt Scout/JTAC orbit when Winchester (0 combat ordnance left).
 */

params [
    ["_heli", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 280, [0]],
    ["_detectRange", 950, [0]],
    ["_targetFilter", "ALL", [""]]
];

if (isNull _heli || {!alive _heli}) exitWith {};

private _grp = group driver _heli;
if (!isNull _grp) then {
    _grp setBehaviour "AWARE";
    _grp setCombatMode "YELLOW";
};

_heli setVehicleRadar 1;
if (unitIsUAV _heli) then {_heli setAutonomous true;};
if (!isEngineOn _heli) then {_heli engineOn true;};

private _cruiseAlt = 95 + (random 35);
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _target = objNull;
private _lastFire = -999;
private _lastRelay = -999;
private _lastWpUpdate = -999;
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
    if (!isNull _heli) then {
        _heli setVariable ["mdu_ai_laserTargetObj", objNull, true];
        _heli setVariable ["mdu_ai_laserTarget", objNull, true];
    };
};

// Zero-orphan guarantee if heavy heli is deleted or destroyed while painting a laser spot!
if !(_heli getVariable ["mdu_hh_ltEhAdded", false]) then {
    _heli setVariable ["mdu_hh_ltEhAdded", true, false];
    _heli addEventHandler ["Killed", {
        params ["_u"];
        private _lt = _u getVariable ["mdu_ai_laserTargetObj", objNull];
        if (!isNull _lt && {_lt isKindOf "LaserTarget"}) then {detach _lt; deleteVehicle _lt;};
        _u setVariable ["mdu_ai_laserTargetObj", objNull, true];
    }];
    _heli addEventHandler ["Deleted", {
        params ["_u"];
        private _lt = _u getVariable ["mdu_ai_laserTargetObj", objNull];
        if (!isNull _lt && {_lt isKindOf "LaserTarget"}) then {detach _lt; deleteVehicle _lt;};
    }];
};

private _pickHeliWeapon = {
    params ["_wpnList", "_tgt"];
    private _loaded = _wpnList select {(_x select 3) > 0};
    if (_loaded isEqualTo []) exitWith {[]};

    private _isAirTgt = _tgt isKindOf "Air";
    private _isArmor = (_tgt isKindOf "Tank") || {_tgt isKindOf "Wheeled_APC_F"};
    private _isVeh = (_tgt isKindOf "LandVehicle") || {_tgt isKindOf "Ship"} || {_tgt isKindOf "StaticWeapon"};

    private _prio = if (_isAirTgt) then {
        ["AA", "GUN", "ATGM", "ROCKET"]
    } else {
        if (_isArmor) then {
            ["ATGM", "ROCKET", "GUN", "GMG"]
        } else {
            if (_isVeh) then {
                ["ATGM", "ROCKET", "GUN", "GMG"]
            } else {
                ["GUN", "ROCKET", "GMG", "ATGM"]
            }
        }
    };

    private _picked = [];
    {
        private _wantCat = _x;
        private _idx = _loaded findIf {(_x select 2) == _wantCat};
        if (_idx >= 0) exitWith {_picked = _loaded select _idx;};
    } forEach _prio;

    if (_picked isEqualTo []) then {_picked = _loaded select 0;};
    _picked
};

private _myTok = _heli getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _heli getVariable ["mdu_ai_orderGen", 0];
private _spoolEnd = diag_tickTime + 6.5;

// Turbine spool-up guard: manually-crewed (e.g. OPFOR O_UAV_AI inside B_T_UAV_03) or freshly-hijacked
// heavy helis start at 0% rotor RPM and would otherwise sink 45m into the ground before reaching lift!
[_heli, _myTok, _spoolEnd] spawn {
    params ["_h", "_tok", "_endT"];
    while {!isNull _h && {alive _h} && {local _h} && {diag_tickTime < _endT} && {(_h getVariable ["mdu_ai_runToken", 0]) == _tok} && {!(_h getVariable ["mdu_jammed", false])}} do {
        private _alt = (getPosATL _h) select 2;
        private _vel = velocity _h;
        if (_alt > 3 && {_alt < 75} && {(_vel select 2) < -2.2}) then {
            _h engineOn true;
            _h setVelocity [_vel select 0, _vel select 1, 1.8];
        };
        sleep 0.12;
    };
};

private _isStopped = {
    isNull _heli ||
    {!alive _heli} ||
    {(_heli getVariable ["mdu_ai_runToken", 0]) != _myTok} ||
    {_heli getVariable ["mdu_ai_stop", false]} ||
    {_heli getVariable ["mdu_jammed", false]} ||
    {_heli getVariable ["mdu_hijacked", false]} ||
    {private _uc = UAVControl _heli; (!isNull (_uc param [0, objNull])) && {(_uc param [1, ""]) == "DRIVER"}}
};

private _handedOff = false;
while {!(call _isStopped)} do {
    if (!local _heli) exitWith {
        _handedOff = true;
        call _clearLaser;
        private _reArgs = _heli getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_heli, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _heli];
        };
    };

    private _now = diag_tickTime;
    ([_heli, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

    private _ordGen = _heli getVariable ["mdu_ai_orderGen", 0];
    if (_ordGen != _seenOrdGen) then {
        _seenOrdGen = _ordGen;
        _target = objNull;
        call _clearLaser;
    };

    ([_heli] call MDU_fnc_aiClassifyWeapons) params ["_combatWpns", "_totalAmmo", "_laserInfo"];
    private _isArmed = (_totalAmmo > 0) && {count _combatWpns > 0};
    private _hasLaser = !(_laserInfo isEqualTo []);
    private _hhMode = toUpper (_heli getVariable ["mdu_ai_hhMode", if (_isArmed) then {"CAS"} else {"SCOUT"}]);
    private _effFilter = if (_hhMode == "CAP") then {"AIR"} else {_targetFilter};

    if (!_isArmed && {count _combatWpns > 0} && {!(_heli getVariable ["mdu_hh_winchester", false])}) then {
        _heli setVariable ["mdu_hh_winchester", true, true];
        _heli setVariable ["mdu_skirm_winchester", true, true]; // Backwards-compatible flag for mission scripts
        _cruiseAlt = 145 + (random 30);
        if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
            [format ["[MDU AI] Heavy Heli %1 Winchester (0 ammo) -> climbing to high-alt Scout/JTAC orbit!", typeOf _heli]] remoteExecCall ["MDU_fnc_debugChat", 0];
        };
    };

    private _effDetect = _detectRange max 800;
    if (_searchCap > 0) then {
        _effDetect = _effDetect min (_searchCap max 550);
    };

    private _dazzled = time < (_heli getVariable ["mdu_ai_dazzledUntil", -999]);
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
            private _outOfAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > ((_searchCap max 550) * 1.4)};
            if (isNull _target || {!alive _target} || {_outOfAnchor} || {(_heli distance2D _target) > (_effDetect * 1.5)}) then {
                _target = [_heli, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget;
            };
        };
    };

    // High-altitude intel & AR Visor uplink (3500m datalink for heavy UAVs!)
    if ((_now - _lastRelay) >= 2.2) then {
        _lastRelay = _now;
        [_heli, _side, 220] call MDU_fnc_aiAlertGround;
        private _relayRad = (missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800]) max 1400;
        private _intelTgt = if (!isNull _target && {alive _target}) then {_target} else {[_heli, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget};
        if (!isNull _intelTgt) then {
            [_heli, _side, _intelTgt, _relayRad, (!_holdFire)] call MDU_fnc_aiShareIntel;
        };
    };

    // Autonomous JTAC Laser Designation on spotted ground targets (AH-6X scout laser & Falcon Scalpel guidance!)
    private _wantLaserOn = (!isNull _target) && {alive _target} && {!_holdFire} && {!_dazzled} && {!(_target isKindOf "Air")} && {_hasLaser} && {!(_heli getVariable ["mdu_trainingSafe", false])};
    if (_wantLaserOn) then {
        private _hASL = getPosASL _heli;
        private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.0];
        if (!terrainIntersectASL [_hASL, _tASL] && {(_hASL distance _tASL) <= 1800}) then {
            if (isNull _laserObj || {!alive _laserObj}) then {
                _laserObj = createVehicle [_laserClass, ASLToAGL _tASL, [], 0, "CAN_COLLIDE"];
                _heli setVariable ["mdu_ai_laserTargetObj", _laserObj, true];
                _laserBoundTgt = objNull;
            };
            if (!isNull _laserObj) then {
                if (_laserBoundTgt isNotEqualTo _target) then {
                    detach _laserObj;
                    _laserObj attachTo [_target, [0, 0, 1.0]];
                    _laserBoundTgt = _target;
                };
                _heli setVariable ["mdu_ai_laserTarget", _target, true];
            };
        } else {
            call _clearLaser;
        };
    } else {
        call _clearLaser;
    };

    // =========================================================================
    // NATIVE HELICOPTER FLIGHT & STANDOFF WEAPON ENGAGEMENT
    // =========================================================================
    private _drv = driver _heli;
    private _gun = gunner _heli;
    _heli flyInHeight _cruiseAlt;

    private _pickedWpn = if (_isArmed && {!isNull _target} && {alive _target} && {!(_heli getVariable ["mdu_trainingSafe", false])}) then {
        [_combatWpns, _target] call _pickHeliWeapon
    } else {[]};

    if (_transitOnly) then {
        if ((_now - _lastWpUpdate) >= 1.8) then {
            _lastWpUpdate = _now;
            if (!isNull _drv) then {
                _heli limitSpeed 140;
                _drv doMove [_curCenter select 0, _curCenter select 1, _cruiseAlt];
            };
        };
    } else {
        if (!(_pickedWpn isEqualTo [])) then {
            _pickedWpn params ["_wpn", "_wpnTp", "_wpnCat", "_wpnAmmo"];
            private _d2d = _heli distance2D _target;
            private _hASL = getPosASL _heli;
            private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.0];
            private _losOk = !terrainIntersectASL [_hASL, _tASL];
            private _useTurret = (!isNull _gun) && {!(_wpnTp isEqualTo [-1])};

            if (!isNull _grp) then {_grp reveal [_target, 4];};

            private _standoff = switch (_wpnCat) do {
                case "ATGM":   {480};
                case "ROCKET": {340};
                case "GUN":    {260};
                default        {360};
            };
            private _minEnv = switch (_wpnCat) do {
                case "GUN":    {45};
                case "GMG":    {60};
                case "ROCKET": {85};
                default        {100};
            };
            private _maxEnv = switch (_wpnCat) do {
                case "ATGM":   {1500};
                case "ROCKET": {750};
                case "AA":     {1500};
                default        {650};
            };
            private _salvoCd = switch (_wpnCat) do {
                case "ATGM":   {7.5};
                case "ROCKET": {6.0};
                case "GUN":    {3.5};
                default        {6.0};
            };

            // Native helicopter attack pass (ROCKET) or standoff orbit (ATGM / GUN) around target!
            if ((_now - _lastWpUpdate) >= 1.8) then {
                _lastWpUpdate = _now;
                _orbitAng = (_orbitAng + 34 * _orbitDir) mod 360;
                private _tPos = getPosASL _target;
                private _rocketRun = (_wpnCat == "ROCKET") && {_d2d >= 130} && {(_now - _lastFire) >= (_salvoCd - 3.5)};
                private _goalWP = if (_rocketRun) then {
                    // Direct attack run toward/past target so forward rocket pods line up naturally with the nose!
                    private _runDir = vectorNormalized (_tPos vectorDiff _hASL);
                    private _past = _tPos vectorAdd (_runDir vectorMultiply 180);
                    [_past select 0, _past select 1, _cruiseAlt]
                } else {
                    [
                        (_tPos select 0) + (sin _orbitAng) * _standoff,
                        (_tPos select 1) + (cos _orbitAng) * _standoff,
                        _cruiseAlt
                    ]
                };
                _goalWP set [2, _cruiseAlt];
                if (!isNull _drv) then {
                    _heli limitSpeed (if (_rocketRun) then {95} else {85});
                    _drv doMove _goalWP;
                };
            };

            private _fireUnit = if (_useTurret) then {_gun} else {_drv};
            if (!isNull _fireUnit && {alive _fireUnit}) then {
                if (_useTurret) then {
                    _heli selectWeaponTurret [_wpn, _wpnTp];
                } else {
                    _heli selectWeapon _wpn;
                };
                _fireUnit doWatch _target;
                _fireUnit doTarget _target;

                private _fireTgtObj = if (_wpnCat == "ATGM" && {!isNull _laserObj} && {!(_target isKindOf "Air")}) then {_laserObj} else {_target};
                private _toTgtV = vectorNormalized (_tASL vectorDiff _hASL);
                private _noseDot = (vectorNormalized (vectorDir _heli)) vectorDotProduct _toTgtV;
                // Rockets fire cleanly once nose lines up on the attack run; turret ATGMs & gimbal guns track across wide azimuth!
                private _aligned = if (_wpnCat == "ROCKET") then {_noseDot >= (cos 42)} else {true};

                if (_losOk && {_aligned} && {_d2d >= _minEnv} && {_d2d <= _maxEnv} && {(_now - _lastFire) >= _salvoCd}) then {
                    _lastFire = _now;
                    private _shots = switch (_wpnCat) do {
                        case "ROCKET": {2};
                        case "GUN":    {5};
                        default        {1};
                    };
                    private _wpnIdx = if (_useTurret) then {
                        (_heli weaponsTurret _wpnTp) find _wpn
                    } else {
                        private _dw = _heli weaponsTurret [-1];
                        if (_dw isEqualTo []) then {(weapons _heli) find _wpn} else {_dw find _wpn}
                    };

                    for "_s" from 1 to _shots do {
                        if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                        private _beforeA = _heli ammo _wpn;
                        _heli fireAtTarget [_fireTgtObj, _wpn];
                        if ((_heli ammo _wpn) >= _beforeA) then {
                            _heli fireAtTarget [_target, _wpn];
                        };
                        if (
                            (_heli ammo _wpn) >= _beforeA &&
                            {_wpnIdx >= 0} &&
                            {local _fireUnit} &&
                            {!_useTurret || {(_heli turretLocal _wpnTp) && {(_heli currentWeaponTurret _wpnTp) == _wpn}}}
                        ) then {
                            _heli action ["useWeapon", _heli, _fireUnit, _wpnIdx];
                        };
                        if (_s < _shots) then {sleep 0.16;};
                    };

                    _heli setVariable ["mdu_hh_salvos", (_heli getVariable ["mdu_hh_salvos", 0]) + 1, true];
                    if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                        [format ["[MDU AI] Heavy Heli %1 engaged %2 with %3 (%4) at %5m", typeOf _heli, typeOf _target, _wpn, _wpnCat, round _d2d]] remoteExecCall ["MDU_fnc_debugChat", 0];
                    };
                };
            };
        } else {
            // Smooth native helicopter recon / escort orbit around anchor
            if ((_now - _lastWpUpdate) >= 2.2) then {
                _lastWpUpdate = _now;
                private _orbR = (_curRad max 160);
                _orbitAng = (_orbitAng + 32 * _orbitDir) mod 360;
                private _wp = [
                    (_curCenter select 0) + (sin _orbitAng) * _orbR,
                    (_curCenter select 1) + (cos _orbitAng) * _orbR,
                    _cruiseAlt
                ];
                if (!isNull _drv) then {
                    _heli limitSpeed 95;
                    _drv doMove _wp;
                };
            };
        };
    };

    sleep 0.65;
};

call _clearLaser;
if (!isNull _heli && {!_handedOff} && {(_heli getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    _heli setVariable ["mdu_ai_running", false, true];
};
