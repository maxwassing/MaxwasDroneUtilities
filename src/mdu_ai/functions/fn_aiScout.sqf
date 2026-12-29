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

private _isFixedWing = _drone isKindOf "Plane";
private _scoutAlt = if (_isFixedWing) then {220 + (random 60)} else {95 + (random 40)};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _lastRelay = -999;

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
    private _nearPlayer = true;
    // Fixed-wing UAVs use native Arma flight model (doMove + flyInHeight)
    if (_isFixedWing) then {
        _orbitAng = (_orbitAng + 35 * _orbitDir) mod 360;
        private _wp = [
            (_center select 0) + (sin _orbitAng) * (_patrolRad max 320),
            (_center select 1) + (cos _orbitAng) * (_patrolRad max 320),
            _scoutAlt
        ];
        _drone flyInHeight _scoutAlt;
        (driver _drone) doMove _wp;
    } else {
        private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
        _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};
        if (!_nearPlayer) then {
            _orbitAng = (_orbitAng + 18 * _orbitDir) mod 360;
            private _wp = [(_center select 0) + (sin _orbitAng) * _patrolRad, (_center select 1) + (cos _orbitAng) * _patrolRad, _scoutAlt];
            _drone flyInHeight _scoutAlt;
            (driver _drone) doMove _wp;
        } else {
            _orbitAng = (_orbitAng + 1.4 * _orbitDir) mod 360;
            private _orbPos = [
                (_center select 0) + (sin _orbitAng) * _patrolRad,
                (_center select 1) + (cos _orbitAng) * _patrolRad,
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _scoutAlt], 12, 0.16, true] call MDU_fnc_aiSteerTo;
        };
    };

    // Periodically scan for hostiles & relay to friendly hunter-killer drones + operators
    if ((diag_tickTime - _lastRelay) >= 2.5) then {
        _lastRelay = diag_tickTime;
        private _spotted = [_drone, _side, _detectRange, _targetFilter, false] call MDU_fnc_aiFindTarget;
        if (!isNull _spotted) then {
            private _relayRad = missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800];
            private _now = time;

            // Relay to all friendly MDU AI drones within radius (synced across Server/HC)
            {
                if (
                    !isNull _x &&
                    {alive _x} &&
                    {_x != _drone} &&
                    {_x getVariable ["mdu_ai_running", false]} &&
                    {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} &&
                    {(_x distance2D _drone) <= _relayRad}
                ) then {
                    _x setVariable ["mdu_ai_relayedTarget", [_spotted, _now], true];
                };
            } forEach allUnitsUAV;

            // Relay to friendly AI UAV Operators (synced across Server/HC)
            {
                if (
                    !isNull _x &&
                    {alive _x} &&
                    {_x getVariable ["mdu_op_active", false]} &&
                    {(side group _x) isEqualTo _side} &&
                    {(_x distance2D _drone) <= _relayRad}
                ) then {
                    _x setVariable ["mdu_op_relayedTarget", [_spotted, _now], true];
                };
            } forEach allUnits;
        };
    };

    sleep (if (_isFixedWing) then {3.0} else {if (!_nearPlayer) then {2.0} else {0.15}});
};

if (!isNull _drone) then {_drone setVariable ["mdu_ai_running", false, true];};
