/*
 * Author: Maxwa
 * High-Altitude Swarm Relay & Coordinator Drone AI ("RELAY"):
 *   - Orbits high (145-190m AGL, 240m fixed-wing) over the battle area as a high-value command node.
 *   - Marked with mdu_ai_isRelay = true (displays "RELAY" role on LPDA Scanner!).
 *   - Actively boosts linked friendly RF drones & AI UAV Operators within 1200m:
 *       * Grants mdu_ai_relayBoostUntil (1.45x spotting range & sharper strike/drop precision!)
 *       * Smartly distributes up to 6 spotted targets round-robin across the swarm so drones
 *         coordinate simultaneous multi-target strikes instead of clumping on one unit!
 *   - If players shoot down or jam the Relay Drone, linked drones automatically degrade back
 *     to their shorter local eyesight and lower independent precision!
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 280, [0]],
    ["_detectRange", 550, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _isFixedWing = (_drone isKindOf "Plane") || {(_drone isKindOf "Helicopter") && {(sizeOf (typeOf _drone)) >= 8}};
private _relayAlt = if (_drone isKindOf "Plane") then {265 + (random 55)} else {145 + (random 45)};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _lastCoord = -999;
private _coordRange = (missionNamespace getVariable ["mdu_ai_scoutAlertRange", 800]) max 1200;

_drone setVariable ["mdu_ai_isRelay", true, true];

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

    if (_isFixedWing) then {
        _orbitAng = (_orbitAng + 32 * _orbitDir) mod 360;
        private _wp = [
            (_curCenter select 0) + (sin _orbitAng) * (_curRad max 340),
            (_curCenter select 1) + (cos _orbitAng) * (_curRad max 340),
            _relayAlt
        ];
        _drone flyInHeight _relayAlt;
        (driver _drone) doMove _wp;
    } else {
        private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
        _nearPlayer = (_lodDist <= 0) || {_drone getVariable ["mdu_ai_alwaysActive", false]} || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= (_lodDist max 900)}}) >= 0};
        if (!_nearPlayer) then {
            _orbitAng = (_orbitAng + 16 * _orbitDir) mod 360;
            private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _relayAlt];
            _drone flyInHeight _relayAlt;
            (driver _drone) doMove _wp;
        } else {
            _orbitAng = (_orbitAng + 1.2 * _orbitDir) mod 360;
            private _orbPos = [
                (_curCenter select 0) + (sin _orbitAng) * _curRad,
                (_curCenter select 1) + (cos _orbitAng) * _curRad,
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _relayAlt], 14, 0.16, true] call MDU_fnc_aiSteerTo;
        };
    };

    // Every 2.0s: coordinate all friendly RF drones & UAV Operators within 1200m!
    if ((diag_tickTime - _lastCoord) >= 2.0) then {
        _lastCoord = diag_tickTime;
        [_drone, _side, 140] call MDU_fnc_aiAlertGround;

        private _boostUntil = time + 6.5;
        private _dPos = getPosASL _drone;
        private _scanR = (_detectRange * 1.45) max 650;

        // 1) Collect up to 6 distinct visible hostile targets (vehicles + infantry)
        private _spottedList = [];
        private _primary = [_drone, _side, _scanR, _targetFilter, false] call MDU_fnc_aiFindTarget;
        if (!isNull _primary) then {
            _spottedList pushBack _primary;
            [_drone, _side, _primary, _coordRange, (!_holdFire)] call MDU_fnc_aiShareIntel;
        };

        private _nearEnts = (ASLToAGL _dPos) nearEntities [["LandVehicle", "CAManBase"], _scanR min 850];
        {
            if (count _spottedList >= 6) exitWith {};
            if (!isNull _x && {alive _x} && {!(_x in _spottedList)} && {!(_x isKindOf "HeadlessClient_F")}) then {
                private _xSide = side group _x;
                if (_xSide isEqualTo sideUnknown || {_xSide isEqualTo civilian}) then {
                    _xSide = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
                };
                if ([_side, _xSide] call BIS_fnc_sideIsEnemy) then {
                    if (([_drone, "VIEW", _x] checkVisibility [_dPos vectorAdd [0, 0, -0.5], (getPosASL _x) vectorAdd [0, 0, 1.0]]) > 0.10) then {
                        _spottedList pushBack _x;
                    };
                };
            };
        } forEach _nearEnts;

        // 2) Boost linked friendly RF drones within 1200m & distribute distinct targets across the swarm!
        private _assignIdx = 0;
        {
            if (
                !isNull _x &&
                {alive _x} &&
                {_x != _drone} &&
                {_x getVariable ["mdu_ai_running", false]} &&
                {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} &&
                {!([_x] call MDU_fnc_isFiberOptic)} &&
                {(_x distance2D _drone) <= _coordRange}
            ) then {
                _x setVariable ["mdu_ai_relayBoostUntil", _boostUntil, true];
                if !(_spottedList isEqualTo []) then {
                    private _tPick = _spottedList select (_assignIdx mod (count _spottedList));
                    _assignIdx = _assignIdx + 1;
                    _x setVariable ["mdu_ai_relayedTarget", [_tPick, time], true];
                };
            };
        } forEach allUnitsUAV;

        // 3) Boost friendly AI UAV Operators within 1200m (extended activation reach!)
        {
            if (
                !isNull _x &&
                {alive _x} &&
                {_x getVariable ["mdu_op_active", false]} &&
                {(side group _x) isEqualTo _side} &&
                {(_x distance2D _drone) <= _coordRange}
            ) then {
                _x setVariable ["mdu_op_relayBoostUntil", _boostUntil, true];
                if !(_spottedList isEqualTo []) then {
                    _x setVariable ["mdu_op_relayedTarget", [_spottedList select 0, time], true];
                };
            };
        } forEach allUnits;
    };

    sleep (if (_isFixedWing) then {3.0} else {if (!_nearPlayer) then {2.0} else {0.15}});
};

if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
    _drone setVariable ["mdu_ai_isRelay", false, true];
    _drone setVariable ["mdu_ai_running", false, true];
};
