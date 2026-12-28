/*
 * Author: Maxwa
 * Dedicated Grenade / IED Dropper AI (works natively on Western Sahara Tura
 * O_Tura_UAV_02_IED_lxWS, Pelican, Darter, or any quadcopter!).
 *
 * Climbs to 40-55m, seeks stationary/covered targets, computes ballistic lead,
 * hovers briefly to stabilize overhead, and drops real explosive ordnance.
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

private _dropAlt = 44 + (random 12);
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

while {!(call _isStopped) && {!_switchedToScout}} do {
    // LOD check: sleep lightly if no players are near (protects server FPS)
    private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _nearPlayer = (_lodDist <= 0) || {(allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0};

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 18) mod 360;
        private _wp = [(_center select 0) + (sin _orbitAng) * _patrolRad, (_center select 1) + (cos _orbitAng) * _patrolRad, _dropAlt];
        _drone flyInHeight _dropAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        private _cooldown = missionNamespace getVariable ["mdu_ai_dropperCooldown", 7];

        // Out of grenades -> switch smoothly to high Scout/Spotter orbit!
        if (_payload <= 0) then {
            _switchedToScout = true;
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                format ["[MDU AI] Dropper %1 Winchester -> switching to SCOUT orbit", typeOf _drone] remoteExec ["systemChat", 0];
            };
            [_drone, _side, _center, _patrolRad, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
        } else {

        // Acquire or validate target
        if (isNull _target || {!alive _target} || {(_drone distance2D _target) > (_detectRange * 1.4)}) then {
            _target = [_drone, _side, _detectRange, _targetFilter, true] call MDU_fnc_aiFindTarget;
            _hoverStart = -1;
        };

        if (isNull _target || {(diag_tickTime - _lastDropTime) < _cooldown}) then {
            // Orbit smoothly while patrolling or reloading next grenade
            _orbitAng = (_orbitAng + 1.8) mod 360;
            private _orbPos = [
                (_center select 0) + (sin _orbitAng) * (_patrolRad * 0.75),
                (_center select 1) + (cos _orbitAng) * (_patrolRad * 0.75),
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _dropAlt], 14, 0.20, true] call MDU_fnc_aiSteerTo;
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

            if (_horizErr > 4.2 || {!_altOk}) then {
                _hoverStart = -1;
                [_drone, _aimASL, 17, 0.26, true] call MDU_fnc_aiSteerTo;
            } else {
                // Stabilize overhead for ~0.85s before dropping
                [_drone, _aimASL, 5, 0.35, false] call MDU_fnc_aiSteerTo;
                if (_hoverStart < 0) then {_hoverStart = diag_tickTime;};

                if ((diag_tickTime - _hoverStart) >= 0.85) then {
                    if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                        // Release grenade ordnance cleanly beneath the drone!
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
                    _lastDropTime = diag_tickTime;
                    _hoverStart = -1;
                    _dropAlt = 42 + (random 14);

                    if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                        format ["[MDU AI] Dropper released %1 (%2 left)", _dropAmmo, _payload] remoteExec ["systemChat", 0];
                    };
                };
            };
            sleep 0.08;
        };
        };
    };
};

if (!isNull _drone && {!_switchedToScout}) then {_drone setVariable ["mdu_ai_running", false, true];};
