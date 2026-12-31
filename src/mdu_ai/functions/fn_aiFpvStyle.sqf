/*
 * Author: Maxwa
 * Realistic Multi-Style FPV / Kamikaze Drone AI:
 *   - "BLITZ"   : aggressive direct intercept, overshoot recovery, and BUILDING BREACH STRIKES
 *                 (if a target hides inside a building, BLITZ dives straight into the exterior wall/roof
 *                 near their position and detonates — progressively collapsing buildings with Crocus AT!)
 *   - "STALKER" : menacing rotor-physics orbit, low slow "peek-hovers", sweeping fly-by feints,
 *                 and 32-58s PATIENT COVER LOITERING outside buildings/forests waiting for exposure!
 *
 * Shared realistic FPV chasing behaviors:
 *   1) Overshoot & Climb-Out Re-Attack: sharp last-second jukes/cover cause realistic overshoot + wide climb-out
 *      instead of impossible millimeter snap-turns (giving shotgunners a fair shooting window!).
 *   2) Dynamic Speed Profile & Realistic 22-32 deg Glide-Slope Dive: calm cruise -> progressive terminal dive acceleration.
 *   3) Swarm Coordination: deconflicted target claims + staggered dive timing + 24m Boids anti-chain-reaction spacing.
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
private _cruiseAlt = if (_isStalker) then {26 + (random 10)} else {36 + (random 14)};
private _maxAttackSpeed = if (_isStalker) then {30} else {38};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
_drone setVariable ["mdu_ai_avoidBias", _orbitDir, false];

private _target = objNull;
private _stalkStart = -1;
private _stalkLimit = 22 + (random 14);
private _feintUntil = -1;
private _nextFeint = 0;
private _feintGoalASL = [];
private _peekUntil = -1;
private _nextPeek = 0;
private _peekGoalASL = [];
private _committing = false;

// Realistic chase state: overshoot climb-out, 32-58s cover loitering, and staggered swarm dives
private _overshootUntil = -1;
private _overshootGoalASL = [];
private _lastKnownASL = [];
private _losLostAt = -1;
private _loiterLimit = 32 + (random 26); // STALKER: 32-58 seconds loitering around buildings / forest cover!
private _breachDelay = 2.5 + (random 2.0); // BLITZ: 2.5-4.5s check before slamming straight into the building wall!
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

// Realistic FPV contact warhead: if diving into target and crashing on impact, detonate warhead!
_drone setVariable ["mdu_fpv_warhead", _warhead];
_drone addEventHandler ["Killed", {
    params ["_uav"];
    if (!local _uav) exitWith {};
    if (_uav getVariable ["mdu_jammed", false] || {_uav getVariable ["mdu_trainingSafe", false]} || {_uav getVariable ["mdu_fpv_detonated", false]}) exitWith {};
    if (_uav getVariable ["mdu_fpv_committing", false]) then {
        _uav setVariable ["mdu_fpv_detonated", true, true];
        private _p = getPosASL _uav;
        private _w = _uav getVariable ["mdu_fpv_warhead", "DemoCharge_Remote_Ammo"];
        private _boom = createVehicle [_w, ASLToAGL _p, [], 0, "CAN_COLLIDE"];
        _boom setPosASL _p;
        _boom setDamage 1;
    };
}];

private _isStopped = {
    isNull _drone ||
    {!alive _drone} ||
    {_drone getVariable ["mdu_ai_stop", false]} ||
    {_drone getVariable ["mdu_jammed", false]} ||
    {_drone getVariable ["mdu_hijacked", false]} ||
    {!isNull ((UAVControl _drone) param [0, objNull])}
};

while {!(call _isStopped)} do {
    if (!local _drone) exitWith {
        _drone setVariable ["mdu_ai_running", false, true];
        private _reArgs = _drone getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_drone, _reArgs select 0, _reArgs select 1] remoteExecCall ["MDU_fnc_startDroneAI", _drone];
        };
    };
    private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false]];

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 22 * _orbitDir) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _cruiseAlt];
        _drone flyInHeight _cruiseAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
            _target = objNull;
            _drone setVariable ["mdu_fpv_committing", false, false];
            _drone setVariable ["mdu_fpv_target", objNull, false];
        } else {
            if (!isNull _forceTgt && {_forceTgt isNotEqualTo _target}) then {
                _target = _forceTgt;
                _committing = true;
                _drone setVariable ["mdu_fpv_target", _target, false];
            } else {
                if (isNull _target || {!alive _target} || {(_drone distance _target) > (_detectRange * 1.6)}) then {
                    _target = [_drone, _side, _detectRange, _targetFilter, false] call MDU_fnc_aiFindTarget;
                    _stalkStart = -1;
                    _losLostAt = -1;
                    _lastKnownASL = [];
                    _overshootUntil = -1;
                    _staggerUntil = -1;
                    _committing = !_isStalker;
                    _drone setVariable ["mdu_fpv_committing", false, false];
                    _drone setVariable ["mdu_fpv_target", _target, false];
                };
            };
        };

        if (isNull _target) then {
            // Fast direct transit when inbound on STRIKE_HARD, calm tight hover if on-station & empty, else normal patrol orbit
            private _orbSpd = if (_transitOnly) then {26} else {if (_curRad <= 30) then {10} else {18}};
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
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _cruiseAlt], _orbSpd, 0.18, true] call MDU_fnc_aiSteerTo;
            sleep 0.10;
        } else {
            private _now = diag_tickTime;
            private _dASL = getPosASL _drone;
            private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.1];
            private _dist = _dASL distance _tASL;

            // Refresh local swarm target claim so teammates spread across the squad
            _target setVariable ["mdu_ai_claimedBy", [_drone, time], false];

            // Line-of-Sight check (detects target ducking into a building or dense forest!)
            private _vis = [_drone, "VIEW", _target] checkVisibility [_dASL, _tASL];
            private _hasLos = (_vis > 0.08) || {_dist < 9.5};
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
            // 1. OVERSHOOT & WIDE CLIMB-OUT RE-ATTACK PHASE (fair shotgun window!)
            // ================================================================
            if (_now < _overshootUntil && {!(_overshootGoalASL isEqualTo [])}) then {
                _drone setVariable ["mdu_fpv_committing", false, false];
                [_drone, _overshootGoalASL, 22, 0.15, true] call MDU_fnc_aiSteerTo;
                sleep 0.10;
            } else {
                // ============================================================
                // 2. TARGET OUT OF LOS (BUILDING / COVER):
                //    - STALKER: patient 32-58s menacing perimeter loiter waiting for exposure
                //    - BLITZ:   impatient BUILDING BREACH — after 2.5-4.5s slams straight into
                //               the wall/roof at lastKnownASL and detonates to blast/collapse cover!
                // ============================================================
                if (!_hasLos && {_losLostAt > 0} && {!(_lastKnownASL isEqualTo [])}) then {
                    if (!_isStalker) then {
                        // BLITZ: aggressive building / cover breach!
                        if ((_now - _losLostAt) < _breachDelay) then {
                            // Brief 2.5-4.5s angling climb to verify target stayed inside
                            _drone setVariable ["mdu_fpv_committing", false, false];
                            private _angPos = _lastKnownASL vectorAdd [(sin _orbitAng) * 28, (cos _orbitAng) * 28, 16];
                            [_drone, _angPos, 18, 0.16, true] call MDU_fnc_aiSteerTo;
                            sleep 0.10;
                        } else {
                            // Find the exact wall/window/roof impact surface between drone and hiding target
                            private _wallHits = lineIntersectsSurfaces [_dASL, _lastKnownASL, _drone, _target, true, 1, "GEOM", "VIEW"];
                            private _impactASL = if !(_wallHits isEqualTo []) then {
                                (_wallHits select 0) select 0
                            } else {
                                _lastKnownASL
                            };
                            private _impDist = _dASL distance _impactASL;
                            _drone setVariable ["mdu_fpv_committing", true, false];

                            if (_impDist <= 4.2) then {
                                if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                                    [_drone, _warhead] call _detonate;
                                } else {
                                    // Safe training drone pulls up instead of breaching
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    _losLostAt = -1;
                                    _target = objNull;
                                };
                                sleep 0.20;
                            } else {
                                // Dive straight into the wall/roof (disable obstacle hop inside 22m so it actually strikes the wall!)
                                private _bAvoid = (_impDist > 22);
                                [_drone, _impactASL, (_maxAttackSpeed min 34), if (_impDist < 18) then {0.42} else {0.30}, _bAvoid] call MDU_fnc_aiSteerTo;
                                sleep (if (_impDist < 18) then {0.03} else {0.05});
                            };
                        };
                    } else {
                        // STALKER: patient 32-58s menacing cover loitering around doors/windows/treeline
                        _drone setVariable ["mdu_fpv_committing", false, false];
                        if ((_now - _losLostAt) >= _loiterLimit) then {
                            // Target stayed hidden in building/woods for full 32-58s -> look for another exposed target!
                            _target = objNull;
                            _losLostAt = -1;
                            _lastKnownASL = [];
                            sleep 0.15;
                        } else {
                            _orbitAng = (_orbitAng + 1.55 * _orbitDir) mod 360;
                            private _loitRad = 20 + (6 * sin (_now * 32));
                            private _loitPos = [
                                (_lastKnownASL select 0) + (sin _orbitAng) * _loitRad,
                                (_lastKnownASL select 1) + (cos _orbitAng) * _loitRad,
                                0
                            ];
                            private _lgASL = (getTerrainHeightASL _loitPos) max (_lastKnownASL select 2);
                            private _loitAlt = _lgASL + 11 + (5 * (0.5 + 0.5 * cos (_now * 24)));
                            [_drone, [_loitPos select 0, _loitPos select 1, _loitAlt], 11, 0.14, true] call MDU_fnc_aiSteerTo;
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
                            _nextFeint = _now + 5.5 + (random 4.5);
                            _nextPeek  = _now + 3.0 + (random 3.5);
                        };

                        private _tgtRunning = (abs (speed _target)) > 11.5;
                        if ((_now - _stalkStart) >= _stalkLimit || {_tgtRunning && {(_now - _stalkStart) > 8.5}} || {_dist < 14}) then {
                            _committing = true;
                        } else {
                            // Sweeping 3.4s high-speed tangential fly-by feint pass
                            if (_now >= _nextFeint && {_feintUntil < _now} && {_peekUntil < _now} && {_dist > 35}) then {
                                _feintUntil = _now + 3.4;
                                _nextFeint = _now + 9.0 + (random 5.0);
                                private _toTgt = vectorNormalized (_tASL vectorDiff _dASL);
                                private _sideV = [-(_toTgt select 1), _toTgt select 0, 0] vectorMultiply (13 * _orbitDir);
                                private _passFar = (_tASL vectorAdd (_toTgt vectorMultiply 62)) vectorAdd _sideV;
                                private _passG = (getTerrainHeightASL _passFar) max (_tASL select 2);
                                _feintGoalASL = [_passFar select 0, _passFar select 1, _passG + 11];
                            };

                            // Occasional 2.4s low slow "peek-hover" (~7 m/s at 13m AGL) as if pilot checks behind cover
                            if (_now >= _nextPeek && {_peekUntil < _now} && {_feintUntil < _now} && {_dist > 26} && {_dist < 110}) then {
                                _peekUntil = _now + 2.4;
                                _nextPeek = _now + 8.5 + (random 5.5);
                                private _pG = (getTerrainHeightASL _dASL) max (_tASL select 2);
                                _peekGoalASL = [_dASL select 0, _dASL select 1, _pG + 13];
                            };

                            if (_now < _feintUntil && {!(_feintGoalASL isEqualTo [])}) then {
                                [_drone, _feintGoalASL, 24, 0.16, true] call MDU_fnc_aiSteerTo;
                            } else {
                                if (_now < _peekUntil && {!(_peekGoalASL isEqualTo [])}) then {
                                    [_drone, _peekGoalASL, 7, 0.14, true] call MDU_fnc_aiSteerTo;
                                } else {
                                    // Wide, smooth menacing stalking orbit (70-92m radius, 15-18 m/s)
                                    _orbitAng = (_orbitAng + 1.75 * _orbitDir) mod 360;
                                    private _stalkRad = 78 + (12 * sin (_now * 28));
                                    private _stalkGoal = [
                                        (_tASL select 0) + (sin _orbitAng) * _stalkRad,
                                        (_tASL select 1) + (cos _orbitAng) * _stalkRad,
                                        0
                                    ];
                                    private _gASL = getTerrainHeightASL _stalkGoal;
                                    private _orbAlt = (_gASL max (_tASL select 2)) + 24;
                                    [_drone, [_stalkGoal select 0, _stalkGoal select 1, _orbAlt], 16.5, 0.14, true] call MDU_fnc_aiSteerTo;
                                };
                            };
                        };
                        sleep 0.10;
                    } else {
                        // ====================================================
                        // 4. STAGGERED SWARM DIVE CHECK (don't collide mid-air or chain-detonate!)
                        // ====================================================
                        if (_dist > 34 && {_now >= _staggerUntil}) then {
                            private _lastDiveT = _target getVariable ["mdu_ai_swarmLastDive", -999];
                            private _lastDiveU = _target getVariable ["mdu_ai_swarmDiveUnit", objNull];
                            private _allyDiving = (
                                (!isNull _lastDiveU && {alive _lastDiveU} && {_lastDiveU != _drone} && {(time - _lastDiveT) < 3.6}) ||
                                {(allUnitsUAV findIf {
                                    !isNull _x &&
                                    {alive _x} &&
                                    {_x != _drone} &&
                                    {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} &&
                                    {_x getVariable ["mdu_fpv_committing", false]} &&
                                    {(_x getVariable ["mdu_fpv_target", objNull]) isEqualTo _target} &&
                                    {(_x distance _target) < 50}
                                }) >= 0}
                            );
                            if (_allyDiving) then {
                                _staggerUntil = _now + 3.0 + (random 2.0);
                            };
                        };

                        if (_now < _staggerUntil) then {
                            _drone setVariable ["mdu_fpv_committing", false, false];
                            _orbitAng = (_orbitAng + 2.0 * _orbitDir) mod 360;
                            private _holdPos = [
                                (_tASL select 0) + (sin _orbitAng) * 65,
                                (_tASL select 1) + (cos _orbitAng) * 65,
                                0
                            ];
                            private _hgASL = (getTerrainHeightASL _holdPos) max (_tASL select 2);
                            [_drone, [_holdPos select 0, _holdPos select 1, _hgASL + 30], 17, 0.16, true] call MDU_fnc_aiSteerTo;
                            sleep 0.10;
                        } else {
                            // ================================================
                            // 5. TERMINAL INTERCEPT / DYNAMIC SPEED DIVE!
                            // ================================================
                            _drone setVariable ["mdu_fpv_committing", true, false];
                            _target setVariable ["mdu_ai_swarmLastDive", time, false];
                            _target setVariable ["mdu_ai_swarmDiveUnit", _drone, false];
                            private _detDist = if (_target isKindOf "CAManBase") then {3.5} else {5.0};

                            if (_dist <= _detDist) then {
                                if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                                    [_drone, _warhead] call _detonate;
                                } else {
                                    // Safe training drone: pull up smoothly into climb-out without harming player
                                    _committing = false;
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    _stalkStart = _now;
                                    _overshootUntil = _now + 3.0;
                                    private _pullPos = _dASL vectorAdd [0, 0, 26];
                                    _overshootGoalASL = _pullPos;
                                };
                                sleep 0.20;
                            } else {
                                // Check for realistic high-speed OVERSHOOT (target juked sideways >56 deg off-nose at close range!)
                                private _curVel = velocity _drone;
                                private _curSpd = vectorMagnitude _curVel;
                                private _toTgtUnit = vectorNormalized (_tASL vectorDiff _dASL);
                                private _velDot = if (_curSpd > 2) then {(vectorNormalized _curVel) vectorDotProduct _toTgtUnit} else {1};

                                if (_dist < 17 && {_dist > (_detDist + 1.5)} && {_curSpd > 10.5} && {_velDot < 0.55}) then {
                                    // Missed the sharp juke -> overshoot past target, climb to 26-32m AGL, arc back around!
                                    _overshootUntil = _now + 3.6;
                                    private _fwd = vectorNormalized [_curVel select 0, _curVel select 1, 0];
                                    if (vectorMagnitude _fwd < 0.1) then {_fwd = [_toTgtUnit select 0, _toTgtUnit select 1, 0];};
                                    private _sideArc = [-(_fwd select 1), _fwd select 0, 0] vectorMultiply (26 * _orbitDir);
                                    private _climbXY = (_dASL vectorAdd (_fwd vectorMultiply 52)) vectorAdd _sideArc;
                                    private _cG = (getTerrainHeightASL _climbXY) max (_tASL select 2);
                                    _overshootGoalASL = [_climbXY select 0, _climbXY select 1, _cG + 26 + (random 6)];
                                    _drone setVariable ["mdu_fpv_committing", false, false];
                                    [_drone, _overshootGoalASL, 22, 0.16, true] call MDU_fnc_aiSteerTo;
                                    sleep 0.10;
                                } else {
                                    // Dynamic speed profile: calm approach >95m -> progressive terminal acceleration on a natural 22-32 deg glide slope!
                                    private _diveSpd = if (_dist > 95) then {
                                        20
                                    } else {
                                        if (_dist < 15) then {
                                            (_maxAttackSpeed min 26)
                                        } else {
                                            private _ramp = 1 - (((_dist - 15) / 80) min 1);
                                            20 + ((_maxAttackSpeed - 20) * _ramp)
                                        }
                                    };

                                    private _tLead = _tASL vectorAdd ((velocity _target) vectorMultiply ((_dist / (_diveSpd max 15)) min 0.58));
                                    // Natural 22-30 deg dive glide-slope above target until the final 14m impact sprint
                                    private _glideOffset = if (_dist > 14) then {((_dist - 14) * 0.36) min 28} else {0};
                                    private _minZ = ((getTerrainHeightASL _tLead) + 0.95) max ((_tLead select 2) + _glideOffset);
                                    _tLead set [2, (_tLead select 2) max _minZ];

                                    private _avoidObs = (_dist > 14);
                                    [_drone, _tLead, _diveSpd, if (_dist < 15) then {0.42} else {0.32}, _avoidObs] call MDU_fnc_aiSteerTo;
                                    sleep (if (_dist < 15) then {0.03} else {0.05});
                                };
                            };
                        };
                    };
                };
            };
        };
    };
};

if (!isNull _drone) then {
    _drone setVariable ["mdu_fpv_committing", false, false];
    _drone setVariable ["mdu_ai_running", false, true];
};
