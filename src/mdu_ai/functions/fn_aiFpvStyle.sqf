/*
 * Author: Maxwa
 * Multi-style FPV / Kamikaze Drone AI:
 *   - "BLITZ"   : fast, aggressive, direct intercept & dive
 *   - "STALKER" : low-altitude menacing orbit, fake feint lunges, waits for movement/exposure then dives!
 *
 * Works on Crocus FPV (AP/AT/Ember) as well as vanilla/mod quadcopters.
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_style", "BLITZ", [""]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 200, [0]],
    ["_detectRange", 320, [0]],
    ["_targetFilter", "ALL", [""]]
];

private _isStalker = (_style == "STALKER");
private _cruiseAlt = if (_isStalker) then {26 + (random 10)} else {36 + (random 14)};
private _maxAttackSpeed = if (_isStalker) then {30} else {40};
private _orbitAng = random 360;
private _orbitDir = selectRandom [-1, 1];
private _target = objNull;
private _stalkStart = -1;
private _stalkLimit = 22 + (random 14);
private _feintUntil = -1;
private _nextFeint = 0;
private _feintGoalASL = [];
private _committing = false;

// Choose realistic warhead based on drone classname
private _typeL = toLower (typeOf _drone);
private _warhead = if (_typeL find "_at" >= 0 || {_typeL find "rpg" >= 0}) then {
    "SatchelCharge_Remote_Ammo"
} else {
    "DemoCharge_Remote_Ammo"
};

private _detonate = {
    params ["_uav", "_ammo"];
    if (isNull _uav || {_uav getVariable ["mdu_fpv_detonated", false]}) exitWith {};
    _uav setVariable ["mdu_fpv_detonated", true, true];
    private _pos = getPosASL _uav;
    private _boom = createVehicle [_ammo, ASLToAGL _pos, [], 0, "CAN_COLLIDE"];
    _boom setPosASL _pos;
    _boom setDamage 1;
    if (alive _uav) then {_uav setDamage 1;};
};

// Realistic FPV contact warhead: if diving into target and crashing on ground within 6m, detonate warhead on impact!
_drone setVariable ["mdu_fpv_warhead", _warhead];
_drone addEventHandler ["Killed", {
    params ["_uav"];
    if (!local _uav) exitWith {};
    if (_uav getVariable ["mdu_jammed", false] || {_uav getVariable ["mdu_trainingSafe", false]} || {_uav getVariable ["mdu_fpv_detonated", false]}) exitWith {};
    if (_uav getVariable ["mdu_fpv_committing", false]) then {
        _uav setVariable ["mdu_fpv_detonated", true, true];
        private _p = getPosASL _uav;
        private _w = _uav getVariable ["mdu_fpv_warhead", "DemoCharge_Remote_Ammo"];
        private _boom = createVehicle [_w, ASLToAGL _p, [], 0, "CAN_COLLIDE"];
        _boom setPosASL _p;
        _boom setDamage 1;
    };
}];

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
        _orbitAng = (_orbitAng + 22 * _orbitDir) mod 360;
        private _wp = [(_center select 0) + (sin _orbitAng) * _patrolRad, (_center select 1) + (cos _orbitAng) * _patrolRad, _cruiseAlt];
        _drone flyInHeight _cruiseAlt;
        (driver _drone) doMove _wp;
        sleep 2.0;
    } else {
        if (isNull _target || {!alive _target} || {(_drone distance _target) > (_detectRange * 1.6)}) then {
            _target = [_drone, _side, _detectRange, _targetFilter, false] call MDU_fnc_aiFindTarget;
            _stalkStart = -1;
            _committing = !_isStalker;
        };

        if (isNull _target) then {
            // Patrol orbit around center
            _orbitAng = (_orbitAng + 2.2 * _orbitDir) mod 360;
            private _orbPos = [
                (_center select 0) + (sin _orbitAng) * (_patrolRad * 0.70),
                (_center select 1) + (cos _orbitAng) * (_patrolRad * 0.70),
                0
            ];
            private _gASL = getTerrainHeightASL _orbPos;
            [_drone, [_orbPos select 0, _orbPos select 1, _gASL + _cruiseAlt], 19, 0.22, true] call MDU_fnc_aiSteerTo;
            sleep 0.10;
        } else {
            private _now = diag_tickTime;
            private _tASL = (getPosASL _target) vectorAdd [0, 0, 1.1];
            private _dist = (getPosASL _drone) distance _tASL;

            // STALKER wide, smooth rotor-physics harassing pattern before final dive
            if (_isStalker && {!_committing}) then {
                if (_stalkStart < 0) then {
                    _stalkStart = _now;
                    _nextFeint = _now + 5.5 + (random 4.5);
                };

                // Commit to dive if target sprints in the open, stalk timer expires, or target gets very close
                private _tgtRunning = (abs (speed _target)) > 11.5;
                if ((_now - _stalkStart) >= _stalkLimit || {_tgtRunning && {(_now - _stalkStart) > 8.5}} || {_dist < 14}) then {
                    _committing = true;
                } else {
                    // Sweeping high-speed fly-by feint pass (smooth 3.4s swoop past target & wide climb-out!)
                    if (_now >= _nextFeint && {_feintUntil < _now} && {_dist > 35}) then {
                        _feintUntil = _now + 3.4;
                        _nextFeint = _now + 9.0 + (random 5.0);
                        private _toTgt = vectorNormalized (_tASL vectorDiff (getPosASL _drone));
                        private _side = [-(_toTgt select 1), _toTgt select 0, 0] vectorMultiply (12 * _orbitDir);
                        // Aim cleanly past the far side of the target so rotor physics flies a smooth curving swoop!
                        private _passFar = (_tASL vectorAdd (_toTgt vectorMultiply 60)) vectorAdd _side;
                        private _passG = (getTerrainHeightASL _passFar) max (_tASL select 2);
                        _feintGoalASL = [_passFar select 0, _passFar select 1, _passG + 11];
                    };

                    if (_now < _feintUntil && {!(_feintGoalASL isEqualTo [])}) then {
                        [_drone, _feintGoalASL, 24, 0.16, true] call MDU_fnc_aiSteerTo;
                    } else {
                        // Wide, smooth menacing stalking orbit (70-92m radius, natural ~17 deg/s turn rate!)
                        _orbitAng = (_orbitAng + 1.75 * _orbitDir) mod 360;
                        private _stalkRad = 78 + (12 * sin (_now * 28));
                        private _stalkGoal = [
                            (_tASL select 0) + (sin _orbitAng) * _stalkRad,
                            (_tASL select 1) + (cos _orbitAng) * _stalkRad,
                            0
                        ];
                        private _gASL = getTerrainHeightASL _stalkGoal;
                        private _orbAlt = (_gASL max (_tASL select 2)) + 24;
                        [_drone, [_stalkGoal select 0, _stalkGoal select 1, _orbAlt], 17, 0.14, true] call MDU_fnc_aiSteerTo;
                    };
                };
                sleep 0.10;
            } else {
                // TERMINAL INTERCEPT / BLITZ DIVE!
                _drone setVariable ["mdu_fpv_committing", true];
                private _detDist = if (_target isKindOf "CAManBase") then {3.5} else {5.0};
                if (_dist <= _detDist) then {
                    if !(_drone getVariable ["mdu_trainingSafe", false]) then {
                        [_drone, _warhead] call _detonate;
                    } else {
                        // Safe training drone: pull back up into orbit without harming player
                        _committing = false;
                        _drone setVariable ["mdu_fpv_committing", false];
                        _stalkStart = diag_tickTime;
                    };
                    sleep 0.20;
                } else {
                    // Predictive lead during final dive + keep aim above terrain so drone never noses into dirt short of target
                    private _diveSpd = if (_dist < 16) then {(_maxAttackSpeed min 24)} else {_maxAttackSpeed};
                    private _tLead = _tASL vectorAdd ((velocity _target) vectorMultiply ((_dist / (_diveSpd max 15)) min 0.60));
                    private _minZ = (getTerrainHeightASL _tLead) + 0.95;
                    _tLead set [2, (_tLead select 2) max _minZ];
                    private _avoidObs = (_dist > 16);
                    [_drone, _tLead, _diveSpd, if (_dist < 16) then {0.55} else {0.38}, _avoidObs] call MDU_fnc_aiSteerTo;
                    sleep (if (_dist < 16) then {0.03} else {0.05});
                };
            };
        };
    };
};

if (!isNull _drone) then {_drone setVariable ["mdu_ai_running", false, true];};
