/*
 * Author: Maxwa
 * Dedicated Grenade / IED / Heavy 14 kg "Baba Yaga" Bunker-Buster Dropper AI.
 * Works natively on Western Sahara Tura (O_Tura_UAV_02_IED_lxWS), Pelican, Darter, Falcon, or any quadcopter!
 *
 * FEATURES:
 *   - Real physical pylon ordnance support for standard 40mm drops (Tura 4 -> 3 -> 2 -> 1 -> 0 -> SCOUT).
 *   - Heavy 14 kg Bunker-Buster payload ("MDU_BUNKER_14KG"): overrides light 40mm pylon mags on any quadcopter,
 *     visibly slings a heavy demolition satchel beneath the belly, cruises heavier/higher (11.5 m/s, 54-66m AGL),
 *     and drops a physical gravity-falling 14 kg satchel bomb (SatchelCharge_Remote_Ammo) with a deep falling
 *     whistle that detonates with full building-collapsing demolition force on roof or ground impact!
 *   - Building-Hunter roof bombing: tracks targets hiding inside Houses/Buildings and aims cleanly onto the
 *     roof directly above them to collapse bunkers & rooms.
 *   - Relay precision bonus: linked RELAY drones tighten drop scatter (+/-0.25m vs +/-1.6m unassisted).
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 160, [0]],
    ["_detectRange", 350, [0]],
    ["_payload", 3, [0]],
    ["_dropAmmo", "G_40mm_HE", [""]],
    ["_targetFilter", "ALL", [""]]
];

private _isBunkerBuster = (toUpper _dropAmmo == "MDU_BUNKER_14KG");
if (!_isBunkerBuster && {!isClass (configFile >> "CfgAmmo" >> _dropAmmo)}) then {
    _dropAmmo = "G_40mm_HE";
};

// Detect real onboard bomb/grenade dropper weapon (e.g. Western Sahara Tura "Bomb_40mm_HE_lxWS")
private _onboardWpns = ((weapons _drone) + (_drone weaponsTurret [0])) - [
    "Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"
];
private _realDropWpn = "";
{
    private _wl = toLower _x;
    if (_wl find "bomb" >= 0 || {_wl find "grenade" >= 0} || {_wl find "40mm" >= 0} || {_wl find "ied" >= 0} || {_wl find "drop" >= 0}) exitWith {
        _realDropWpn = _x;
    };
} forEach _onboardWpns;

// Heavy 14 kg Baba Yaga overrides light 40mm pylon ordnance (strips Tura 40mm mags cleanly so it carries ONLY its 14 kg slung charge!)
// Realistic default: 1x heavy 14 kg bomb (or 2x only if explicitly configured with payload == 2).
private _usesRealWeapon = (!_isBunkerBuster) && {_realDropWpn != ""};
if (_isBunkerBuster) then {
    _payload = if (_payload == 2) then {2} else {1};
    _drone setVariable ["mdu_ai_bunkerBuster", true, true];
    if (_realDropWpn != "") then {
        private _comp40 = (getArray (configFile >> "CfgWeapons" >> _realDropWpn >> "magazines")) apply {toLower _x};
        {
            if ((toLower _x) in _comp40) then {
                _drone removeMagazineGlobal _x;
                _drone removeMagazineTurret [_x, [0]];
                _drone removeMagazineTurret [_x, [-1]];
            };
        } forEach +(magazines _drone);
        _drone setAmmo [_realDropWpn, 0];
    };
} else {
    _drone setVariable ["mdu_ai_bunkerBuster", false, true];
};

private _getRealAmmoLeft = {
    params ["_uav", "_wpn"];
    if (_wpn == "") exitWith {0};
    private _inTube = _uav ammo _wpn;
    private _compMags = (getArray (configFile >> "CfgWeapons" >> _wpn >> "magazines")) apply {toLower _x};
    private _magCnt = {(toLower _x) in _compMags} count (magazines _uav);
    (_inTube max 0) max _magCnt
};

// Visually sling a heavy 14 kg olive-drab demolition charge pack rigidly beneath the Baba Yaga's belly!
// Uses ThingX prop Land_Ammobox_rounds_F with live simulation ON + disableCollisionWith so attachTo tracks flight 1:1!
private _carriedBomb = objNull;
if (_isBunkerBuster && {_payload > 0} && {isClass (configFile >> "CfgVehicles" >> "Land_Ammobox_rounds_F")}) then {
    private _oldCarried = _drone getVariable ["mdu_dropper_carriedBomb", objNull];
    if (!isNull _oldCarried) then {deleteVehicle _oldCarried;};
    _carriedBomb = createVehicle ["Land_Ammobox_rounds_F", getPosATL _drone, [], 0, "CAN_COLLIDE"];
    if (!isNull _carriedBomb) then {
        _carriedBomb allowDamage false;
        _carriedBomb disableCollisionWith _drone;
        private _isPelican = ((toLower (typeOf _drone)) find "uav_06" >= 0);
        _carriedBomb attachTo [_drone, if (_isPelican) then {[0, 0.0, -0.62]} else {[0, 0, -0.34]}];
        _drone setVariable ["mdu_dropper_carriedBomb", _carriedBomb, true];
        if !(_drone getVariable ["mdu_dropper_bombEhAdded", false]) then {
            _drone setVariable ["mdu_dropper_bombEhAdded", true, false];
            _drone addEventHandler ["Killed", {
                params ["_u"];
                private _b = _u getVariable ["mdu_dropper_carriedBomb", objNull];
                if (!isNull _b) then {deleteVehicle _b; _u setVariable ["mdu_dropper_carriedBomb", objNull, true];};
            }];
            _drone addEventHandler ["Deleted", {
                params ["_u"];
                private _b = _u getVariable ["mdu_dropper_carriedBomb", objNull];
                if (!isNull _b) then {deleteVehicle _b;};
            }];
        };
    };
};

private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _drone getVariable ["mdu_ai_orderGen", 0];
private _dropAlt = if (_isBunkerBuster) then {54 + (random 12)} else {42 + (random 12)};
private _cruiseSpd = if (_isBunkerBuster) then {11.5} else {17.0};
private _orbitAng = random 360;
private _lastDropTime = -999;
private _hoverStart = -1;
private _target = objNull;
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

    // LOD check: sleep lightly if no players are near (protects server FPS; mdu_ai_alwaysActive overrides for Zeus demos)
    private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

    // Immediate frame-0 interrupt when commander issues a fresh Terminal order (ESCORT / STRIKE_HARD / GUARD)!
    private _curOrdGen = _drone getVariable ["mdu_ai_orderGen", 0];
    if (_curOrdGen != _seenOrdGen) then {
        _seenOrdGen = _curOrdGen;
        _target = objNull;
        _hoverStart = -1;
    };

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 18) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _dropAlt];
        _drone flyInHeight _dropAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        [_drone, _side, if (_isBunkerBuster) then {240} else {200}] call MDU_fnc_aiAlertGround;
        private _cooldown = (missionNamespace getVariable ["mdu_ai_dropperCooldown", 7]) * (if (_isBunkerBuster) then {1.45} else {1.0});
        private _ammoLeft = if (_usesRealWeapon) then {
            [_drone, _realDropWpn] call _getRealAmmoLeft
        } else {
            _payload
        };

        // Out of real pylon bombs or heavy/scripted charges -> switch smoothly to high Scout/Spotter orbit!
        if (_ammoLeft <= 0) then {
            if (!isNull _carriedBomb) then {deleteVehicle _carriedBomb; _carriedBomb = objNull;};
            _switchedToScout = true;
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU AI] Dropper %1 Winchester (0 bombs left) -> switching to SCOUT orbit", typeOf _drone]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
            [_drone, _side, _curCenter, _curRad, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
        } else {
            // Acquire or validate target (Building-Hunter enabled! Respects HOLD_FIRE, STRIKE_HARD, optical dazzle & forceTarget)
            if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
                _target = objNull;
                _hoverStart = -1;
            } else {
                if (!isNull _forceTgt) then {
                    _target = _forceTgt;
                } else {
                    private _effSearch = if (_searchCap > 0) then {_detectRange min _searchCap} else {_detectRange};
                    private _tooFarAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > (_searchCap * 1.25)};
                    if (isNull _target || {!alive _target} || {_tooFarAnchor} || {(_drone distance2D _target) > (_effSearch * 1.45)}) then {
                        _target = [_drone, _side, _effSearch, _targetFilter, true, true] call MDU_fnc_aiFindTarget;
                        if (_searchCap > 0 && {!isNull _target} && {(_target distance2D _curCenter) > (_searchCap * 1.25)}) then {_target = objNull;};
                        _hoverStart = -1;
                    };
                };
            };

            if (isNull _target || {(diag_tickTime - _lastDropTime) < _cooldown}) then {
                private _orbSpd = if (_transitOnly) then {if (_isBunkerBuster) then {15} else {22}} else {if (_curRad <= 30) then {8} else {if (_isBunkerBuster) then {10} else {14}}};
                _orbitAng = (_orbitAng + 1.5) mod 360;
                private _orbPos = if (_transitOnly) then {
                    [_curCenter select 0, _curCenter select 1, 0]
                } else {
                    [
                        (_curCenter select 0) + (sin _orbitAng) * (_curRad * 0.75),
                        (_curCenter select 1) + (cos _orbitAng) * (_curRad * 0.75),
                        0
                    ]
                };
                private _gASL = getTerrainHeightASL _orbPos;
                [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _dropAlt], _orbSpd, 0.20, true] call MDU_fnc_aiSteerTo;
                sleep 0.12;
            } else {
                private _hasRelay = time < (_drone getVariable ["mdu_ai_relayBoostUntil", -999]);
                private _tASL = getPosASL _target;
                private _refZ = _tASL select 2;
                private _isRoofTarget = false;

                // Building-Hunter roof lock: if target is inside/under a House or Building, lock onto the roof directly above them!
                private _roofHits = lineIntersectsSurfaces [
                    _tASL vectorAdd [0, 0, 0.8],
                    _tASL vectorAdd [0, 0, 32],
                    _target, _drone, true, 1, "GEOM", "VIEW"
                ];
                if !(_roofHits isEqualTo []) then {
                    (_roofHits select 0) params ["_rPosASL", "", "_rObj"];
                    if (!isNull _rObj && {_rObj isKindOf "House" || {_rObj isKindOf "Building"}}) then {
                        _tASL = _rPosASL;
                        _refZ = _rPosASL select 2;
                        _isRoofTarget = true;
                    };
                };

                // Compute ballistic lead point directly above target (stationary roof needs zero horizontal velocity lead!)
                private _curAltOverTgt = ((getPosASL _drone) select 2) - _refZ;
                private _fallTime = sqrt ((2 * (_curAltOverTgt max 18)) / 9.81);
                private _leadScale = if (_isRoofTarget) then {0} else {if (_hasRelay) then {0.78} else {0.62}};
                private _leadOffset = (velocity _target) vectorMultiply (_fallTime * _leadScale);
                private _aimASL = [_tASL select 0, _tASL select 1, _refZ + _dropAlt] vectorAdd [_leadOffset select 0, _leadOffset select 1, 0];

                private _horizErr = (getPosASL _drone) distance2D _aimASL;
                private _minAlt = if (_isBunkerBuster) then {42} else {24};
                private _maxAlt = if (_isBunkerBuster) then {84} else {75};
                private _altOk = (_curAltOverTgt >= _minAlt) && {_curAltOverTgt <= _maxAlt};
                private _alignTol = if (_hasRelay) then {4.5} else {6.2};

                if (_horizErr > _alignTol || {!_altOk}) then {
                    _hoverStart = -1;
                    [_drone, _aimASL, _cruiseSpd, 0.25, true] call MDU_fnc_aiSteerTo;
                } else {
                    // Stabilize overhead (~0.65s light / ~0.90s heavy Baba Yaga) before dropping
                    private _stabNeed = if (_isBunkerBuster) then {0.90} else {0.65};
                    [_drone, _aimASL, 3.5, 0.42, false] call MDU_fnc_aiSteerTo;
                    if (_hoverStart < 0) then {_hoverStart = diag_tickTime;};

                    if ((diag_tickTime - _hoverStart) >= _stabNeed) then {
                        if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                            if (_isBunkerBuster) then {
                                // =====================================================================
                                // HEAVY 14 KG "BABA YAGA" BUNKER-BUSTER GRAVITY DROP & ROOF DETONATION!
                                // =====================================================================
                                private _dropPosASL = (getPosASL _drone) vectorAdd [0, 0, -0.65];
                                private _dv = velocity _drone;
                                private _scatter = if (_hasRelay) then {0.25} else {1.45};
                                private _initVel = [
                                    (_dv select 0) * 0.30 + ((random (2 * _scatter)) - _scatter),
                                    (_dv select 1) * 0.30 + ((random (2 * _scatter)) - _scatter),
                                    -1.8
                                ];
                                playSound3D ["mdu_ai\sounds\mdu_grenade_drop.wav", _drone, false, _dropPosASL, 2.5, 0.52, 165];

                                [_drone, _dropPosASL, _initVel, _isRoofTarget] spawn {
                                    params ["_srcDrone", "_startASL", "_vel", "_roofAim"];
                                    private _bomb = createVehicle ["SatchelCharge_Remote_Ammo", ASLToAGL _startASL, [], 0, "CAN_COLLIDE"];
                                    if (isNull _bomb) exitWith {};
                                    _bomb setPosASL _startASL;
                                    private _curASL = +_startASL;
                                    private _vx = _vel select 0;
                                    private _vy = _vel select 1;
                                    private _vz = _vel select 2;
                                    private _dt = 0.03;
                                    private _tEnd = diag_tickTime + 12.0;
                                    private _impactASL = [];

                                    while {!isNull _bomb && {diag_tickTime < _tEnd}} do {
                                        _vz = _vz - (9.81 * _dt);
                                        private _nextASL = [
                                            (_curASL select 0) + (_vx * _dt),
                                            (_curASL select 1) + (_vy * _dt),
                                            (_curASL select 2) + (_vz * _dt)
                                        ];

                                        private _hits = lineIntersectsSurfaces [_curASL, _nextASL, _srcDrone, _bomb, true, 1, "GEOM", "VIEW"];
                                        if !(_hits isEqualTo []) exitWith {
                                            _impactASL = ((_hits select 0) select 0) vectorAdd [0, 0, 0.12];
                                        };
                                        private _terrZ = getTerrainHeightASL _nextASL;
                                        if ((_nextASL select 2) <= (_terrZ + 0.18)) exitWith {
                                            _impactASL = [_nextASL select 0, _nextASL select 1, _terrZ + 0.18];
                                        };

                                        _curASL = _nextASL;
                                        _bomb setPosASL _curASL;
                                        uiSleep _dt;
                                    };

                                    if (!isNull _bomb) then {
                                        if !(_impactASL isEqualTo []) then {_bomb setPosASL _impactASL;};
                                        _bomb setDamage 1;
                                        if (!isNull _bomb) then {triggerAmmo _bomb;};
                                        if (!isNull _srcDrone) then {
                                            _srcDrone setVariable ["mdu_dropper_bunkerHits", (_srcDrone getVariable ["mdu_dropper_bunkerHits", 0]) + 1, true];
                                        };
                                    };
                                };

                                _payload = _payload - 1;
                                if (_payload <= 0 && {!isNull _carriedBomb}) then {
                                    deleteVehicle _carriedBomb;
                                    _carriedBomb = objNull;
                                };
                            } else {
                                if (_usesRealWeapon) then {
                                    // Physically release 1 real pylon bomb from the drone's own weapon!
                                    private _beforeMags = count (magazines _drone);
                                    private _wModes = getArray (configFile >> "CfgWeapons" >> _realDropWpn >> "modes");
                                    private _fireMode = _wModes param [0, "this"];
                                    private _drv = driver _drone;
                                    if (!isNull _drv) then {
                                        _drone selectWeapon _realDropWpn;
                                        _drone action ["useWeapon", _drone, _drv, 0];
                                        if (count (magazines _drone) >= _beforeMags) then {
                                            _drv forceWeaponFire [_realDropWpn, _fireMode];
                                        };
                                    };
                                } else {
                                    // Scripted 40mm / grenade drop for unarmed quadcopters (tight scatter under RELAY!)
                                    private _dropPosASL = (getPosASL _drone) vectorAdd [0, 0, -0.55];
                                    private _proj = createVehicle [_dropAmmo, ASLToAGL _dropPosASL, [], 0, "CAN_COLLIDE"];
                                    private _dv = velocity _drone;
                                    private _sc = if (_hasRelay) then {0.25} else {1.60};
                                    _proj setPosASL _dropPosASL;
                                    _proj setVelocity [
                                        (_dv select 0) * 0.30 + ((random (2 * _sc)) - _sc),
                                        (_dv select 1) * 0.30 + ((random (2 * _sc)) - _sc),
                                        -2.2
                                    ];
                                    playSound3D ["mdu_ai\sounds\mdu_grenade_drop.wav", _drone, false, _dropPosASL, 1.3, 1.0, 55];
                                    _payload = _payload - 1;
                                };
                            };
                        };

                        _lastDropTime = diag_tickTime;
                        _hoverStart = -1;
                        _dropAlt = if (_isBunkerBuster) then {54 + (random 12)} else {40 + (random 14)};
                        _drone setVariable ["mdu_dropper_drops", (_drone getVariable ["mdu_dropper_drops", 0]) + 1, true];

                        if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                            private _leftNow = if (_usesRealWeapon) then {[_drone, _realDropWpn] call _getRealAmmoLeft} else {_payload};
                            private _tag = if (_isBunkerBuster) then {"14kg BUNKER-BUSTER"} else {if (_usesRealWeapon) then {_realDropWpn} else {_dropAmmo}};
                            private _roofTag = if (_isRoofTarget) then {" [ROOF STRIKE]"} else {""};
                            [format ["[MDU AI] Dropper released %1%2 (%3 left)", _tag, _roofTag, _leftNow]] remoteExecCall ["MDU_fnc_debugChat", 0];
                        };
                    };
                };
                sleep 0.08;
            };
        };
    };
};

if (!isNull _carriedBomb) then {
    deleteVehicle _carriedBomb;
    if (!isNull _drone) then {_drone setVariable ["mdu_dropper_carriedBomb", objNull, true];};
};
if (!isNull _drone && {!_switchedToScout} && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    if (_payload <= 0) then {_drone setVariable ["mdu_ai_bunkerBuster", false, true];};
    _drone setVariable ["mdu_ai_running", false, true];
};
