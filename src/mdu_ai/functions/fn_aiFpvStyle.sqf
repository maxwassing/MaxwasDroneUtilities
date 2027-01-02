/*
 * Author: Maxwa
 * Realistic Multi-Style FPV / Kamikaze Drone AI:
 *   - "BLITZ"   : aggressive high-speed direct intercept (~125-140 km/h), real building breach strikes
 *                 (only when a target genuinely ducks inside a solid building!), and fast lethality!
 *   - "STALKER" : menacing rotor-physics orbit, low slow "peek-hovers", sweeping fly-by feints,
 *                 patient cover loitering outside buildings, then decisive terminal dive!
 *
 * Smoke/grass/bushes NEVER paralyze attacks (robust geometry LOS fallback matches fn_aiFindTarget);
 * only genuine solid Building/House cover triggers building-breach (BLITZ) or perimeter loiter (STALKER).
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_style", "BLITZ", [""]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 200, [0]],
    ["_detectRange", 320, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _isStalker = (_style == "STALKER");
private _cruiseAlt = if (_isStalker) then {26 + (random 10)} else {34 + (random 12)};
private _maxAttackSpeed = if (_isStalker) then {34} else {42};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
_drone setVariable ["mdu_ai_avoidBias", _orbitDir, false];

private _target = objNull;
private _stalkStart = -1;
private _stalkLimit = 12 + (random 10); // Punchy 12-22s menacing stalk before decisive terminal dive!
private _feintUntil = -1;
private _nextFeint = 0;
private _feintGoalASL = [];
private _peekUntil = -1;
private _nextPeek = 0;
private _peekGoalASL = [];
private _committing = false;

// Realistic chase state: overshoot climb-out, building cover loitering, and staggered swarm dives
private _overshootUntil = -1;
private _overshootGoalASL = [];
private _lastKnownASL = [];
private _losLostAt = -1;
private _loiterLimit = 18 + (random 14); // STALKER: 18-32s loitering outside solid buildings waiting for exposure
private _breachDelay = 2.0 + (random 1.5); // BLITZ: 2.0-3.5s check before breaching solid building wall
private _staggerUntil = -1;

// Choose realistic warhead based on drone classname
private _typeL = toLower (typeOf _drone);
private _warhead = if (_typeL find "_at" >= 0 || {_typeL find "rpg" >= 0}) then {
    "SatchelCharge_Remote_Ammo"
} else {
    "DemoCharge_Remote_Ammo"
};

private _detonate = {
    params ["_uav", "_ammo"];
    if (isNull _uav || {_uav getVariable ["mdu_fpv_detonated", false]}) exitWith {};
    _uav setVariable ["mdu_fpv_detonated", true, true];
    private _pos = getPosASL _uav;
    private _boom = createVehicle [_ammo, ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
    _boom setPosASL _pos;
    _boom setDamage 1;
    if (alive _uav) then {_uav setDamage 1;};
};

// Realistic FPV contact warhead: only detonate on impact if crashing near target (<= 14m) or hitting ground (<= 6m AGL)!
// Clean mid-air shootdowns at 40-100m AGL do NOT spawn a fake mid-air satchel explosion.
_drone setVariable ["mdu_fpv_warhead", _warhead];
if !(_drone getVariable ["mdu_fpv_killedEh", false]) then {
    _drone setVariable ["mdu_fpv_killedEh", true, false];
    _drone addEventHandler ["Killed", {
        params ["_uav"];
        if (!local _uav) exitWith {};
        if (_uav getVariable ["mdu_jammed", false] || {_uav getVariable ["mdu_trainingSafe", false]} || {_uav getVariable ["mdu_fpv_detonated", false]}) exitWith {};
        if (_uav getVariable ["mdu_fpv_committing", false]) then {
            private _t = _uav getVariable ["mdu_fpv_target", objNull];
            private _nearTgt = (!isNull _t && {(_uav distance _t) <= 14});
            private _nearGnd = (((getPosATL _uav) select 2) <= 6.5);
            if (_nearTgt || {_nearGnd}) then {
                _uav setVariable ["mdu_fpv_detonated", true, true];
                private _p = getPosASL _uav;
                private _w = _uav getVariable ["mdu_fpv_warhead", "DemoCharge_Remote_Ammo"];
                private _boom = createVehicle [_w, ASLToAGL _p, [], 0, "CAN_COLLIDE"];
                _boom setPosASL _p;
                _boom setDamage 1;
            };
        };
    }];
};

private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _drone getVariable ["mdu_ai_orderGen", 0];
private _prevASL = getPosASL _drone;
private _netGapASL = [];
private _netBreachASL = [];
private _netCheckAt = -999;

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
while {!(call _isStopped)} do {
    if (!local _drone) exitWith {
        _handedOff = true;
        private _reArgs = _drone getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_drone, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _drone];
        };
    };

    // Physical Anti-Drone Net collision check (CamoNet_* overhead canopy + Land_Net_Fence_* wire cages!)
    private _curASLNow = getPosASL _drone;
    private _netHit = false;
    if (((getPosATL _drone) select 2) < 28) then {
        private _forceTearNow = !(_netBreachASL isEqualTo []) && {(_curASLNow distance _netBreachASL) < 7.0};
        _netHit = ["CHECK_HIT", [_drone, _prevASL, _curASLNow, _warhead, _forceTearNow]] call MDU_fnc_aiCheckDroneNet;
    };
    _prevASL = _curASLNow;
    if (_netHit) then {
        sleep 0.10;
    } else {
    private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

    // Immediate frame-0 interrupt when commander issues a new Swarm Command order!
    private _ordGen = _drone getVariable ["mdu_ai_orderGen", 0];
    if (_ordGen != _seenOrdGen) then {
        _seenOrdGen = _ordGen;
        _target = objNull;
        _netGapASL = [];
        _netBreachASL = [];
        _overshootUntil = -1;
        _losLostAt = -1;
        _staggerUntil = -1;
        _committing = !_isStalker;
        _drone setVariable ["mdu_fpv_committing", false, false];
        _drone setVariable ["mdu_fpv_target", objNull, false];
    };

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 22 * _orbitDir) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _cruiseAlt];
        _drone flyInHeight _cruiseAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        [_drone, _side, 165] call MDU_fnc_aiAlertGround;
        if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
            _target = objNull;
            _netGapASL = [];
            _netBreachASL = [];
            _drone setVariable ["mdu_fpv_committing", false, false];
            _drone setVariable ["mdu_fpv_target", objNull, false];
        } else {
            if (!isNull _forceTgt && {_forceTgt isNotEqualTo _target}) then {
                _target = _forceTgt;
                _committing = true;
                _netGapASL = [];
                _netBreachASL = [];
                _drone setVariable ["mdu_fpv_target", _target, false];
            } else {
                private _effDetect = if (_searchCap > 0) then {_detectRange min _searchCap} else {_detectRange};
                private _outOfAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > (_searchCap * 1.25)};
                if (isNull _target || {!alive _target} || {_outOfAnchor} || {(_drone distance _target) > (_effDetect * 1.6)}) then {
                    _target = [_drone, _side, _effDetect, _targetFilter, false] call MDU_fnc_aiFindTarget;
                    _stalkStart = -1;
                    _losLostAt = -1;
                    _lastKnownASL = [];
                    _overshootUntil = -1;
                    _staggerUntil = -1;
                    _netGapASL = [];
                    _netBreachASL = [];
                    _committing = !_isStalker;
                    _drone setVariable ["mdu_fpv_committing", false, false];
                    _drone setVariable ["mdu_fpv_target", _target, false];
                };
            };
        };

        if (isNull _target) then {
            private _orbSpd = if (_transitOnly) then {28} else {if (_curRad <= 30) then {10} else {19}};
            _orbitAng = (_orbitAng + (if (_curRad <= 30) then {1.4} else {2.0}) * _orbitDir) mod 360;
            private _orbPos = if (_transitOnly) then {
                [_curCenter select 0, _curCenter select 1, 0]
            } else {
                [
                    (_curCenter select 0) + (sin _orbitAng) * (_curRad * 0.70),
                    (_curCenter select 1) + (cos _orbitAng) * (_curRad * 0.70),
                    0
                ]
            };
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _cruiseAlt], _orbSpd, 0.20, true] call MDU_fnc_aiSteerTo;
            sleep 0.10;
        } else {
            private _now = diag_tickTime;
            private _dASL = getPosASL _drone;
            private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.1];
            private _dist = _dASL distance _tASL;

            // Refresh local swarm target claim so teammates spread across the squad
            _target setVariable ["mdu_ai_claimedBy", [_drone, time], false];

            // Robust LOS check: smoke, tall grass, bushes & vehicle windows NEVER paralyze drones!
            // Only solid buildings / terrain genuinely occlude target visibility.
            private _eyeFrom = _dASL vectorAdd [0, 0, -0.45];
            private _vis = [_drone, "VIEW", _target] checkVisibility [_eyeFrom, _tASL];
            private _inSolidBuilding = false;
            private _hasLos = (_vis > 0.05) || {_dist < 28} || {
                !terrainIntersectASL [_eyeFrom, _tASL] &&
                {!(lineIntersects [_eyeFrom, _tASL, _drone, _target])}
            };
            if (!_hasLos) then {
                // Verify whether the occluder is actually a solid building/house (vs smoke/foliage/tree)
                private _bHits = lineIntersectsSurfaces [_eyeFrom, _tASL, _drone, _target, true, 1, "GEOM", "VIEW"];
                if !(_bHits isEqualTo []) then {
                    private _hObj = (_bHits select 0) select 2;
                    if (!isNull _hObj && {(_hObj isKindOf "House") || {_hObj isKindOf "Building"}}) then {
                        _inSolidBuilding = true;
                    } else {
                        // Tree/bush/smoke/fence — keep pressing attack!
                        _hasLos = true;
                    };
                } else {
                    // Pure smoke cloud with zero solid geometry hit -> press right through!
                    _hasLos = true;
                };
            };

            if (_hasLos) then {
                _lastKnownASL = +_tASL;
                _losLostAt = -1;
            } else {
                if (_losLostAt < 0) then {
                    _losLostAt = _now;
                    if (_lastKnownASL isEqualTo []) then {_lastKnownASL = +_tASL;};
                };
            };

            // ================================================================
            // 1. OVERSHOOT & WIDE CLIMB-OUT RE-ATTACK PHASE
            // ================================================================
            if (_now < _overshootUntil && {!(_overshootGoalASL isEqualTo [])}) then {
                _drone setVariable ["mdu_fpv_committing", false, false];
                [_drone, _overshootGoalASL, 24, 0.16, true] call MDU_fnc_aiSteerTo;
                sleep 0.10;
            } else {
                // ============================================================
                // 2. TARGET GENUINELY HIDING INSIDE SOLID BUILDING:
                //    - STALKER: patient 18-32s perimeter loiter waiting for exposure
                //    - BLITZ:   building breach — after 2.0-3.5s slams into exterior wall/roof!
                // ============================================================
                if (!_hasLos && {_inSolidBuilding} && {_losLostAt > 0} && {!(_lastKnownASL isEqualTo [])}) then {
                    if (!_isStalker) then {
                        if ((_now - _losLostAt) < _breachDelay) then {
                            _drone setVariable ["mdu_fpv_committing", false, false];
                            private _angPos = _lastKnownASL vectorAdd [(sin _orbitAng) * 28, (cos _orbitAng) * 28, 16];
                            [_drone, _angPos, 20, 0.18, true] call MDU_fnc_aiSteerTo;
                            sleep 0.10;
                        } else {
                            private _wallHits = lineIntersectsSurfaces [_eyeFrom, _lastKnownASL, _drone, _target, true, 1, "GEOM", "VIEW"];
                            private _impactASL = if !(_wallHits isEqualTo []) then {
                                (_wallHits select 0) select 0
                            } else {
                                _lastKnownASL
                            };
                            private _impDist = _dASL distance _impactASL;
                            _drone setVariable ["mdu_fpv_committing", true, false];

                            if (_impDist <= 4.5) then {
                                if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                                    [_drone, _warhead] call _detonate;
                                } else {
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    _losLostAt = -1;
                                    _target = objNull;
                                };
                                sleep 0.20;
                            } else {
                                private _bAvoid = (_impDist > 22);
                                [_drone, _impactASL, (_maxAttackSpeed min 36), if (_impDist < 18) then {0.42} else {0.32}, _bAvoid] call MDU_fnc_aiSteerTo;
                                sleep (if (_impDist < 18) then {0.03} else {0.05});
                            };
                        };
                    } else {
                        _drone setVariable ["mdu_fpv_committing", false, false];
                        if ((_now - _losLostAt) >= _loiterLimit) then {
                            _target = objNull;
                            _losLostAt = -1;
                            _lastKnownASL = [];
                            sleep 0.15;
                        } else {
                            _orbitAng = (_orbitAng + 1.65 * _orbitDir) mod 360;
                            private _loitRad = 22 + (6 * sin (_now * 32));
                            private _loitPos = [
                                (_lastKnownASL select 0) + (sin _orbitAng) * _loitRad,
                                (_lastKnownASL select 1) + (cos _orbitAng) * _loitRad,
                                0
                            ];
                            private _lgASL = (getTerrainHeightASL _loitPos) max (_lastKnownASL select 2);
                            private _loitAlt = _lgASL + 11 + (5 * (0.5 + 0.5 * cos (_now * 24)));
                            [_drone, [_loitPos select 0, _loitPos select 1, _loitAlt], 12, 0.15, true] call MDU_fnc_aiSteerTo;
                            if (random 1 < 0.008) then {_orbitDir = -_orbitDir;};
                            sleep 0.10;
                        };
                    };
                } else {
                    // ========================================================
                    // 3. STALKER WIDE ROTOR-PHYSICS ORBIT, PEEK-HOVER & FEINTS
                    // ========================================================
                    if (_isStalker && {!_committing}) then {
                        if (_stalkStart < 0) then {
                            _stalkStart = _now;
                            _nextFeint = _now + 3.5 + (random 3.5);
                            _nextPeek  = _now + 2.5 + (random 3.0);
                        };

                        private _tgtRunning = (abs (speed _target)) > 11.5;
                        if ((_now - _stalkStart) >= _stalkLimit || {_tgtRunning && {(_now - _stalkStart) > 6.5}} || {_dist < 16}) then {
                            _committing = true;
                        } else {
                            if (_now >= _nextFeint && {_feintUntil < _now} && {_peekUntil < _now} && {_dist > 35}) then {
                                _feintUntil = _now + 3.0;
                                _nextFeint = _now + 7.5 + (random 4.0);
                                private _toTgt = vectorNormalized (_tASL vectorDiff _dASL);
                                private _sideV = [-(_toTgt select 1), _toTgt select 0, 0] vectorMultiply (13 * _orbitDir);
                                private _passFar = (_tASL vectorAdd (_toTgt vectorMultiply 58)) vectorAdd _sideV;
                                private _passG = (getTerrainHeightASL _passFar) max (_tASL select 2);
                                _feintGoalASL = [_passFar select 0, _passFar select 1, _passG + 11];
                            };

                            if (_now >= _nextPeek && {_peekUntil < _now} && {_feintUntil < _now} && {_dist > 26} && {_dist < 110}) then {
                                _peekUntil = _now + 2.2;
                                _nextPeek = _now + 7.5 + (random 4.5);
                                private _pG = (getTerrainHeightASL _dASL) max (_tASL select 2);
                                _peekGoalASL = [_dASL select 0, _dASL select 1, _pG + 13];
                            };

                            if (_now < _feintUntil && {!(_feintGoalASL isEqualTo [])}) then {
                                [_drone, _feintGoalASL, 26, 0.18, true] call MDU_fnc_aiSteerTo;
                            } else {
                                if (_now < _peekUntil && {!(_peekGoalASL isEqualTo [])}) then {
                                    [_drone, _peekGoalASL, 8, 0.15, true] call MDU_fnc_aiSteerTo;
                                } else {
                                    _orbitAng = (_orbitAng + 1.85 * _orbitDir) mod 360;
                                    private _stalkRad = 72 + (12 * sin (_now * 28));
                                    private _stalkGoal = [
                                        (_tASL select 0) + (sin _orbitAng) * _stalkRad,
                                        (_tASL select 1) + (cos _orbitAng) * _stalkRad,
                                        0
                                    ];
                                    private _gASL = getTerrainHeightASL _stalkGoal;
                                    private _orbAlt = (_gASL max (_tASL select 2)) + 23;
                                    [_drone, [_stalkGoal select 0, _stalkGoal select 1, _orbAlt], 18, 0.16, true] call MDU_fnc_aiSteerTo;
                                };
                            };
                        };
                        sleep 0.10;
                    } else {
                        // ====================================================
                        // 4. STAGGERED SWARM DIVE CHECK (prevents mid-air chain detonation!)
                        // ====================================================
                        if (_dist > 36 && {_now >= _staggerUntil}) then {
                            private _lastDiveT = _target getVariable ["mdu_ai_swarmLastDive", -999];
                            private _lastDiveU = _target getVariable ["mdu_ai_swarmDiveUnit", objNull];
                            private _allyDiving = (
                                (!isNull _lastDiveU && {alive _lastDiveU} && {_lastDiveU != _drone} && {(time - _lastDiveT) < 3.0}) ||
                                {(allUnitsUAV findIf {
                                    !isNull _x &&
                                    {alive _x} &&
                                    {_x != _drone} &&
                                    {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} &&
                                    {_x getVariable ["mdu_fpv_committing", false]} &&
                                    {(_x getVariable ["mdu_fpv_target", objNull]) isEqualTo _target} &&
                                    {(_x distance _target) < 42}
                                }) >= 0}
                            );
                            if (_allyDiving) then {
                                _staggerUntil = _now + 2.4 + (random 1.6);
                            };
                        };

                        if (_now < _staggerUntil) then {
                            _drone setVariable ["mdu_fpv_committing", false, false];
                            _orbitAng = (_orbitAng + 2.0 * _orbitDir) mod 360;
                            private _holdPos = [
                                (_tASL select 0) + (sin _orbitAng) * 60,
                                (_tASL select 1) + (cos _orbitAng) * 60,
                                0
                            ];
                            private _hgASL = (getTerrainHeightASL _holdPos) max (_tASL select 2);
                            [_drone, [_holdPos select 0, _holdPos select 1, _hgASL + 28], 19, 0.18, true] call MDU_fnc_aiSteerTo;
                            sleep 0.10;
                        } else {
                            // ================================================
                            // 5. AGGRESSIVE TERMINAL INTERCEPT / HIGH-SPEED DIVE!
                            // ================================================
                            _drone setVariable ["mdu_fpv_committing", true, false];
                            _target setVariable ["mdu_ai_swarmLastDive", time, false];
                            _target setVariable ["mdu_ai_swarmDiveUnit", _drone, false];
                            private _detDist = if (_target isKindOf "CAManBase") then {3.8} else {5.5};

                            if (_dist <= _detDist) then {
                                if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                                    [_drone, _warhead] call _detonate;
                                } else {
                                    _committing = false;
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    _stalkStart = _now;
                                    _overshootUntil = _now + 2.8;
                                    _overshootGoalASL = _dASL vectorAdd [0, 0, 26];
                                };
                                sleep 0.20;
                            } else {
                                // Only overshoot on a genuine sharp last-second >75 deg side-juke (never false-trigger on glide-slope!)
                                private _curVel = velocity _drone;
                                private _curSpd = vectorMagnitude _curVel;
                                private _toTgtUnit = vectorNormalized (_tASL vectorDiff _dASL);
                                private _velDot = if (_curSpd > 2) then {(vectorNormalized _curVel) vectorDotProduct _toTgtUnit} else {1};

                                if (_dist < 13 && {_dist > (_detDist + 1.5)} && {_curSpd > 14.5} && {_velDot < 0.25}) then {
                                    _overshootUntil = _now + 3.0;
                                    private _fwd = vectorNormalized [_curVel select 0, _curVel select 1, 0];
                                    if (vectorMagnitude _fwd < 0.1) then {_fwd = [_toTgtUnit select 0, _toTgtUnit select 1, 0];};
                                    private _sideArc = [-(_fwd select 1), _fwd select 0, 0] vectorMultiply (24 * _orbitDir);
                                    private _climbXY = (_dASL vectorAdd (_fwd vectorMultiply 46)) vectorAdd _sideArc;
                                    private _cG = (getTerrainHeightASL _climbXY) max (_tASL select 2);
                                    _overshootGoalASL = [_climbXY select 0, _climbXY select 1, _cG + 24 + (random 6)];
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    [_drone, _overshootGoalASL, 24, 0.18, true] call MDU_fnc_aiSteerTo;
                                    sleep 0.10;
                                } else {
                                    // Smart Anti-Drone Net gap / torn-net navigation!
                                    if (_dist < 85 && {(_now - _netCheckAt) >= 0.55}) then {
                                        _netCheckAt = _now;
                                        (["FIND_GAP", [_drone, _target, _tASL]] call MDU_fnc_aiCheckDroneNet) params ["_blkByNet", "_blkNetObj", "_foundGap", "_hitNetASL"];
                                        if (_blkByNet) then {
                                            if !(_foundGap isEqualTo []) then {
                                                _netGapASL = _foundGap;
                                                _netBreachASL = [];
                                            } else {
                                                _netGapASL = [];
                                                _netBreachASL = if (!_isStalker) then {_hitNetASL} else {[]};
                                            };
                                        } else {
                                            _netGapASL = [];
                                            _netBreachASL = [];
                                        };
                                    };

                                    if !(_netGapASL isEqualTo []) then {
                                        // Thread low (~2.0m AGL) right through the open entrance or torn net gap!
                                        private _gapDist = _dASL distance _netGapASL;
                                        if (_gapDist < 3.5) then {
                                            _netGapASL = [];
                                            [_drone, _tASL, 22, 0.42, false] call MDU_fnc_aiSteerTo;
                                        } else {
                                            [_drone, _netGapASL, (18 min _maxAttackSpeed), 0.36, (_gapDist > 14)] call MDU_fnc_aiSteerTo;
                                        };
                                        sleep 0.05;
                                    } else {
                                        if !(_netBreachASL isEqualTo []) then {
                                            // 100% sealed net cage: BLITZ deliberately slams into the net canopy to tear a breach open for follow-up FPVs!
                                            [_drone, _netBreachASL, (_maxAttackSpeed min 32), 0.38, false] call MDU_fnc_aiSteerTo;
                                            sleep 0.04;
                                        } else {
                                            // Fast progressive dive speed: 28 m/s cruise approach -> up to 38-42 m/s terminal dive!
                                            private _diveSpd = if (_dist > 180) then {
                                                28
                                            } else {
                                                if (_dist < 18) then {
                                                    (_maxAttackSpeed min 32)
                                                } else {
                                                    private _ramp = 1 - (((_dist - 18) / 162) min 1);
                                                    28 + ((_maxAttackSpeed - 28) * _ramp)
                                                }
                                            };

                                            private _relayBoost = time < (_drone getVariable ["mdu_ai_relayBoostUntil", -999]);
                                            private _tLead = _tASL vectorAdd ((velocity _target) vectorMultiply ((_dist / (_diveSpd max 18)) min (if (_relayBoost) then {0.58} else {0.48})));
                                            // Unassisted FPVs without a Relay Drone have mild organic terminal wobble; Relay-linked FPVs fly razor-sharp!
                                            if (!_relayBoost && {_dist > 5} && {_dist < 40}) then {
                                                private _wob = 0.55;
                                                _tLead = _tLead vectorAdd [_wob * sin (_now * 190), _wob * cos (_now * 165), 0];
                                            };
                                            // Smooth glide-slope descending directly onto target by 24m out so nose aligns cleanly!
                                            private _glideOffset = if (_dist > 24) then {((_dist - 24) * 0.22) min 22} else {0};
                                            private _minZ = ((getTerrainHeightASL _tLead) + 0.85) max ((_tLead select 2) + _glideOffset);
                                            _tLead set [2, (_tLead select 2) max _minZ];

                                            private _avoidObs = (_dist > 18);
                                            [_drone, _tLead, _diveSpd, if (_dist < 22) then {0.44} else {0.34}, _avoidObs] call MDU_fnc_aiSteerTo;
                                            sleep (if (_dist < 20) then {0.03} else {0.05});
                                        };
                                    };
                                };
                            };
                        };
                    };
                };
            };
        };
    };
    };
};

if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    _drone setVariable ["mdu_fpv_committing", false, false];
    _drone setVariable ["mdu_ai_running", false, true];
};
