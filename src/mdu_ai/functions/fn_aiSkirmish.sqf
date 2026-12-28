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
    private _lodDist = missionNamespace getVariable ["mdu_ai_lodDistance", 650];
    private _nearPlayer = (allPlayers findIf {alive _x && {(_x distance2D _drone) <= _lodDist}}) >= 0;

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

            // Aim nose toward target and fire controlled tactical bursts when clear LOS
            private _dist = (getPosASL _drone) distance _tASL;
            private _vis = [_drone, "FIRE", _target] checkVisibility [getPosASL _drone, _tASL vectorAdd [0, 0, 1.0]];

            if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_vis > 0.20} && {_dist <= 240} && {(diag_tickTime - _lastBurst) >= 2.2}) then {
                _lastBurst = diag_tickTime;
                if (!isNull _grp) then {_grp reveal [_target, 4];};

                // Face target briefly for fixed-mount gun drones
                _drone setDir (_drone getDir _target);

                private _gunner = effectiveCommander _drone;
                if (!isNull _gunner) then {
                    _gunner doWatch _target;
                    _gunner doTarget _target;
                };

                // Fire valid 4-round weapon burst (works on Western Sahara Bustard, Falcon, & turret UAVs)
                private _allWpns = ((weapons _drone) + (_drone weaponsTurret [0])) - ["Laserdesignator_mounted", "CMFlareLauncher"];
                if (count _allWpns > 0) then {
                    private _wpn = _allWpns select 0;
                    for "_s" from 1 to 4 do {
                        if (call _isStopped) exitWith {};
                        if (!isNull _target && {alive _target}) then {
                            _drone fireAtTarget [_target, _wpn];
                        };
                        if (_s < 4) then {sleep 0.11;};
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
