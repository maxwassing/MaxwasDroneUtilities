/*
 * Author: Maxwa
 * High-altitude Scout / Spotter Drone AI (works on Darter, Falcon, Fixed-Wing UAVs, Crocus).
 * Orbits calmly at 95-150m, spots enemy targets via line-of-sight, and automatically
 * relays target coordinates to nearby friendly Blitz/Stalker/Dropper drones & UAV Operators!
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 240, [0]],
    ["_detectRange", 500, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _isFixedWing = (_drone isKindOf "Plane") || {(_drone isKindOf "Helicopter") && {(sizeOf (typeOf _drone)) >= 8}};
private _scoutAlt = if (_drone isKindOf "Plane") then {260 + (random 60)} else {95 + (random 40)};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _lastRelay = -999;

private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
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
    private _nearPlayer = true;
    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire"];
    // Fixed-wing UAVs use native Arma flight model (doMove + flyInHeight)
    if (_isFixedWing) then {
        _orbitAng = (_orbitAng + 35 * _orbitDir) mod 360;
        private _wp = [
            (_curCenter select 0) + (sin _orbitAng) * (_curRad max 320),
            (_curCenter select 1) + (cos _orbitAng) * (_curRad max 320),
            _scoutAlt
        ];
        _drone flyInHeight _scoutAlt;
        (driver _drone) doMove _wp;
    } else {
        private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
        _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};
        if (!_nearPlayer) then {
            _orbitAng = (_orbitAng + 18 * _orbitDir) mod 360;
            private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _scoutAlt];
            _drone flyInHeight _scoutAlt;
            (driver _drone) doMove _wp;
        } else {
            _orbitAng = (_orbitAng + 1.4 * _orbitDir) mod 360;
            private _orbPos = [
                (_curCenter select 0) + (sin _orbitAng) * _curRad,
                (_curCenter select 1) + (cos _orbitAng) * _curRad,
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _scoutAlt], 14, 0.18, true] call MDU_fnc_aiSteerTo;
        };
    };

    // Periodically scan for hostiles -> relay to MDU swarm, LAMBS squads/arty, AND friendly MDU AR Visors!
    if ((diag_tickTime - _lastRelay) >= 2.2) then {
        _lastRelay = diag_tickTime;
        [_drone, _side, 140] call MDU_fnc_aiAlertGround;
        private _relayRad = missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800];
        private _scanR = _detectRange * 1.15;
        private _spotted = [_drone, _side, _scanR, _targetFilter, false] call MDU_fnc_aiFindTarget;
        if (!isNull _spotted) then {
            [_drone, _side, _spotted, _relayRad, (!_holdFire)] call MDU_fnc_aiShareIntel;
        };
        // Also spot up to 2 extra hostiles (incl. enemy drones) in LOS so friendly Scouts illuminate full enemy squads in AR Visors!
        if ((missionNamespace getVariable ["mdu_ai_scoutArUplink", true]) && {!isNil "MDU_fnc_receiveSharedArTag"}) then {
            private _dPos = getPosASL _drone;
            private _nearH = ((ASLToAGL _dPos) nearEntities [["CAManBase", "LandVehicle", "Air"], _scanR min 650]);
            private _extraSent = 0;
            {
                if (_extraSent >= 2) exitWith {};
                if (!isNull _x && {alive _x} && {_x != _drone} && {_x != _spotted} && {!(_x isKindOf "HeadlessClient_F")}) then {
                    private _xSide = side group _x;
                    if (_xSide isEqualTo sideUnknown || {_xSide isEqualTo civilian}) then {
                        _xSide = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
                    };
                    if ([_side, _xSide] call BIS_fnc_sideIsEnemy) then {
                        if (([_drone, "VIEW", _x] checkVisibility [_dPos vectorAdd [0, 0, -0.4], (getPosASL _x) vectorAdd [0, 0, 1.0]]) > 0.12) then {
                            [_drone, _side, _x, _relayRad, false] call MDU_fnc_aiShareIntel;
                            _extraSent = _extraSent + 1;
                        };
                    };
                };
            } forEach _nearH;
        };
    };

    sleep (if (_isFixedWing) then {3.0} else {if (!_nearPlayer) then {2.0} else {0.15}});
};

if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {_drone setVariable ["mdu_ai_running", false, true];};
