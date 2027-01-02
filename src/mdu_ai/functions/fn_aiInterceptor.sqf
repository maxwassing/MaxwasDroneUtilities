/*
 * Author: Maxwa
 * High-Altitude Anti-Drone / Anti-Air Interceptor AI ("INTERCEPTOR"):
 * Patrols higher (80-135m AGL) with extended air-search range, specifically hunting
 * hostile drones, helicopters, and aircraft using true 3D velocity-lead interception!
 *
 * Automatically adapts to drone hardware:
 *   - Armed gun-drones (AP-5 Bustard, MQ-12 Falcon): pursues at 65-145m standoff with 3D lead bursts.
 *   - FPV / unarmed interceptors (Crocus, Darter): high-speed 3D lead ram-intercept with proximity airburst.
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 240, [0]],
    ["_detectRange", 550, [0]],
    ["_targetFilter", "AIR", [""]]
];

// Default "ALL" to "AIR" for interceptors so they focus on drones & aircraft right away
private _effFilter = if ((toUpper _targetFilter) in ["AIR", "DRONES"]) then {toUpper _targetFilter} else {"AIR"};
([_drone] call MDU_fnc_aiClassifyWeapons) params ["_intWpns", "_intAmmo"];
private _allWpns = _intWpns apply {_x select 0};
private _isArmed = (_intAmmo > 0) && {count _allWpns > 0};
private _patrolAlt = 85 + (random 45); // High altitude (85-130m AGL) for clear air-to-air LOS
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _lastBurst = -999;
private _target = objNull;

private _grp = group driver _drone;
if (!isNull _grp) then {
    _grp setBehaviour "COMBAT";
    _grp setCombatMode "RED";
};

private _detonateAir = {
    params ["_uav", "_tgt"];
    if (isNull _uav || {!alive _uav}) exitWith {};
    private _p = getPosASL _uav;
    private _boom = createVehicle ["DemoCharge_Remote_Ammo", ASLToAGL _p, [], 0, "CAN_COLLIDE"];
    _boom setPosASL _p;
    _boom setDamage 1;
    if (!isNull _tgt && {alive _tgt} && {(_p distance (getPosASL _tgt)) < 7.5}) then {
        if (!isNull _tgt && {alive _tgt}) then {
            if (local _tgt) then {
                [_tgt, 1] call MDU_fnc_damageEngineLocal;
            } else {
                [_tgt, 1] remoteExecCall ["MDU_fnc_damageEngineLocal", _tgt];
            };
            if (!isNull _tgt && {(unitIsUAV _tgt) || {[_tgt] call MDU_fnc_isDrone}}) then {
                _tgt setDamage 1;
            };
        };
    };
    _uav setDamage 1;
};

private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _drone getVariable ["mdu_ai_orderGen", 0];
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
    private _rawLod = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _lodDist = _rawLod max 900;
    private _nearActivity = (_rawLod <= 0) ||
        {_drone getVariable ["mdu_ai_alwaysActive", false]} ||
        {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0} ||
        {(allUnitsUAV findIf {alive _x && {_x != _drone} && {(_x distance2D _drone) <= _detectRange}}) >= 0};

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];
    private _ordGen = _drone getVariable ["mdu_ai_orderGen", 0];
    if (_ordGen != _seenOrdGen) then {
        _seenOrdGen = _ordGen;
        _target = objNull;
    };
    private _isEscort = ((toUpper (_drone getVariable ["mdu_ai_order", "GUARD"])) == "ESCORT");
    private _effAlt = if (_isEscort) then {55} else {_patrolAlt};

    if (!_nearActivity) then {
        _orbitAng = (_orbitAng + 18 * _orbitDir) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _effAlt];
        _drone flyInHeight _effAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        [_drone, _side, 145] call MDU_fnc_aiAlertGround;
        if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
            _target = objNull;
        } else {
            if (!isNull _forceTgt) then {
                _target = _forceTgt;
            } else {
                private _effDetect = if (_searchCap > 0) then {_detectRange min (_searchCap max 260)} else {_detectRange};
                private _outOfAnchor = (_searchCap > 0) && {!isNull _target} && {(_target distance2D _curCenter) > ((_searchCap max 260) * 1.25)};
                if (isNull _target || {!alive _target} || {_outOfAnchor} || {(_drone distance _target) > (_effDetect * 1.5)}) then {
                    _target = [_drone, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget;
                };
            };
        };

        if (isNull _target) then {
            // High-altitude CAP orbit (direct transit on STRIKE_HARD, calm overhead hover if empty!)
            private _orbSpd = if (_transitOnly) then {28} else {if (_curRad <= 30) then {12} else {22}};
            _orbitAng = (_orbitAng + (if (_isEscort) then {2.2} else {1.6}) * _orbitDir) mod 360;
            private _orbPos = if (_transitOnly) then {
                [_curCenter select 0, _curCenter select 1, 0]
            } else {
                [
                    (_curCenter select 0) + (sin _orbitAng) * (_curRad * 0.9),
                    (_curCenter select 1) + (cos _orbitAng) * (_curRad * 0.9),
                    0
                ]
            };
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _effAlt], _orbSpd, 0.22, true] call MDU_fnc_aiSteerTo;
            sleep 0.12;
        } else {
            private _dASL = getPosASL _drone;
            private _tASL = getPosASL _target;
            private _tVel = velocity _target;
            private _dist = _dASL distance _tASL;

            if (_isArmed) then {
                // Armed gun-drone air-to-air intercept: hold high-advantage pursuit 65-140m behind/beside target
                _orbitAng = (_orbitAng + 2.4 * _orbitDir) mod 360;
                private _leadGun = _tASL vectorAdd (_tVel vectorMultiply (((_dist / 320) min 0.85) max 0.05));
                private _standoff = 90;
                private _goalASL = [
                    (_leadGun select 0) + (sin _orbitAng) * _standoff,
                    (_leadGun select 1) + (cos _orbitAng) * _standoff,
                    ((_leadGun select 2) + 12) max ((getTerrainHeightASL _leadGun) + 32)
                ];
                [_drone, _goalASL, 24, 0.25, true] call MDU_fnc_aiSteerTo;

                private _vis = [_drone, "FIRE", _target] checkVisibility [_dASL, _tASL];
                private _gunner = gunner _drone;
                private _hasTurret = !isNull _gunner;
                if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_dist <= 350}) then {
                    if (!isNull _grp) then {_grp reveal [_target, 4];};
                    if (_hasTurret) then {
                        _gunner doWatch (ASLToAGL _leadGun);
                        _gunner doTarget _target;
                        if (_vis > 0.12) then {_gunner doFire _target;};
                    };
                };

                if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_vis > 0.15} && {_dist <= 320} && {(diag_tickTime - _lastBurst) >= 1.8}) then {
                    _lastBurst = diag_tickTime;
                    if (!_hasTurret) then {
                        private _sv = velocity _drone;
                        _drone setDir (_drone getDir (ASLToAGL _leadGun));
                        _drone setVelocity _sv;

                        private _wpn = _allWpns select 0;
                        for "_s" from 1 to 5 do {
                            if (call _isStopped) exitWith {};
                            if (!isNull _target && {alive _target}) then {
                                _drone fireAtTarget [_target, _wpn];
                            };
                            if (_s < 5) then {sleep 0.09;};
                        };
                    };
                };
                sleep 0.10;
            } else {
                // High-speed 3D velocity-lead ram-interceptor (Crocus / FPV air-to-air!)
                private _maxSpd = if (_dist < 18) then {26} else {36};
                private _closing = ((_maxSpd * 0.85) + ((vectorMagnitude _tVel) * 0.35)) max 20;
                private _tLead = ((_dist / _closing) min 1.5) max 0.04;
                private _interceptASL = _tASL vectorAdd (_tVel vectorMultiply _tLead);
                private _minSafeZ = (getTerrainHeightASL _interceptASL) + 4.0;
                _interceptASL set [2, (_interceptASL select 2) max _minSafeZ];

                private _proxDist = if (_target isKindOf "Air") then {6.5} else {3.5};
                if (_dist <= _proxDist) then {
                    if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                        [_drone, _target] call _detonateAir;
                    } else {
                        // Safe training interceptor breaks off cleanly overhead
                        [_drone, _tASL vectorAdd [0, 0, 28], 20, 0.25, true] call MDU_fnc_aiSteerTo;
                    };
                    sleep 0.20;
                } else {
                    private _avoidObs = (_dist > 20);
                    [_drone, _interceptASL, _maxSpd, if (_dist < 18) then {0.55} else {0.40}, _avoidObs] call MDU_fnc_aiSteerTo;
                    sleep (if (_dist < 18) then {0.03} else {0.05});
                };
            };
        };
    };
};

if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {_drone setVariable ["mdu_ai_running", false, true];};
