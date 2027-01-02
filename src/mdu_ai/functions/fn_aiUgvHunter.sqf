/*
 * Author: Maxwa
 * Ground UGV & Naval USV Autonomous AI ("UGV_HUNTER"):
 * Supports ALL LowTac ground UGVs & naval USVs:
 *   - Armed Combat UGVs: Stomper RCWS / Saif RCWS (smart dual-weapon switching: 40mm GMG vs
 *     vehicles/fortified infantry at 60-420m, 12.7mm HMG vs close threats, lone infantry & low drones!)
 *   - Unarmed Recon / Support UGVs: ED-1D Pelter (demining), ED-1E Roller (science probe),
 *     unarmed Stomper/Saif — NEVER tries to shoot soldiers with soil probes or demining disruptors!
 *     Follows Squad Leader cleanly in ESCORT and shares spotted targets to AR Visors & LAMBS.
 *   - Naval USVs: CUP Seafox USV (Ship) — strictly navigates water waypoints (surfaceIsWater == true!).
 */

params [
    ["_ugv", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 150, [0]],
    ["_detectRange", 320, [0]],
    ["_targetFilter", "ALL", [""]]
];

if (isNull _ugv || {!alive _ugv}) exitWith {};

private _isShip = _ugv isKindOf "Ship";
private _grp = group driver _ugv;
if (!isNull _grp) then {
    _grp setBehaviour "AWARE";
    _grp setCombatMode "YELLOW";
};

// Helper: find a valid terrain (for land UGV) or water (for naval USV) position near a desired point
private _findSafeNavPos = {
    params ["_basePos", "_rad", "_prefAng"];
    private _best = [];
    for "_k" from 0 to 7 do {
        private _a = (_prefAng + (_k * 45)) mod 360;
        private _cand = [
            (_basePos select 0) + (sin _a) * _rad,
            (_basePos select 1) + (cos _a) * _rad,
            0
        ];
        if ((surfaceIsWater _cand) isEqualTo _isShip) exitWith {
            _best = _cand;
        };
    };
    _best
};

private _myTok = _ugv getVariable ["mdu_ai_runToken", 0];
private _seenOrdGen = _ugv getVariable ["mdu_ai_orderGen", 0];
private _orbitAng = random 360;
private _lastRelay = -999;
private _lastMove = -999;

private _isStopped = {
    isNull _ugv ||
    {!alive _ugv} ||
    {(_ugv getVariable ["mdu_ai_runToken", 0]) != _myTok} ||
    {_ugv getVariable ["mdu_ai_stop", false]} ||
    {_ugv getVariable ["mdu_jammed", false]} ||
    {_ugv getVariable ["mdu_hijacked", false]} ||
    {private _uc = UAVControl _ugv; (!isNull (_uc param [0, objNull])) && {(_uc param [1, ""]) == "DRIVER"}}
};

private _handedOff = false;
while {!(call _isStopped)} do {
    if (!local _ugv) exitWith {
        _handedOff = true;
        private _reArgs = _ugv getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_ugv, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _ugv];
        };
    };

    private _now = diag_tickTime;
    ([_ugv, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];

    // Immediate frame-0 reaction to fresh Swarm Terminal orders
    private _ordGen = _ugv getVariable ["mdu_ai_orderGen", 0];
    if (_ordGen != _seenOrdGen) then {
        _seenOrdGen = _ordGen;
        _lastMove = -999;
    };

    // Real combat weapon classifier (cleanly excludes DeminingDisruptor, ProbingWeapon, Lasers, Horns!)
    ([_ugv] call MDU_fnc_aiClassifyWeapons) params ["_combatWpns", "_totalAmmo"];
    private _hasCombatWeapon = (_totalAmmo > 0) && {count _combatWpns > 0};
    private _ugvMode = toUpper (_ugv getVariable ["mdu_ai_ugvMode", "AUTO"]);
    private _effFilter = if (_ugvMode == "CAP") then {"AIR"} else {_targetFilter};
    private _orderNow = toUpper (_ugv getVariable ["mdu_ai_order", "GUARD"]);

    private _effDetect = if (_searchCap > 0) then {_detectRange min _searchCap} else {_detectRange};
    private _dazzled = time < (_ugv getVariable ["mdu_ai_dazzledUntil", -999]);
    private _tgt = if (_holdFire || {_transitOnly} || {_dazzled}) then {
        objNull
    } else {
        if (!isNull _forceTgt && {alive _forceTgt}) then {_forceTgt} else {[_ugv, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget}
    };

    // Share spotted hostiles to AR Visors, friendly swarms & LAMBS (makes unarmed ED-1D/E, Stomper & Seafox awesome scouts!)
    if ((_now - _lastRelay) >= 2.6) then {
        _lastRelay = _now;
        private _intelTgt = if (!isNull _tgt && {alive _tgt}) then {_tgt} else {[_ugv, _side, _effDetect, _effFilter, false] call MDU_fnc_aiFindTarget};
        if (!isNull _intelTgt) then {
            [_ugv, _side, _intelTgt, (missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800]), false] call MDU_fnc_aiShareIntel;
        };
    };

    if (!isNull _grp) then {
        _grp setCombatMode (if (_hasCombatWeapon && {!_holdFire} && {!_dazzled} && {!(_ugv getVariable ["mdu_trainingSafe", false])}) then {"RED"} else {"BLUE"});
    };

    private _drv = driver _ugv;
    private _gun = gunner _ugv;

    if (!isNull _tgt && {alive _tgt}) then {
        if (!isNull _grp) then {_grp reveal [_tgt, 4];};
        private _dist = _ugv distance2D _tgt;

        if (_hasCombatWeapon) then {
            // Armed Combat UGV (e.g. Stomper RCWS / Saif RCWS): standoff flanking + smart GMG vs HMG switching!
            private _standoff = if (_isShip) then {120} else {if (_tgt isKindOf "Air") then {140} else {75}};
            if (_dist > _standoff && {(_now - _lastMove) >= 2.5}) then {
                _lastMove = _now;
                private _flankDir = (_tgt getDir _ugv) + (selectRandom [-35, 35]);
                private _movePos = [getPosASL _tgt, _standoff, _flankDir] call _findSafeNavPos;
                if (!(_movePos isEqualTo []) && {!isNull _drv}) then {
                    _drv doMove _movePos;
                };
            } else {
                if (_dist <= _standoff && {!isNull _drv}) then {doStop _drv;};
            };

            if (!(_ugv getVariable ["mdu_trainingSafe", false])) then {
                // Smart dual-turret weapon selection:
                // - 40mm GMG vs vehicles, static weapons, or enemies at 60-420m
                // - 12.7mm HMG vs close threats (<60m), airborne drones/helis, or when GMG is empty
                private _loadedW = _combatWpns select {(_x select 3) > 0};
                private _wantGmg = (!(_tgt isKindOf "Air")) && {_dist >= 60} && {_dist <= 420} && {
                    (_tgt isKindOf "LandVehicle") || {_tgt isKindOf "StaticWeapon"} || {_dist >= 120}
                };
                private _pickIdx = if (_wantGmg) then {
                    _loadedW findIf {(_x select 2) == "GMG"}
                } else {
                    _loadedW findIf {(_x select 2) == "GUN"}
                };
                if (_pickIdx < 0) then {_pickIdx = 0;};
                private _chosen = _loadedW param [_pickIdx, []];

                if !(_chosen isEqualTo []) then {
                    _chosen params ["_wpn", "_wpnTp"];
                    private _fireU = if (!isNull _gun && {!(_wpnTp isEqualTo [-1])}) then {_gun} else {_drv};
                    if (!isNull _fireU && {alive _fireU}) then {
                        if (!(_wpnTp isEqualTo [-1])) then {
                            _ugv selectWeaponTurret [_wpn, _wpnTp];
                        } else {
                            _ugv selectWeapon _wpn;
                        };
                        _fireU doWatch _tgt;
                        _fireU doTarget _tgt;
                        _fireU doFire _tgt;
                    };
                };
            };
            sleep 2.2;
        } else {
            // Unarmed Support / Recon UGV (ED-1D Pelter, ED-1E Roller, unarmed Stomper, Seafox USV):
            // NEVER tries to doFire soil probes or demining disruptors!
            if (_orderNow == "ESCORT") then {
                // Stay close to squad leader (~20-32m) while feeding AR Visor intel!
                private _distAnchor = _ugv distance2D _curCenter;
                if (_distAnchor > 26 && {(_now - _lastMove) >= 2.2}) then {
                    _lastMove = _now;
                    private _escPos = [_curCenter, 18, (_curCenter getDir (getPosASL _ugv))] call _findSafeNavPos;
                    if (!(_escPos isEqualTo []) && {!isNull _drv}) then {_drv doMove _escPos;};
                };
            } else {
                // Safe recon standoff (~95m) from hostiles while spotting!
                private _safeDist = if (_isShip) then {140} else {95};
                if (_dist < (_safeDist - 25) && {(_now - _lastMove) >= 2.5}) then {
                    _lastMove = _now;
                    private _retPos = [getPosASL _tgt, _safeDist + 20, _tgt getDir _ugv] call _findSafeNavPos;
                    if (!(_retPos isEqualTo []) && {!isNull _drv}) then {_drv doMove _retPos;};
                } else {
                    if (_dist > (_safeDist + 50) && {(_now - _lastMove) >= 2.5}) then {
                        _lastMove = _now;
                        private _obsPos = [getPosASL _tgt, _safeDist, (_tgt getDir _ugv) + (selectRandom [-30, 30])] call _findSafeNavPos;
                        if (!(_obsPos isEqualTo []) && {!isNull _drv}) then {_drv doMove _obsPos;};
                    } else {
                        if (!isNull _drv) then {doStop _drv;};
                    };
                };
            };
            if (!isNull _gun && {alive _gun}) then {_gun doWatch _tgt;};
            sleep 2.4;
        };
    } else {
        if (!isNull _gun && {alive _gun}) then {_gun doWatch objNull;};
        if (_transitOnly) then {
            private _wp = [_curCenter select 0, _curCenter select 1, 0];
            if ((surfaceIsWater _wp) isEqualTo _isShip) then {
                if (!isNull _drv) then {_drv doMove _wp;};
            } else {
                private _altWp = [_curCenter, 35, _curCenter getDir (getPosASL _ugv)] call _findSafeNavPos;
                if (!(_altWp isEqualTo []) && {!isNull _drv}) then {_drv doMove _altWp;};
            };
            sleep 2.4;
        } else {
            if (_orderNow == "ESCORT") then {
                private _distA = _ugv distance2D _curCenter;
                if (_distA > 24 && {(_now - _lastMove) >= 2.2}) then {
                    _lastMove = _now;
                    private _escWp = [_curCenter, 16, _curCenter getDir (getPosASL _ugv)] call _findSafeNavPos;
                    if (!(_escWp isEqualTo []) && {!isNull _drv}) then {_drv doMove _escWp;};
                } else {
                    if (_distA <= 24 && {!isNull _drv}) then {doStop _drv;};
                };
                sleep 2.2;
            } else {
                if (_curRad <= 30 && {(_ugv distance2D _curCenter) <= 35}) then {
                    if (!isNull _drv) then {doStop _drv;};
                    sleep 3.0;
                } else {
                    _orbitAng = (_orbitAng + 45) mod 360;
                    private _wp = [_curCenter, (_curRad max 40), _orbitAng] call _findSafeNavPos;
                    if (!(_wp isEqualTo []) && {!isNull _drv}) then {
                        _drv doMove _wp;
                    };
                    sleep 3.0;
                };
            };
        };
    };
};

if (!isNull _ugv && {!_handedOff} && {(_ugv getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    _ugv setVariable ["mdu_ai_running", false, true];
};
