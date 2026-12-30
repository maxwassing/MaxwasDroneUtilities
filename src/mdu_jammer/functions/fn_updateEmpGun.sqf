/*
 * Author: Maxwa
 * Directional Anti-Drone EMP/RF Gun using Contact Spectrum Device (hgun_esd_01_F)
 * with SD Jammer Antenna (muzzle_antenna_03_f -> role "EMP_GUN").
 * Hold Left Mouse Button while aiming at any RF drone or UGV within the cone to
 * transmit jamming pulses (#EM_Transmit + #EM_Progress + live EW HUD bar) and crash it.
 */

if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {};

private _role = missionNamespace getVariable ["mdu_esd_activeRole", "NONE"];
if (_role != "EMP_GUN") exitWith {};

private _curWpn = if (!isNull player && {alive player}) then {currentWeapon player} else {""};
private _holdingESD = (_curWpn != "") && {[_curWpn] call MDU_fnc_isEwGun};

if (!_holdingESD || {!mdu_jam_esdFireDown} || {visibleMap} || {dialog}) exitWith {
    if (mdu_jam_esdProgress > 0 || {missionNamespace getVariable ["#EM_Transmit", false]}) then {
        missionNamespace setVariable ["#EM_Transmit", false];
        missionNamespace setVariable ["#EM_Progress", 0];
        mdu_jam_esdProgress = 0;
        mdu_jam_esdTarget = objNull;
    };
};

// Battery empty -> loud blocking 3D error buzzer whenever trying to fire!
if (!(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) && {mdu_jam_esdCharge <= 0.1}) exitWith {
    missionNamespace setVariable ["#EM_Transmit", false];
    missionNamespace setVariable ["#EM_Progress", 0];
    missionNamespace setVariable ["mdu_esd_aimInfo", ["BATTERY EMPTY (0%) — PRESS R!", 0, false]];
    if ((diag_tickTime - mdu_jam_lastEmptyBuzz) >= 0.95) then {
        mdu_jam_lastEmptyBuzz = diag_tickTime;
        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 1.6, 1.05, 18];
    };
};

// Active directional EMP transmit! (Scales range, battery drain, AND 3D pulse intensity with ECO/STD/BOOST)
([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "_drainMult", "_pwrIdx"];
missionNamespace setVariable ["#EM_Transmit", true];
if !(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) then {
    mdu_jam_esdCharge = (mdu_jam_esdCharge - (5.0 * _drainMult * 0.15)) max 0; // ECO ~40s, STD ~20s, BOOST ~9s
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

    if (mdu_jam_esdProgress >= 1.0) then {
        private _eff = missionNamespace getVariable ["mdu_jam_effectMode", missionNamespace getVariable ["mdu_jammer_defaultEffect", "CRASH"]];
        [_bestDrone, player, "EMP_GUN", _eff] remoteExecCall ["MDU_fnc_jamDroneLocal", _bestDrone];
        playSound3D ["mdu_jammer\sounds\mdu_jammer_off.wav", player, false, _eyePos, 1.4, 1.35, 18];
        hintSilent parseText format [
            "<t color='#55EE99' size='1.05'>RF LINK SEVERED (%1)!</t><br/>Target disabled: %2<br/>Gun Battery: %3%%",
            switch (_eff) do {
                case "OVERLOAD": {"AIR-EXPLODE"};
                case "IMPACT":   {"FALL + IMPACT BOOM"};
                default          {"FALL"};
            },
            _dName,
            round mdu_jam_esdCharge
        ];
        mdu_jam_esdProgress = 0;
        mdu_jam_esdTarget = objNull;
    };
};

missionNamespace setVariable ["#EM_Progress", mdu_jam_esdProgress];
