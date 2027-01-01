/*
 * Author: Maxwa
 * Contact Spectrum Device (hgun_esd_01_F) HIJACKER mode (automatically active with
 * Military Antenna muzzle_antenna_01_f, or toggled manually with Right Ctrl + H).
 * Hold Left Mouse Button while aiming at a hostile RF drone or UGV within range to capture it!
 */

if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {};

private _setHijackTxBeacon = {
    params ["_on", ["_rad", 0], ["_pIdx", 1]];
    private _prev = missionNamespace getVariable ["mdu_ew_txSyncedHij", [false, 0]];
    private _next = [_on, if (_on) then {_rad} else {0}];
    if (_prev isNotEqualTo _next) then {
        mdu_ew_txSyncedHij = _next;
        if (!isNull player) then {
            player setVariable ["mdu_ew_txActive", if (_on) then {[true, _rad, _pIdx]} else {[false, 0, 0]}, true];
        };
    };
};

private _role = missionNamespace getVariable ["mdu_esd_activeRole", "NONE"];
if (_role != "HIJACKER") exitWith {
    [false] call _setHijackTxBeacon;
};

private _uncon = isNull player || {!alive player} || {lifeState player == "INCAPACITATED"} || {player getVariable ["ACE_isUnconscious", false]};
private _curWpn = if (!_uncon) then {currentWeapon player} else {""};
private _holdingESD = (!_uncon) && {_curWpn != ""} && {[_curWpn] call MDU_fnc_isEwGun};

if (!_holdingESD || {!(missionNamespace getVariable ["mdu_jam_esdFireDown", false])} || {visibleMap} || {dialog}) exitWith {
    [false] call _setHijackTxBeacon;
    if (mdu_hijack_esdProgress > 0 || {missionNamespace getVariable ["#EM_Transmit", false]}) then {
        missionNamespace setVariable ["#EM_Transmit", false];
        missionNamespace setVariable ["#EM_Progress", 0];
        mdu_hijack_esdProgress = 0;
        mdu_hijack_esdTarget = objNull;
    };
};

// Battery empty -> blocking 3D error buzzer!
private _unlimGun = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];
private _esdBat = missionNamespace getVariable ["mdu_jam_esdCharge", 100];
if (!_unlimGun && {_esdBat <= 0.1}) exitWith {
    [false] call _setHijackTxBeacon;
    missionNamespace setVariable ["#EM_Transmit", false];
    missionNamespace setVariable ["#EM_Progress", 0];
    missionNamespace setVariable ["mdu_esd_aimInfo", ["BATTERY EMPTY (0%) — PRESS R!", 0, false]];
    private _lastB = missionNamespace getVariable ["mdu_jam_lastEmptyBuzz", 0];
    if ((diag_tickTime - _lastB) >= 0.95) then {
        mdu_jam_lastEmptyBuzz = diag_tickTime;
        if (isClass (configFile >> "CfgSounds" >> "MDU_Battery_Empty")) then {
            playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 1.6, 1.05, 18];
        };
    };
};
// Hijacking is power-intensive: ~33% per hijacked drone on STD (~3/battery), ~49% on BOOST 1.5x (~2/battery)!
([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "_drainMult", "_pwrIdx"];
[true, [110, 180, 260] select _pwrIdx, _pwrIdx] call _setHijackTxBeacon;
if (!_unlimGun) then {
    mdu_jam_esdCharge = (_esdBat - (10.3 * _drainMult * 0.15)) max 0;
};

missionNamespace setVariable ["#EM_Transmit", true];

private _maxRange = (round (((missionNamespace getVariable ["mdu_hijack_range", 400]) * _rangeMult) / 5)) * 5;
private _aimDir = player weaponDirection _curWpn;
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

private _eyePos = eyePos player;
private _contacts = [player, _maxRange, true] call MDU_fnc_scanDrones;
private _coneDeg = missionNamespace getVariable ["mdu_jammer_gunCone", 10];
private _minDot = cos _coneDeg;
private _bestDrone = objNull;
private _bestDist = 0;
private _bestDot = _minDot;

{
    _x params ["_d", "_dist"];
    private _dir = vectorNormalized ((getPosASL _d) vectorDiff _eyePos);
    private _dot = _aimDir vectorDotProduct _dir;
    if (_dot >= _bestDot && {!terrainIntersectASL [_eyePos, (getPosASL _d) vectorAdd [0, 0, 0.4]]}) then {
        _bestDot = _dot;
        _bestDrone = _d;
        _bestDist = _dist;
    };
} forEach _contacts;

if (isNull _bestDrone) then {
    mdu_hijack_esdProgress = (mdu_hijack_esdProgress - 0.08) max 0;
    mdu_hijack_esdTarget = objNull;
    missionNamespace setVariable ["mdu_esd_aimInfo", ["SCANNING FOR HOSTILE LINK (AIM AT DRONE)...", mdu_hijack_esdProgress, true]];
} else {
    if (_bestDrone isNotEqualTo mdu_hijack_esdTarget) then {
        mdu_hijack_esdTarget = _bestDrone;
        mdu_hijack_esdProgress = 0.06;
    };

    private _ant = toLower ((handgunItems player) param [0, ""]);
    private _speedMult = if (_ant in ["mdu_antenna_hijack", "muzzle_antenna_02_f"]) then {1.25} else {1.0};
    private _dur = (missionNamespace getVariable ["mdu_hijack_duration", 3.2]) max 0.8;

    mdu_hijack_esdProgress = (mdu_hijack_esdProgress + ((0.15 / _dur) * _speedMult)) min 1.0;

    private _dName = getText (configOf _bestDrone >> "displayName");
    missionNamespace setVariable [
        "mdu_esd_aimInfo",
        [format ["HIJACKING %1 (~%2m) — %3%%", _dName, round _bestDist, round (mdu_hijack_esdProgress * 100)], mdu_hijack_esdProgress, true]
    ];

    private _now = diag_tickTime;
    // PvP warning to human pilot when someone is actively injecting a hijack link onto their UAV
    if (mdu_hijack_esdProgress >= 0.30 && {mdu_hijack_esdProgress < 1.0} && {!isNil "MDU_fnc_onJamInterference"} && {(_now - (missionNamespace getVariable ["mdu_hj_lastPvpWarn", -10])) >= 0.42}) then {
        private _ops = ([_bestDrone] call MDU_fnc_getUavOperators) select {_x != player};
        if !(_ops isEqualTo []) then {
            mdu_hj_lastPvpWarn = _now;
            {
                [_bestDrone, mdu_hijack_esdProgress, "INTERFERENCE", "HIJACK"] remoteExecCall ["MDU_fnc_onJamInterference", _x];
            } forEach _ops;
        };
    };
    private _txInt = [0.52, 0.44, 0.36] select _pwrIdx;
    if (_now - mdu_hijack_lastSound >= _txInt) then {
        mdu_hijack_lastSound = _now;
        private _txPitch = 0.90 + (0.45 * mdu_hijack_esdProgress);
        private _txVol = [0.95, 1.15, 1.40] select _pwrIdx;
        playSound3D ["mdu_hijack\sounds\mdu_hijack_tx.wav", player, false, _eyePos vectorAdd [0, 0, -0.15], _txVol, _txPitch, 18];
    };

    if (mdu_hijack_esdProgress >= 1.0) then {
        [_bestDrone, player] remoteExecCall ["MDU_fnc_hijackDroneServer", 2];
        mdu_hijack_esdProgress = 0;
        mdu_hijack_esdTarget = objNull;
    };
};

missionNamespace setVariable ["#EM_Progress", mdu_hijack_esdProgress];
