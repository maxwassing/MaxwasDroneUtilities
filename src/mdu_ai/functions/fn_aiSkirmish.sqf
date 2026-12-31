/*
 * Author: Maxwa
 * Armed Gun-Drone Skirmish AI ("SKIRMISH"):
 * Built primarily for small rifle/LMG quadcopters such as Western Sahara AP-5 Bustard
 * (B_UAV_02_lxWS with arifle_MX_SW_F, O_UAV_02_lxWS Roshanak AP-5 with LMG_Zafir_F,
 * I_UAV_02_lxWS / ION_UAV_02_lxWS with LMG_Mk200_F), and also supports larger
 * armed helicopter UAVs (MQ-12 Falcon).
 *
 * Uses smooth rotor-physics flight with ZERO forced setDir yaw-spinning!
 * Small quadcopters hold tactical rifle standoff (48-74m at 16-26m AGL), smoothly
 * slow/stabilize for accurate gimballed rifle bursts, then glide to a new flank angle.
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

// Give Western Sahara lxWS_fnc_DroneWeapon init ~0.7s to finish mounting the rifle on turret [0]
private _waitEnd = diag_tickTime + 0.9;
waitUntil {
    sleep 0.15;
    isNull _drone || {!alive _drone} || {diag_tickTime > _waitEnd} ||
    {count (((_drone weaponsTurret [0]) + (weapons _drone)) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"]) > 0}
};
if (isNull _drone || {!alive _drone}) exitWith {};

// Auto-adapt flight envelope to small rifle quadcopter (sizeOf ~2.15m) vs heavy helicopter UAV (MQ-12 ~10m)
private _isSmallQuad = (sizeOf (typeOf _drone)) < 6;
private _skirmishAlt = if (_isSmallQuad) then {16 + (random 10)} else {38 + (random 14)};
private _standoff    = if (_isSmallQuad) then {48 + (random 26)} else {105 + (random 40)};
private _maxSpd      = if (_isSmallQuad) then {13} else {16};
private _engageRange = if (_isSmallQuad) then {260} else {360};
private _orbitAng    = random 360;
private _orbitDir    = selectRandom [-1, 1];
private _lastBurst   = -999;
private _target      = objNull;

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

    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["_curCenter", "_curRad", "_holdFire", "_forceTgt", ["_transitOnly", false]];

    if (!_nearPlayer) then {
        _orbitAng = (_orbitAng + 20 * _orbitDir) mod 360;
        private _wp = [(_curCenter select 0) + (sin _orbitAng) * _curRad, (_curCenter select 1) + (cos _orbitAng) * _curRad, _skirmishAlt];
        _drone flyInHeight _skirmishAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        if (_holdFire || {_transitOnly} || {time < (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
            _target = objNull;
        } else {
            if (!isNull _forceTgt) then {
                _target = _forceTgt;
            } else {
                if (isNull _target || {!alive _target} || {(_drone distance _target) > (_detectRange * 1.4)}) then {
                    _target = [_drone, _side, _detectRange, _targetFilter, false] call MDU_fnc_aiFindTarget;
                };
            };
        };

        if (isNull _target) then {
            private _orbSpd = if (_transitOnly) then {_maxSpd max 18} else {if (_curRad <= 30) then {8} else {_maxSpd}};
            _orbitAng = (_orbitAng + 1.6 * _orbitDir) mod 360;
            private _orbPos = if (_transitOnly) then {
                [_curCenter select 0, _curCenter select 1, 0]
            } else {
                [
                    (_curCenter select 0) + (sin _orbitAng) * (_curRad * 0.72),
                    (_curCenter select 1) + (cos _orbitAng) * (_curRad * 0.72),
                    0
                ]
            };
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _skirmishAlt], _orbSpd, 0.16, true] call MDU_fnc_aiSteerTo;
            sleep 0.12;
        } else {
            // Coordinated gun-drone crossfire: spread orbit azimuth apart from allied gun-drones engaging the same area!
            _drone setVariable ["mdu_skirm_target", _target, false];
            _drone setVariable ["mdu_skirm_ang", _orbitAng, false];
            {
                if (!isNull _x && {alive _x} && {_x != _drone} && {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} && {(_x getVariable ["mdu_skirm_target", objNull]) isEqualTo _target}) then {
                    private _aOther = _x getVariable ["mdu_skirm_ang", -999];
                    if (_aOther >= 0) then {
                        private _angDiff = abs (((_orbitAng - _aOther + 540) mod 360) - 180);
                        if (_angDiff < 65) then {
                            _orbitAng = (_orbitAng + (6.5 * _orbitDir)) mod 360;
                        };
                    };
                };
            } forEach allUnitsUAV;
            private _tASL = getPosASL _target;
            private _dASL = getPosASL _drone;
            private _dist = _dASL distance _tASL;
            private _vis = [_drone, "FIRE", _target] checkVisibility [_dASL, _tASL vectorAdd [0, 0, 1.0]];

            // Pick ONLY weapons that actually have remaining ammo (skips empty pylons & laser designators!),
            // prioritizing mounted assault rifles, LMGs, miniguns, and cannons.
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
                    (_l find "arifle" >= 0) || {_l find "rifle" >= 0} || {_l find "lmg" >= 0} || {_l find "minigun" >= 0} || {_l find "hmg" >= 0} || {_l find "cannon" >= 0} || {_l find "smg" >= 0} || {_l find "zafir" >= 0} || {_l find "mk200" >= 0} || {_l find "mg" >= 0}
                };
                if (_gun >= 0) then {_list select _gun} else {_list select 0}
            };

            private _wpnT0 = [_loadedT0] call _pickGunFirst;
            private _wpnDrv = [_loadedDrv] call _pickGunFirst;
            private _useTurret = (!isNull _gunner) && {_wpnT0 != ""};
            private _wpn = if (_useTurret) then {_wpnT0} else {_wpnDrv};

            private _readyToBurst = (!(_drone getVariable ["mdu_trainingSafe", false])) && {_wpn != ""} && {_vis > 0.12} && {_dist <= _engageRange} && {(diag_tickTime - _lastBurst) >= 2.4};

            // Smooth rotor-physics orbit around target — ZERO setDir snapping!
            _orbitAng = (_orbitAng + (if (_isSmallQuad) then {1.65} else {1.35}) * _orbitDir) mod 360;
            private _goalPos = if (!_isSmallQuad && {_readyToBurst} && {_dist > 80}) then {
                // Large fixed-pylon UAV: natural smooth forward nose-on pass (no setDir!)
                private _leadPos = (getPosATL _drone) getPos [(_dist * 0.55) min 95, _drone getDir _target];
                [_leadPos select 0, _leadPos select 1, 0]
            } else {
                [
                    (_tASL select 0) + (sin _orbitAng) * _standoff,
                    (_tASL select 1) + (cos _orbitAng) * _standoff,
                    0
                ]
            };
            private _gASL = (getTerrainHeightASL _goalPos) max (_tASL select 2);
            [_drone, [_goalPos select 0, _goalPos select 1, _gASL + _skirmishAlt], _maxSpd, 0.14, true] call MDU_fnc_aiSteerTo;

            // Continuously track target with gimbal turret (Bustard/Roshanak AP-5 has full 360 deg turret [0]!)
            if (!(_drone getVariable ["mdu_trainingSafe", false]) && {_dist <= _engageRange}) then {
                if (!isNull _grp) then {_grp reveal [_target, 4];};
                if (_useTurret) then {
                    _drone selectWeaponTurret [_wpn, [0]];
                    _gunner doWatch _target;
                    _gunner doTarget _target;
                    if (_vis > 0.18) then {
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

                // Stabilize small rifle-drone into a brief steady hover while firing controlled burst (no yaw spin!)
                private _burstShots = if (_isSmallQuad) then {6} else {8};
                private _shotDelay  = if (_isSmallQuad) then {0.11} else {0.07};
                private _hoverASL   = [(_dASL select 0), (_dASL select 1), ((getTerrainHeightASL _dASL) max (_tASL select 2)) + _skirmishAlt];

                for "_s" from 1 to _burstShots do {
                    if (call _isStopped || {isNull _target} || {!alive _target} || {(_drone ammo _wpn) <= 0}) exitWith {};
                    if (_isSmallQuad) then {
                        [_drone, _hoverASL, 4, 0.14, true] call MDU_fnc_aiSteerTo;
                    };
                    _drone fireAtTarget [_target, _wpn];
                    if (!isNull _fireUnit && {_wpnIdx >= 0}) then {
                        _drone action ["useWeapon", _drone, _fireUnit, _wpnIdx];
                    };
                    if (_s < _burstShots) then {sleep _shotDelay;};
                };

                // Occasionally reverse strafe direction after a burst to stay elusive
                if (random 1 < 0.35) then {_orbitDir = -_orbitDir;};
            };
            sleep 0.12;
        };
    };
};

if (!isNull _drone) then {_drone setVariable ["mdu_ai_running", false, true];};
