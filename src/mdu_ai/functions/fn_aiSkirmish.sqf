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

private _skirmishAlt = 38 + (random 14);
private _standoff = 105 + (random 40);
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
            // Smooth helicopter-physics strafe & flank orbit around target at tactical gun standoff distance
            _orbitAng = (_orbitAng + 1.45 * _orbitDir) mod 360;
            private _tASL = getPosASL _target;
            private _dist = (getPosASL _drone) distance _tASL;
            private _vis = [_drone, "FIRE", _target] checkVisibility [getPosASL _drone, _tASL vectorAdd [0, 0, 1.0]];

            // Pick ONLY weapons that actually have remaining ammo (skips empty pylons like missiles_DAR!),
            // prioritizing rapid-fire guns/miniguns/cannons over missiles.
            private _nonCombat = ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"];
            private _allT0 = _drone weaponsTurret [0];
            private _allDrv = weapons _drone;
            private _gunner = gunner _drone;

            private _loadedT0 = (_allT0 - _nonCombat) select {(_drone ammo _x) > 0};
            private _loadedDrv = (_allDrv - _nonCombat) select {(_drone ammo _x) > 0};
            private _pickGunFirst = {
                params ["_list"];
                if (_list isEqualTo []) exitWith {""};
                private _gun = _list findIf {
                    private _l = toLower _x;
                    (_l find "minigun" >= 0) || {_l find "lmg" >= 0} || {_l find "hmg" >= 0} || {_l find "cannon" >= 0} || {_l find "gatling" >= 0} || {_l find "mg" >= 0}
                };
                if (_gun >= 0) then {_list select _gun} else {_list select 0}
            };

            private _wpnT0 = [_loadedT0] call _pickGunFirst;
            private _wpnDrv = [_loadedDrv] call _pickGunFirst;
            private _useTurret = (!isNull _gunner) && {_wpnT0 != ""};
            private _wpn = if (_useTurret) then {_wpnT0} else {_wpnDrv};

            // Determine whether we are executing an attack gun-run (nose aligned toward target) or wide flank orbit
            private _readyToBurst = (!(_drone getVariable ["mdu_trainingSafe", false])) && {_wpn != ""} && {_vis > 0.12} && {_dist <= 340} && {(diag_tickTime - _lastBurst) >= 2.6};
            private _goalPos = if (_readyToBurst && {_dist > 70}) then {
                // Smooth nose-on strafing pass toward target so fixed wing/pylon miniguns point cleanly at enemies!
                private _toTgtDir = _drone getDir _target;
                private _leadPos = (getPosATL _drone) getPos [(_dist * 0.55) min 85, _toTgtDir];
                [_leadPos select 0, _leadPos select 1, 0]
            } else {
                [
                    (_tASL select 0) + (sin _orbitAng) * _standoff,
                    (_tASL select 1) + (cos _orbitAng) * _standoff,
                    0
                ]
            };
            private _gASL = (getTerrainHeightASL _goalPos) max (_tASL select 2);
            [_drone, [_goalPos select 0, _goalPos select 1, _gASL + _skirmishAlt], 16, 0.14, true] call MDU_fnc_aiSteerTo;

            if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_dist <= 340}) then {
                if (!isNull _grp) then {_grp reveal [_target, 4];};
                if (_useTurret) then {
                    _gunner doWatch _target;
                    _gunner doTarget _target;
                    if (_vis > 0.15) then {
                        _gunner doFire _target;
                    };
                };
            };

            if (_readyToBurst) then {
                _lastBurst = diag_tickTime;
                private _fireUnit = if (_useTurret) then {_gunner} else {driver _drone};
                private _wpnIdx = if (_useTurret) then {_allT0 find _wpn} else {_allDrv find _wpn};

                if (_useTurret) then {
                    _drone selectWeaponTurret [_wpn, [0]];
                } else {
                    _drone selectWeapon _wpn;
                };
                if (!isNull _fireUnit) then {
                    _fireUnit doWatch _target;
                    _fireUnit doTarget _target;
                };

                // Align nose gently toward target for fixed pylon gun pods while keeping momentum smooth
                private _sv = velocity _drone;
                private _aimDir = _drone getDir _target;
                _drone setDir _aimDir;
                _drone setVelocity _sv;

                for "_s" from 1 to 8 do {
                    if (call _isStopped || {isNull _target} || {!alive _target} || {(_drone ammo _wpn) <= 0}) exitWith {};
                    _drone fireAtTarget [_target, _wpn];
                    if (!isNull _fireUnit && {_wpnIdx >= 0}) then {
                        _drone action ["useWeapon", _drone, _fireUnit, _wpnIdx];
                    };
                    if (_s < 8) then {sleep 0.07;};
                };

                // Occasionally reverse flank orbit direction after a gun-run
                if (random 1 < 0.35) then {_orbitDir = -_orbitDir;};
            };
            sleep 0.12;
        };
    };
};

if (!isNull _drone) then {_drone setVariable ["mdu_ai_running", false, true];};
