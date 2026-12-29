/*
 * Author: Maxwa
 * Armed Gun-Drone Skirmish AI ("SKIRMISH"):
 * Built for weaponized drones such as Western Sahara armed AP-5 Bustard (O_UAV_02_lxWS),
 * MQ-12 Falcon (O_T_UAV_03_F), and gun-mounted mod UAVs.
 *
 * Maintains tactical standoff (65-135m) at 24-42m altitude, strafes/flanks around targets,
 * aligns nose/turret toward enemies, and fires controlled bursts!
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 220, [0]],
    ["_detectRange", 420, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _grp = group driver _drone;
if (!isNull _grp) then {
    _grp setBehaviour "COMBAT";
    _grp setCombatMode "RED";
};

private _skirmishAlt = 26 + (random 14);
private _standoff = 75 + (random 45);
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _lastBurst = -999;
private _target = objNull;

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

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 20 * _orbitDir) mod 360;
        private _wp = [(_center select 0) + (sin _orbitAng) * _patrolRad, (_center select 1) + (cos _orbitAng) * _patrolRad, _skirmishAlt];
        _drone flyInHeight _skirmishAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        if (isNull _target || {!alive _target} || {(_drone distance _target) > (_detectRange * 1.4)}) then {
            _target = [_drone, _side, _detectRange, _targetFilter, false] call MDU_fnc_aiFindTarget;
        };

        if (isNull _target) then {
            _orbitAng = (_orbitAng + 1.8 * _orbitDir) mod 360;
            private _orbPos = [
                (_center select 0) + (sin _orbitAng) * (_patrolRad * 0.75),
                (_center select 1) + (cos _orbitAng) * (_patrolRad * 0.75),
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _skirmishAlt], 16, 0.20, true] call MDU_fnc_aiSteerTo;
            sleep 0.12;
        } else {
            // Strafe & flank orbit around target at tactical gun standoff distance
            _orbitAng = (_orbitAng + 2.6 * _orbitDir) mod 360;
            private _tASL = getPosASL _target;
            private _goalPos = [
                (_tASL select 0) + (sin _orbitAng) * _standoff,
                (_tASL select 1) + (cos _orbitAng) * _standoff,
                0
            ];
            private _gASL = (getTerrainHeightASL _goalPos) max (_tASL select 2);
            [_drone, [_goalPos select 0, _goalPos select 1, _gASL + _skirmishAlt], 15, 0.22, true] call MDU_fnc_aiSteerTo;

            // Continuously track target and pick proper firing method:
            //   - Turreted gun-drones (turret [0] has real weapon): orbit + accurate gunner doFire
            //   - Fixed/pilot-weapon gun-drones (e.g. Western Sahara Bustard, Falcon pylons):
            //     use brief nose-on gun-run approach + fireAtTarget burst!
            private _dist = (getPosASL _drone) distance _tASL;
            private _vis = [_drone, "FIRE", _target] checkVisibility [getPosASL _drone, _tASL vectorAdd [0, 0, 1.0]];
            private _gunner = gunner _drone;
            private _turretWpns = (_drone weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"];
            private _pilotWpns = (weapons _drone) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"];
            private _hasRealTurret = (!isNull _gunner) && {count _turretWpns > 0};

            if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_dist <= 300}) then {
                if (!isNull _grp) then {_grp reveal [_target, 4];};
                if (_hasRealTurret) then {
                    _gunner doWatch _target;
                    _gunner doTarget _target;
                    if (_vis > 0.15) then {
                        _gunner doFire _target;
                    };
                };
            };

            if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_vis > 0.12} && {_dist <= 320} && {(diag_tickTime - _lastBurst) >= 2.2}) then {
                _lastBurst = diag_tickTime;

                private _fireList = if (_hasRealTurret) then {_turretWpns} else {_pilotWpns + _turretWpns};
                if (count _fireList > 0) then {
                    private _wpn = _fireList select 0;
                    if (_hasRealTurret && {!isNull _gunner}) then {
                        _drone selectWeaponTurret [_wpn, [0]];
                        _gunner doWatch _target;
                        _gunner doTarget _target;
                        for "_s" from 1 to 5 do {
                            if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                            _drone action ["useWeapon", _drone, _gunner, 0];
                            _drone fireAtTarget [_target, _wpn];
                            if (_s < 5) then {sleep 0.08;};
                        };
                    } else {
                        private _drv = driver _drone;
                        if (!isNull _drv) then {
                            _drone selectWeapon _wpn;
                            _drv doWatch _target;
                            _drv doTarget _target;
                        };
                        // Brief nose alignment toward target without cancelling velocity
                        private _sv = velocity _drone;
                        _drone setDir (_drone getDir _target);
                        _drone setVelocity _sv;

                        for "_s" from 1 to 5 do {
                            if (call _isStopped || {isNull _target} || {!alive _target}) exitWith {};
                            if (!isNull _drv) then {
                                _drone action ["useWeapon", _drone, _drv, 0];
                            };
                            _drone fireAtTarget [_target, _wpn];
                            if (_s < 5) then {sleep 0.09;};
                        };
                    };
                };

                // Occasionally reverse strafe direction to stay unpredictable
                if (random 1 < 0.30) then {_orbitDir = -_orbitDir;};
            };
            sleep 0.12;
        };
    };
};

if (!isNull _drone) then {_drone setVariable ["mdu_ai_running", false, true];};
