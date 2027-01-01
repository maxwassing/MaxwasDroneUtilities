/*
 * Author: Maxwa
 * Directional Anti-Drone EMP/RF Gun using Contact Spectrum Device (hgun_esd_01_F)
 * with SD Jammer Antenna (muzzle_antenna_03_f -> role "EMP_GUN").
 * Hold Left Mouse Button while aiming at any RF drone or UGV within the cone to
 * transmit jamming pulses (#EM_Transmit + #EM_Progress + live EW HUD bar) and crash it.
 */

if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {};

private _setGunTxBeacon = {
    params ["_on", ["_rad", 0], ["_pIdx", 1]];
    private _prev = missionNamespace getVariable ["mdu_ew_txSyncedEmp", [false, 0]];
    private _next = [_on, if (_on) then {_rad} else {0}];
    if (_prev isNotEqualTo _next) then {
        mdu_ew_txSyncedEmp = _next;
        if (!isNull player) then {
            player setVariable ["mdu_ew_txActive", if (_on) then {[true, _rad, _pIdx]} else {[false, 0, 0]}, true];
        };
    };
};

private _role = missionNamespace getVariable ["mdu_esd_activeRole", "NONE"];
if (_role != "EMP_GUN") exitWith {
    ["GUN", false] call MDU_fnc_syncTreJammer;
    [false] call _setGunTxBeacon;
};

private _uncon = isNull player || {!alive player} || {lifeState player == "INCAPACITATED"} || {player getVariable ["ACE_isUnconscious", false]};
private _curWpn = if (!_uncon) then {currentWeapon player} else {""};
private _holdingESD = (!_uncon) && {_curWpn != ""} && {[_curWpn] call MDU_fnc_isEwGun};

if (!_holdingESD || {!mdu_jam_esdFireDown} || {visibleMap} || {dialog}) exitWith {
    ["GUN", false] call MDU_fnc_syncTreJammer;
    [false] call _setGunTxBeacon;
    if (mdu_jam_esdProgress > 0 || {missionNamespace getVariable ["#EM_Transmit", false]}) then {
        missionNamespace setVariable ["#EM_Transmit", false];
        missionNamespace setVariable ["#EM_Progress", 0];
        mdu_jam_esdProgress = 0;
        mdu_jam_esdTarget = objNull;
    };
};

// Battery empty -> loud blocking 3D error buzzer whenever trying to fire!
if (!(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) && {mdu_jam_esdCharge <= 0.1}) exitWith {
    ["GUN", false] call MDU_fnc_syncTreJammer;
    [false] call _setGunTxBeacon;
    missionNamespace setVariable ["#EM_Transmit", false];
    missionNamespace setVariable ["#EM_Progress", 0];
    missionNamespace setVariable ["mdu_esd_aimInfo", ["BATTERY EMPTY (0%) — PRESS R!", 0, false]];
    if ((diag_tickTime - mdu_jam_lastEmptyBuzz) >= 0.95) then {
        mdu_jam_lastEmptyBuzz = diag_tickTime;
        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 1.6, 1.05, 18];
    };
};

// Active directional EMP transmit! (~20% per jammed drone on STD = ~5 jams/battery; BOOST 1.5x = ~3-4 jams!)
([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "_drainMult", "_pwrIdx"];
missionNamespace setVariable ["#EM_Transmit", true];
["GUN", true, [18, 35, 65] select _pwrIdx] call MDU_fnc_syncTreJammer;
[true, [110, 180, 260] select _pwrIdx, _pwrIdx] call _setGunTxBeacon;
if !(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) then {
    mdu_jam_esdCharge = (mdu_jam_esdCharge - (9.1 * _drainMult * 0.15)) max 0;
};

private _now = diag_tickTime;
private _pulseInt  = [0.72, 0.55, 0.38] select _pwrIdx;
private _pulseVol  = [1.10, 1.45, 1.85] select _pwrIdx;
private _pulsePitch = [0.86, 1.00, 1.22] select _pwrIdx;
private _pulseDist = [16,   22,   30]   select _pwrIdx;
if (_now - mdu_jam_lastPulseSound >= _pulseInt) then {
    mdu_jam_lastPulseSound = _now;
    playSound3D ["mdu_jammer\sounds\mdu_emp_pulse.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], _pulseVol, _pulsePitch, _pulseDist];
};

// Find best-aligned active RF drone or UGV inside directional cone
private _maxRange = (round (((missionNamespace getVariable ["mdu_jammer_gunRange", 400]) * _rangeMult) / 5)) * 5;
private _coneDeg  = missionNamespace getVariable ["mdu_jammer_gunCone", 10];
private _minDot   = cos _coneDeg;
private _aimDir   = player weaponDirection _curWpn;
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

private _eyePos = eyePos player;
private _contacts = [player, _maxRange, false] call MDU_fnc_scanDrones;
private _bestDrone = objNull;
private _bestDist = 0;
private _bestDot = _minDot;

{
    _x params ["_d", "_dist"];
    if (!(_d getVariable ["mdu_jammed", false])) then {
        private _dir = vectorNormalized ((getPosASL _d) vectorDiff _eyePos);
        private _dot = _aimDir vectorDotProduct _dir;
        if (_dot >= _bestDot && {!terrainIntersectASL [_eyePos, (getPosASL _d) vectorAdd [0, 0, 0.4]]}) then {
            _bestDot = _dot;
            _bestDrone = _d;
            _bestDist = _dist;
        };
    };
} forEach _contacts;

if (isNull _bestDrone) then {
    mdu_jam_esdProgress = (mdu_jam_esdProgress - 0.10) max 0;
    mdu_jam_esdTarget = objNull;
    missionNamespace setVariable ["mdu_esd_aimInfo", ["TRANSMITTING EMP... NO TARGET IN CONE", mdu_jam_esdProgress, true]];
} else {
    if (_bestDrone isNotEqualTo mdu_jam_esdTarget) then {
        mdu_jam_esdTarget = _bestDrone;
        mdu_jam_esdProgress = 0.08;
    };
    private _timeToJam = (missionNamespace getVariable ["mdu_jammer_gunTimeToJam", 2.2]) max 0.3;
    private _ant = toLower ((handgunItems player) param [0, ""]);
    private _antBonus = if (_ant in ["mdu_antenna_jammer", "muzzle_antenna_03_f"]) then {1.35} else {1.0};

    mdu_jam_esdProgress = (mdu_jam_esdProgress + ((0.15 / _timeToJam) * _antBonus)) min 1.0;

    private _dName = getText (configOf _bestDrone >> "displayName");
    missionNamespace setVariable [
        "mdu_esd_aimInfo",
        [format ["JAMMING %1 (~%2m) — %3%%", _dName, round _bestDist, round (mdu_jam_esdProgress * 100)], mdu_jam_esdProgress, true]
    ];

    // PvP live RF interference feedback on any human pilot currently controlling or terminal-linked to this UAV
    if (mdu_jam_esdProgress >= 0.25 && {mdu_jam_esdProgress < 1.0} && {(_now - (missionNamespace getVariable ["mdu_jam_lastPvpWarn", -10])) >= 0.38}) then {
        private _ops = ([_bestDrone] call MDU_fnc_getUavOperators) select {_x != player};
        if !(_ops isEqualTo []) then {
            mdu_jam_lastPvpWarn = _now;
            {
                [_bestDrone, mdu_jam_esdProgress, "INTERFERENCE", "EMP"] remoteExecCall ["MDU_fnc_onJamInterference", _x];
            } forEach _ops;
        };
    };

    if (mdu_jam_esdProgress >= 1.0) then {
        private _eff = missionNamespace getVariable ["mdu_jammer_defaultEffect", "IMPACT"];
        [_bestDrone, player, "EMP_GUN", _eff] remoteExecCall ["MDU_fnc_jamDroneLocal", _bestDrone];
        playSound3D ["mdu_jammer\sounds\mdu_jammer_off.wav", player, false, _eyePos, 1.4, 1.35, 18];
        hintSilent parseText format [
            "<t color='#55EE99' size='1.05'>RF LINK SEVERED!</t><br/>Target disabled: %1<br/>Gun Battery: %2%%",
            _dName,
            round mdu_jam_esdCharge
        ];
        mdu_jam_esdProgress = 0;
        mdu_jam_esdTarget = objNull;
    };
};

missionNamespace setVariable ["#EM_Progress", mdu_jam_esdProgress];
