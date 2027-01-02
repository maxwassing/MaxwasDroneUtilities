/*
 * Author: Maxwa
 * Roadside "Sleeper / Mine" Ambush FPV AI ("AMBUSH" — real-world Zhduchki / Waiter Drone tactic!).
 *
 * Behavior:
 *   1) Dormant phase (~0.01ms CPU): sits silently parked on the ground/roadside with rotors OFF
 *      (engineOn false -> 0 rotor noise and 0 RF signature on RD-1 while waiting!).
 *   2) Wakeup trigger: activates the instant a hostile squad or vehicle enters the ambush zone
 *      with clear LOS, OR if a friendly RELAY/SCOUT relays a nearby target, OR if damaged.
 *   3) Pop-up strike: spools rotors up, leaps vertically to ~12m AGL, and immediately hands off
 *      into an aggressive BLITZ dive (or SKIRMISH / DROPPER depending on drone hardware)!
 */

params [
    ["_drone", objNull, [objNull]],
    ["_side", east, [east]],
    ["_center", [0, 0, 0], [[]]],
    ["_patrolRad", 160, [0]],
    ["_detectRange", 350, [0]],
    ["_payloadCount", 3, [0]],
    ["_dropAmmo", "G_40mm_HE", [""]],
    ["_targetFilter", "ALL", [""]]
];

private _triggerRad = (_patrolRad max 65) min 260;
private _myTok = _drone getVariable ["mdu_ai_runToken", 0];
private _grp = group driver _drone;
if (!isNull _grp) then {
    _grp setBehaviour "CARELESS";
    _grp setCombatMode "BLUE";
};

// Park cleanly on terrain/surface with rotors OFF so the ambush drone stays silent & RF-stealth!
private _posATL = getPosATL _drone;
if ((_posATL select 2) > 2.5) then {
    _drone setPosATL [_posATL select 0, _posATL select 1, 0.08];
};
_drone setVelocity [0, 0, 0];
_drone engineOn false;
_drone setVariable ["mdu_ai_sleeping", true, true];
// Guard against ArmaFPV / engine init trying to spin rotors back up right after spawn!
[_drone, _myTok] spawn {
    params ["_d", "_tok"];
    for "_k" from 1 to 4 do {
        sleep 0.22;
        if (isNull _d || {!alive _d} || {!(_d getVariable ["mdu_ai_sleeping", false])} || {(_d getVariable ["mdu_ai_runToken", 0]) != _tok}) exitWith {};
        if (local _d && {isEngineOn _d}) then {_d engineOn false; _d setVelocity [0, 0, 0];};
    };
};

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
private _wokenTarget = objNull;

while {!(call _isStopped) && {isNull _wokenTarget}} do {
    if (!local _drone) exitWith {
        _handedOff = true;
        private _reArgs = _drone getVariable ["mdu_ai_initArgs", []];
        if !(_reArgs isEqualTo []) then {
            [_drone, _reArgs select 0, _reArgs select 1, true] remoteExecCall ["MDU_fnc_startDroneAI", _drone];
        };
    };

    // Keep dormant on ground with engine off
    if (isEngineOn _drone) then {_drone engineOn false;};

    // Respect HOLD_FIRE orders & optical dazzler blind
    ([_drone, _center, _patrolRad] call MDU_fnc_aiGetAnchor) params ["", "", "_holdFire", "_forceTgt"];
    if (!_holdFire && {time >= (_drone getVariable ["mdu_ai_dazzledUntil", -999])}) then {
        if (!isNull _forceTgt && {alive _forceTgt}) then {
            _wokenTarget = _forceTgt;
        } else {
            // 1) Wake if a friendly RELAY/SCOUT passed a target near the ambush zone
            private _rel = _drone getVariable ["mdu_ai_relayedTarget", [objNull, -999]];
            _rel params ["_rTgt", "_rTime"];
            if (!isNull _rTgt && {alive _rTgt} && {(time - _rTime) < 20} && {(_drone distance _rTgt) <= (_triggerRad * 1.45)}) then {
                _wokenTarget = _rTgt;
            } else {
                // 2) Wake if enemy enters roadside ambush zone with visual LOS (or if drone takes fire!)
                private _scanR = if ((damage _drone) > 0.05) then {_triggerRad * 1.6} else {_triggerRad};
                private _found = [_drone, _side, _scanR, _targetFilter, false] call MDU_fnc_aiFindTarget;
                if (!isNull _found) then {
                    _wokenTarget = _found;
                };
            };
        };
    };

    if (isNull _wokenTarget) then {
        sleep 1.4;
    };
};

if (_handedOff || {call _isStopped}) exitWith {
    if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {
        _drone setVariable ["mdu_ai_sleeping", false, true];
        _drone setVariable ["mdu_ai_running", false, true];
    };
};

// ============================================================================
// AMBUSH TRIGGERED! SPOOL UP ROTORS, VERTICAL POP-UP & LAUNCH IMMEDIATE STRIKE!
// ============================================================================
_drone setVariable ["mdu_ai_sleeping", false, true];
if !(_drone getVariable ["mdu_trainingSafe", false]) then {
    if (captive _drone) then {_drone setCaptive false;};
    {if (local _x && {captive _x}) then {_x setCaptive false;};} forEach (crew _drone);
};
if (!isNull _grp) then {
    _grp setBehaviour "COMBAT";
    _grp setCombatMode "RED";
};
_drone engineOn true;
private _wakeATL = getPosATL _drone;
if ((_wakeATL select 2) < 0.70) then {
    _drone setPosATL [_wakeATL select 0, _wakeATL select 1, 0.70];
};
_drone setVelocity [0, 0, 6.0];
_drone setVariable ["mdu_ai_relayedTarget", [_wokenTarget, time], true];

if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
    [format ["[MDU AI] AMBUSH Sleeper %1 WOKE UP on %2 (%3m)!", typeOf _drone, typeOf _wokenTarget, round (_drone distance _wokenTarget)]] remoteExecCall ["MDU_fnc_debugChat", 0];
};

// Crisp 1.1s vertical ambush leap off the roadside (~12m AGL) before diving on target!
private _popStart = getPosASL _drone;
private _popGoal = [_popStart select 0, _popStart select 1, (_popStart select 2) + 12.0];
private _popEnd = diag_tickTime + 1.15;
while {!(call _isStopped) && {diag_tickTime < _popEnd} && {((getPosATL _drone) select 2) < 10.5}} do {
    if (!local _drone) exitWith {_handedOff = true;};
    [_drone, _popGoal, 14, 0.42, false] call MDU_fnc_aiSteerTo;
    sleep 0.05;
};

if (_handedOff || {call _isStopped}) exitWith {
    if (!isNull _drone && {!_handedOff} && {(_drone getVariable ["mdu_ai_runToken", 0]) == _myTok}) then {_drone setVariable ["mdu_ai_running", false, true];};
};

// Seamlessly transition into the drone's lethal combat AI style (update mdu_ai_style & home so Boids & orders stay 100% synced!)
private _cat = [_drone] call MDU_fnc_getDroneCategory;
private _hasGun = (count (((_drone weaponsTurret [0]) + (weapons _drone)) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera", "Bomb_40mm_HE_lxWS"])) > 0;
private _strikeCenter = getPosASL _wokenTarget;
_drone setVariable ["mdu_ai_home", _strikeCenter, true];

if (_cat == "DROPPER" || {toUpper _dropAmmo == "MDU_BUNKER_14KG"}) then {
    _drone setVariable ["mdu_ai_style", "DROPPER", true];
    [_drone, _side, _strikeCenter, _patrolRad, _detectRange max 380, _payloadCount, _dropAmmo, _targetFilter] spawn MDU_fnc_aiDropper;
} else {
    if (_hasGun) then {
        _drone setVariable ["mdu_ai_style", "SKIRMISH", true];
        [_drone, _side, _strikeCenter, _patrolRad, _detectRange max 380, _targetFilter] spawn MDU_fnc_aiSkirmish;
    } else {
        _drone setVariable ["mdu_ai_style", "BLITZ", true];
        [_drone, _side, "BLITZ", _strikeCenter, _patrolRad, _detectRange max 380, _targetFilter] spawn MDU_fnc_aiFpvStyle;
    };
};
