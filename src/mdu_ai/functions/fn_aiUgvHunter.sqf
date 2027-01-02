/*
 * Author: Maxwa
 * Ground UGV Hunter AI (works on Stomper UGV_01, RCWS Stomper, ED-1D/E UGV_02, mod UGVs).
 * Patrols area, responds to Scout drone target relays, flanks hostile positions,
 * and engages with onboard turret if armed.
 */

params [
    ["_ugv", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 150, [0]],
    ["_detectRange", 320, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _grp = group driver _ugv;
if (!isNull _grp) then {
    _grp setBehaviour "AWARE";
    _grp setCombatMode "RED";
};

private _myTok = _ugv getVariable ["mdu_ai_runToken", 0];
private _orbitAng = random 360;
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
    ([_ugv, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false], ["_searchCap", 0]];
    private _effDetect = if (_searchCap > 0) then {_detectRange min _searchCap} else {_detectRange};
    private _tgt = if (_holdFire || {_transitOnly}) then {
        objNull
    } else {
        if (!isNull _forceTgt) then {_forceTgt} else {[_ugv, _side, _effDetect, _targetFilter, false] call MDU_fnc_aiFindTarget}
    };

    if (!isNull _tgt) then {
        if (!isNull _grp) then {
            _grp reveal [_tgt, 4];
        };
        private _dist = _ugv distance2D _tgt;
        // Armed UGV keeps standoff ~65m; unarmed UGV closes in to scout/harass
        private _ugvWpns = ((weapons _ugv) + (_ugv weaponsTurret [0])) - ["Laserdesignator_mounted", "CMFlareLauncher"];
        private _hasWeapon = (count _ugvWpns) > 0;
        private _standoff = if (_hasWeapon) then {65} else {25};

        if (_dist > _standoff) then {
            private _flankDir = (_tgt getDir _ugv) + (selectRandom [-35, 35]);
            private _movePos = _tgt getPos [_standoff, _flankDir];
            (driver _ugv) doMove _movePos;
        } else {
            doStop (driver _ugv);
        };

        if (_hasWeapon && {!isNull (gunner _ugv)}) then {
            (gunner _ugv) doTarget _tgt;
            (gunner _ugv) doFire _tgt;
        };
        sleep 3.0;
    } else {
        if (_transitOnly) then {
            private _wp = [_curCenter select 0, _curCenter select 1, 0];
            if (!surfaceIsWater _wp) then {(driver _ugv) doMove _wp;};
            sleep 3.0;
        } else {
            if (_curRad <= 30 && {(_ugv distance2D _curCenter) <= 35}) then {
                // Arrived at STRIKE_HARD coordinate with no target -> hold position!
                doStop (driver _ugv);
                sleep 4.0;
            } else {
                _orbitAng = (_orbitAng + 45) mod 360;
                private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, 0];
                if (!surfaceIsWater _wp) then {
                    (driver _ugv) doMove _wp;
                };
                sleep 3.5;
            };
        };
    };
};

if (!isNull _ugv && {!_handedOff} && {(_ugv getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {_ugv setVariable ["mdu_ai_running", false, true];};
