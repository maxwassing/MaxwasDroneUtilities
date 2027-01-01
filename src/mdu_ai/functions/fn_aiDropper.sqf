/*
 * Author: Maxwa
 * Dedicated Grenade / IED Dropper AI (works natively on Western Sahara Tura
 * O_Tura_UAV_02_IED_lxWS / *_UAV_02_IED_lxWS, Pelican, Darter, or any quadcopter!).
 *
 * REAL PHYSICAL ORDNANCE SUPPORT:
 *   When the drone carries a real onboard bomb/grenade launcher (such as the Western Sahara
 *   Tura IED UAV's "Bomb_40mm_HE_lxWS" with 4 physical pylon bombs), this AI physically fires
 *   the drone's OWN weapon and genuinely consumes its real magazines (4 -> 3 -> 2 -> 1 -> 0)
 *   before switching cleanly to SCOUT orbit!
 *   For unarmed quadcopters (e.g. vanilla Darter), falls back to scripted grenade drops.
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

if (!isClass (configFile >> "CfgAmmo" >> _dropAmmo)) then {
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

private _usesRealWeapon = (_realDropWpn != "");
private _getRealAmmoLeft = {
    params ["_uav", "_wpn"];
    if (_wpn == "") exitWith {0};
    private _inTube = _uav ammo _wpn;
    private _compMags = (getArray (configFile >> "CfgWeapons" >> _wpn >> "magazines")) apply {toLower _x};
    private _magCnt = {(toLower _x) in _compMags} count (magazines _uav);
    (_inTube max 0) max _magCnt
};

private _dropAlt = 42 + (random 12);
private _orbitAng = random 360;
private _lastDropTime = -999;
private _hoverStart = -1;
private _target = objNull;
private _switchedToScout = false;

private _isStopped = {
    isNull _drone ||
    {!alive _drone} ||
    {_drone getVariable ["mdu_ai_stop", false]} ||
    {_drone getVariable ["mdu_jammed", false]} ||
    {_drone getVariable ["mdu_hijacked", false]} ||
    {!isNull ((UAVControl _drone) param [0, objNull])}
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

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false]];

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 18) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _dropAlt];
        _drone flyInHeight _dropAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        [_drone, _side, 200] call MDU_fnc_aiAlertGround;
        private _cooldown = missionNamespace getVariable ["mdu_ai_dropperCooldown", 7];
        private _ammoLeft = if (_usesRealWeapon) then {
            [_drone, _realDropWpn] call _getRealAmmoLeft
        } else {
            _payload
        };

        // Out of real pylon bombs or scripted grenades -> switch smoothly to high Scout/Spotter orbit!
        if (_ammoLeft <= 0) then {
            _switchedToScout = true;
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU AI] Dropper %1 Winchester (0 bombs left) -> switching to SCOUT orbit", typeOf _drone]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
            [_drone, _side, _curCenter, _curRad, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
        } else {
            // Acquire or validate target (respects HOLD_FIRE, STRIKE_HARD transit gate, optical laser dazzle, and forceTarget!)
            if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
                _target = objNull;
                _hoverStart = -1;
            } else {
                if (!isNull _forceTgt) then {
                    _target = _forceTgt;
                } else {
                    if (isNull _target || {!alive _target} || {(_drone distance2D _target) > (_detectRange * 1.4)}) then {
                        _target = [_drone, _side, _detectRange, _targetFilter, true] call MDU_fnc_aiFindTarget;
                        _hoverStart = -1;
                    };
                };
            };

            if (isNull _target || {(diag_tickTime - _lastDropTime) < _cooldown}) then {
                // Direct fast transit on STRIKE_HARD, calm tight overhead hover if empty, else smooth patrol orbit
                private _orbSpd = if (_transitOnly) then {22} else {if (_curRad <= 30) then {9} else {14}};
                _orbitAng = (_orbitAng + 1.6) mod 360;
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
                // Compute ballistic lead point directly above target
                private _tASL = getPosASL _target;
                private _curAltOverTgt = ((getPosASL _drone) select 2) - (_tASL select 2);
                private _fallTime = sqrt (((2 * (_curAltOverTgt max 15)) / 9.81));
                private _leadOffset = (velocity _target) vectorMultiply (_fallTime * 0.65);
                private _aimASL = [_tASL select 0, _tASL select 1, (_tASL select 2) + _dropAlt] vectorAdd [_leadOffset select 0, _leadOffset select 1, 0];

                private _horizErr = (getPosASL _drone) distance2D _aimASL;
                private _altOk = (_curAltOverTgt >= 24) && {_curAltOverTgt <= 75};

                if (_horizErr > 6.0 || {!_altOk}) then {
                    _hoverStart = -1;
                    [_drone, _aimASL, 17, 0.26, true] call MDU_fnc_aiSteerTo;
                } else {
                    // Stabilize overhead for ~0.65s before dropping
                    [_drone, _aimASL, 4, 0.40, false] call MDU_fnc_aiSteerTo;
                    if (_hoverStart < 0) then {_hoverStart = diag_tickTime;};

                    if ((diag_tickTime - _hoverStart) >= 0.65) then {
                        if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                            if (_usesRealWeapon) then {
                                // Physically release 1 real pylon bomb from the drone's own weapon!
                                private _beforeMags = count (magazines _drone);
                                private _wModes = getArray (configFile >> "CfgWeapons" >> _realDropWpn >> "modes");
                                private _fireMode = _wModes param [0, "this"];
                                private _drv = driver _drone;
                                if (!isNull _drv) then {
                                    _drone selectWeapon _realDropWpn;
                                    _drone action ["useWeapon", _drone, _drv, 0];
                                    // Fallback if useWeapon index 0 didn't release
                                    if (count (magazines _drone) >= _beforeMags) then {
                                        _drv forceWeaponFire [_realDropWpn, _fireMode];
                                    };
                                };
                            } else {
                                // Fallback for unarmed quadcopters (e.g. vanilla Darter)
                                private _dropPosASL = (getPosASL _drone) vectorAdd [0, 0, -0.55];
                                private _proj = createVehicle [_dropAmmo, ASLToAGL _dropPosASL, [], 0, "CAN_COLLIDE"];
                                private _dv = velocity _drone;
                                _proj setPosASL _dropPosASL;
                                _proj setVelocity [
                                    (_dv select 0) * 0.30 + ((random 0.7) - 0.35),
                                    (_dv select 1) * 0.30 + ((random 0.7) - 0.35),
                                    -2.2
                                ];
                                playSound3D ["mdu_ai\sounds\mdu_grenade_drop.wav", _drone, false, _dropPosASL, 1.3, 1.0, 55];
                                _payload = _payload - 1;
                            };
                        };
                        _lastDropTime = diag_tickTime;
                        _hoverStart = -1;
                        _dropAlt = 40 + (random 14);
                        _drone setVariable ["mdu_dropper_drops", (_drone getVariable ["mdu_dropper_drops", 0]) + 1, true];

                        if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                            private _leftNow = if (_usesRealWeapon) then {[_drone, _realDropWpn] call _getRealAmmoLeft} else {_payload};
                            [format ["[MDU AI] Dropper released %1 (%2 left)", if (_usesRealWeapon) then {_realDropWpn} else {_dropAmmo}, _leftNow]] remoteExecCall ["MDU_fnc_debugChat", 0];
                        };
                    };
                };
                sleep 0.08;
            };
        };
    };
};

if (!isNull _drone && {!_switchedToScout} && {!_handedOff}) then {_drone setVariable ["mdu_ai_running", false, true];};
