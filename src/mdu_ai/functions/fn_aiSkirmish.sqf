/*
 * Author: Maxwa
 * Armed Gun-Drone Skirmish AI ("SKIRMISH"):
 * Built primarily for small rifle/LMG quadcopters such as Western Sahara AP-5 Bustard
 * (B_UAV_02_lxWS with arifle_MX_SW_F, O_UAV_02_lxWS Roshanak AP-5 with LMG_Zafir_F,
 * I_UAV_02_lxWS / ION_UAV_02_lxWS with LMG_Mk200_F), and also supports larger
 * armed helicopter UAVs (MQ-12 Falcon).
 *
 * Features:
 *   - Disciplined, accurate bursts (stabilizes hover + aims gimbal turret BEFORE firing 4-5 rounds;
 *     NO uncontrolled full-auto mag-dumping while banking!).
 *   - Realistic Winchester (Out-of-Ammo) RTB / Disengage: when all combat weapons + reserve mags
 *     run dry (0 rounds left), climbs high (105-120m AGL) and breaks off >= 320m away from the
 *     combat zone instead of awkwardly hovering over enemies with an empty gun!
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 220, [0]],
    ["_detectRange", 420, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _grp = group driver _drone;
if (!isNull _grp) then {
    _grp setBehaviour "AWARE";
    _grp setCombatMode "YELLOW";
};

// Give Western Sahara lxWS_fnc_DroneWeapon init ~0.8s to finish mounting the rifle on turret [0]
private _waitEnd = diag_tickTime + 0.9;
waitUntil {
    sleep 0.15;
    isNull _drone || {!alive _drone} || {diag_tickTime > _waitEnd} ||
    {count (((_drone weaponsTurret [0]) + (weapons _drone)) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"]) > 0}
};
if (isNull _drone || {!alive _drone}) exitWith {};

private _launchPosASL = getPosASL _drone;
private _isSmallQuad  = (sizeOf (typeOf _drone)) < 6;
private _skirmishAlt  = if (_isSmallQuad) then {16 + (random 9)} else {38 + (random 14)};
private _standoff     = if (_isSmallQuad) then {42 + (random 20)} else {95 + (random 35)};
private _maxSpd       = if (_isSmallQuad) then {14} else {17};
private _engageRange  = if (_isSmallQuad) then {260} else {360};
private _orbitAng     = random 360;
private _orbitDir     = selectRandom [-1, 1];
private _lastBurst    = -999;
private _target       = objNull;
private _winchester   = false;
private _rtbGoalASL   = [];

private _nonCombat = ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"];

// Helper: count total live rounds across all combat weapons + compatible reserve magazines on this drone
private _getCombatAmmoInfo = {
    params ["_uav"];
    private _allT0  = (_uav weaponsTurret [0]) - _nonCombat;
    private _allDrv = (weapons _uav) - _nonCombat;
    private _gunner = gunner _uav;

    private _pickGunFirst = {
        params ["_list"];
        if (_list isEqualTo []) exitWith {""};
        private _gun = _list findIf {
            private _l = toLower _x;
            (_l find "arifle" >= 0) || {_l find "rifle" >= 0} || {_l find "lmg" >= 0} || {_l find "minigun" >= 0} || {_l find "hmg" >= 0} || {_l find "cannon" >= 0} || {_l find "smg" >= 0} || {_l find "zafir" >= 0} || {_l find "mk200" >= 0} || {_l find "mg" >= 0}
        };
        if (_gun >= 0) then {_list select _gun} else {_list select 0}
    };

    private _hasAmmoOrMag = {
        params ["_w"];
        if ((_uav ammo _w) > 0) exitWith {true};
        private _cMags = (getArray (configFile >> "CfgWeapons" >> _w >> "magazines")) apply {toLower _x};
        ((magazinesAmmo _uav) findIf {((toLower (_x select 0)) in _cMags) && {(_x select 1) > 0}}) >= 0
    };

    private _loadedT0  = _allT0 select {[_x] call _hasAmmoOrMag};
    private _loadedDrv = _allDrv select {[_x] call _hasAmmoOrMag};
    private _wpnT0  = [_loadedT0] call _pickGunFirst;
    private _wpnDrv = [_loadedDrv] call _pickGunFirst;
    private _useTurret = (!isNull _gunner) && {_wpnT0 != ""};
    private _wpn = if (_useTurret) then {_wpnT0} else {_wpnDrv};

    // Total rounds remaining across loaded weapon(s) + reserve mags
    private _totalRounds = 0;
    {
        private _w = _x;
        private _inW = (_uav ammo _w) max 0;
        private _cMags = (getArray (configFile >> "CfgWeapons" >> _w >> "magazines")) apply {toLower _x};
        private _mSum = 0;
        {
            if ((toLower (_x select 0)) in _cMags) then {_mSum = _mSum + ((_x select 1) max 0);};
        } forEach (magazinesAmmo _uav);
        _totalRounds = _totalRounds + (_inW max _mSum);
    } forEach (_allT0 + _allDrv);

    [_wpn, _useTurret, _gunner, _totalRounds, _allT0, _allDrv]
};

private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _drone getVariable ["mdu_ai_orderGen", 0];
private _switchedToScout = false;

private _isStopped = {
    isNull _drone ||
    {!alive _drone} ||
    {(_drone getVariable ["mdu_ai_runToken", 0]) != _myTok} ||
    {_drone getVariable ["mdu_ai_stop", false]} ||
    {_drone getVariable ["mdu_jammed", false]} ||
    {_drone getVariable ["mdu_hijacked", false]} ||
    {private _uc = UAVControl _drone; (!isNull (_uc param [0, objNull])) && {(_uc param [1, ""]) == "DRIVER"}}
};

private _handedOff = false;
while {!(call _isStopped) && {!_switchedToScout}} do {
    if (!local _drone) exitWith {
        _handedOff = true;
        private _reArgs = _drone getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_drone, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _drone];
        };
    };

    // =========================================================================
    // WINCHESTER (0 AMMO LEFT): CLIMB HIGH & FLY AWAY / RTB CLEANLY!
    // =========================================================================
    if (_winchester) then {
        private _dPos = getPosASL _drone;
        if (_rtbGoalASL isEqualTo []) then {
            // Fly back toward launch point if >= 220m away, else disengage 360m away from battle center!
            private _base2D = if ((_dPos distance2D _launchPosASL) >= 220) then {
                [_launchPosASL select 0, _launchPosASL select 1, 0]
            } else {
                private _awayDir = if (!isNull _target) then {_target getDir _drone} else {random 360};
                ([_dPos select 0, _dPos select 1, 0]) getPos [360, _awayDir]
            };
            _rtbGoalASL = [_base2D select 0, _base2D select 1, (getTerrainHeightASL _base2D) + 115];
        };

        private _distRtb = _dPos distance2D _rtbGoalASL;
        if (_distRtb > 55) then {
            [_drone, _rtbGoalASL, 20, 0.18, true] call MDU_fnc_aiSteerTo;
            sleep 0.15;
        } else {
            // Safely withdrawn far from combat -> transition cleanly to high-altitude Scout orbit!
            _switchedToScout = true;
            _drone setVariable ["mdu_ai_style", "SCOUT", true];
            [_drone, _side, _rtbGoalASL, 180, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
            _winchester = false;
            if (true) exitWith {};
        };
    } else {
        private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
        private _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};

        ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

        private _ordGen = _drone getVariable ["mdu_ai_orderGen", 0];
        if (_ordGen != _seenOrdGen) then {
            _seenOrdGen = _ordGen;
            _target = objNull;
        };

        // Check weapon ammo status FIRST so empty gun-drones immediately disengage & RTB!
        ([_drone] call _getCombatAmmoInfo) params ["_wpn", "_useTurret", "_gunner", "_totalRounds", "_allT0", "_allDrv"];
        if (_totalRounds <= 0 && {count (_allT0 + _allDrv) > 0}) then {
            _winchester = true;
            _drone setVariable ["mdu_skirm_winchester", true, true];
            if (!isNull _grp) then {_grp setCombatMode "BLUE";};
            if (!isNull _gunner) then {doStop _gunner; _gunner doWatch objNull;};
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU AI] Skirmish %1 Winchester (0 ammo) -> climbing out & RTB!", typeOf _drone]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
        } else {
            if (!_nearPlayer) then {
                _orbitAng = (_orbitAng + 20 * _orbitDir) mod 360;
                private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _skirmishAlt];
                _drone flyInHeight _skirmishAlt;
                (driver _drone) doMove _wp;
                sleep 2.0;
            } else {
                [_drone, _side, 220] call MDU_fnc_aiAlertGround;
                if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
                    _target = objNull;
                } else {
                    if (!isNull _forceTgt) then {
                        _target = _forceTgt;
                    } else {
                        private _effDetect = if (_searchCap > 0) then {_detectRange min _searchCap} else {_detectRange};
                        private _outOfAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > (_searchCap * 1.25)};
                        if (isNull _target || {!alive _target} || {_outOfAnchor} || {(_drone distance _target) > (_effDetect * 1.4)}) then {
                            _target = [_drone, _side, _effDetect, _targetFilter, false] call MDU_fnc_aiFindTarget;
                        };
                    };
                };

                if (isNull _target) then {
                    private _orbSpd = if (_transitOnly) then {_maxSpd max 18} else {if (_curRad <= 30) then {8} else {_maxSpd}};
                    _orbitAng = (_orbitAng + 1.6 * _orbitDir) mod 360;
                    private _orbPos = if (_transitOnly) then {
                        [_curCenter select 0, _curCenter select 1, 0]
                    } else {
                        [
                            (_curCenter select 0) + (sin _orbitAng) * (_curRad * 0.72),
                            (_curCenter select 1) + (cos _orbitAng) * (_curRad * 0.72),
                            0
                        ]
                    };
                    private _gASL = getTerrainHeightASL _orbPos;
                    [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _skirmishAlt], _orbSpd, 0.16, true] call MDU_fnc_aiSteerTo;
                    sleep 0.12;
                } else {
                    // Coordinated gun-drone crossfire spacing
                    _drone setVariable ["mdu_skirm_target", _target, false];
                    _drone setVariable ["mdu_skirm_ang", _orbitAng, false];
                    {
                        if (!isNull _x && {alive _x} && {_x != _drone} && {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} && {(_x getVariable ["mdu_skirm_target", objNull]) isEqualTo _target}) then {
                            private _aOther = _x getVariable ["mdu_skirm_ang", -999];
                            if (_aOther >= 0) then {
                                private _angDiff = abs (((_orbitAng - _aOther + 540) mod 360) - 180);
                                if (_angDiff < 65) then {
                                    _orbitAng = (_orbitAng + (6.5 * _orbitDir)) mod 360;
                                };
                            };
                        };
                    } forEach allUnitsUAV;

                    private _tASL = getPosASL _target;
                    private _dASL = getPosASL _drone;
                    private _dist = _dASL distance _tASL;
                    private _eyeFrom = _dASL vectorAdd [0, 0, -0.35];
                    private _tAimASL = _tASL vectorAdd [0, 0, 1.0];
                    private _vis = [_drone, "FIRE", _target] checkVisibility [_eyeFrom, _tAimASL];
                    private _hasFireLos = (_vis > 0.10) || {_dist < 35} || {
                        !terrainIntersectASL [_eyeFrom, _tAimASL] &&
                        {!(lineIntersects [_eyeFrom, _tAimASL, _drone, _target])}
                    };

                    // Keep turret smoothly tracking target with doWatch ONLY (prevents autonomous full-auto spray outside burst!)
                    if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_dist <= _engageRange} && {_wpn != ""}) then {
                        if (!isNull _grp) then {_grp reveal [_target, 4];};
                        if (_useTurret) then {
                            _drone selectWeaponTurret [_wpn, [0]];
                            _gunner doWatch _target;
                        };
                    };

                    // Disciplined bursts every 3.4s (never mag-dumping while turning!)
                    private _readyToBurst = (!(_drone getVariable ["mdu_trainingSafe", false])) && {_wpn != ""} && {(_drone ammo _wpn) > 0} && {_hasFireLos} && {_dist <= _engageRange} && {(diag_tickTime - _lastBurst) >= 3.4};

                    if (_readyToBurst) then {
                        _lastBurst = diag_tickTime;
                        private _fireUnit = if (_useTurret) then {_gunner} else {driver _drone};
                        if (_useTurret) then {
                            _drone selectWeaponTurret [_wpn, [0]];
                        } else {
                            _drone selectWeapon _wpn;
                        };
                        if (!isNull _fireUnit) then {
                            _fireUnit doWatch _target;
                            _fireUnit doTarget _target;
                        };

                        // Brief 0.55s steady hover so the gimbal rifle settles dead-on target before firing!
                        private _hoverASL = [(_dASL select 0), (_dASL select 1), ((getTerrainHeightASL _dASL) max (_tASL select 2)) + _skirmishAlt];
                        if (_isSmallQuad) then {
                            for "_p" from 1 to 5 do {
                                if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                                [_drone, _hoverASL, 2.5, 0.28, true] call MDU_fnc_aiSteerTo;
                                sleep 0.11;
                            };
                        };

                        // Controlled 4-5 round aimed burst (EXACTLY 1 shot per tick — fireAtTarget with useWeapon fallback, ZERO double-firing!)
                        private _burstShots = if (_isSmallQuad) then {4} else {6};
                        private _shotDelay  = if (_isSmallQuad) then {0.15} else {0.09};
                        private _wpnIdx = if (_useTurret) then {(_drone weaponsTurret [0]) find _wpn} else {(weapons _drone) find _wpn};

                        for "_s" from 1 to _burstShots do {
                            if (call _isStopped || {isNull _target} || {!alive _target} || {(_drone ammo _wpn) <= 0}) exitWith {};
                            if (_isSmallQuad) then {
                                [_drone, _hoverASL, 2.0, 0.25, true] call MDU_fnc_aiSteerTo;
                            };
                            private _beforeA = _drone ammo _wpn;
                            _drone fireAtTarget [_target, _wpn];
                            if ((_drone ammo _wpn) >= _beforeA && {!isNull _fireUnit} && {_wpnIdx >= 0}) then {
                                _drone action ["useWeapon", _drone, _fireUnit, _wpnIdx];
                            };
                            if (_s < _burstShots) then {sleep _shotDelay;};
                        };

                        if (random 1 < 0.35) then {_orbitDir = -_orbitDir;};
                    } else {
                        // Smooth rotor-physics flanking orbit around target
                        _orbitAng = (_orbitAng + (if (_isSmallQuad) then {1.65} else {1.35}) * _orbitDir) mod 360;
                        private _goalPos = [
                            (_tASL select 0) + (sin _orbitAng) * _standoff,
                            (_tASL select 1) + (cos _orbitAng) * _standoff,
                            0
                        ];
                        private _gASL = (getTerrainHeightASL _goalPos) max (_tASL select 2);
                        [_drone, [_goalPos select 0, _goalPos select 1, _gASL + _skirmishAlt], _maxSpd, 0.15, true] call MDU_fnc_aiSteerTo;
                    };
                    sleep 0.12;
                };
            };
        };
    };
};

if (!isNull _drone && {!_switchedToScout} && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {_drone setVariable ["mdu_ai_running", false, true];};
