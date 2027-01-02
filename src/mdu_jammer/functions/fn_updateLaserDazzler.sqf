/*
 * Author: Maxwa
 * Handheld Optical Laser Dazzler on MDU EW Spectrum Gun (MDU_Antenna_Dazzler -> role "DAZZLER").
 * Purely optical (ZERO RF detection cheat, ZERO free drone name or distance readout!).
 * Works against ALL drones INCLUDING RF-immune Fiber-Optic FPVs, AND projects a realistic
 * Glare MOUT emerald optical light field that blinds/suppresses infantry within ~100m:
 *   - Tight 3.0-deg optical beam on drones: blinds AI targeting for 6.5s (breaking dives!)
 *     and floods PvP UAV pilot optics with emerald laser glare.
 *   - Optional close-range sensor/thermal burnout (<= 180m, 3.5s steady hold, CBA toggleable).
 *   - 5.0-deg emerald light-field cone (<= 100m, CBA mdu_jammer_dazzlerBlindInfantry):
 *     temporarily blinds/suppresses AI & PvP soldiers looking toward the beam!
 */

if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {};

private _clearBeam = {
    if (missionNamespace getVariable ["mdu_laser_localOn", false]) then {
        mdu_laser_localOn = false;
        mdu_laser_lastSyncT = -10;
        if (!isNull player) then {
            player setVariable ["mdu_laser_beam", [false], true];
        };
    };
};

private _role = missionNamespace getVariable ["mdu_esd_activeRole", "NONE"];
if (_role != "DAZZLER") exitWith {
    call _clearBeam;
};

private _uncon = isNull player || {!alive player} || {lifeState player == "INCAPACITATED"} || {player getVariable ["ACE_isUnconscious", false]};
private _curWpn = if (!_uncon) then {currentWeapon player} else {""};
private _holdingESD = (!_uncon) && {_curWpn != ""} && {[_curWpn] call MDU_fnc_isEwGun};

if (!_holdingESD || {!(missionNamespace getVariable ["mdu_jam_esdFireDown", false])} || {visibleMap} || {dialog}) exitWith {
    call _clearBeam;
    if ((missionNamespace getVariable ["mdu_laser_burnProg", 0]) > 0 || {missionNamespace getVariable ["#EM_Transmit", false]}) then {
        missionNamespace setVariable ["#EM_Transmit", false];
        missionNamespace setVariable ["#EM_Progress", 0];
        mdu_laser_burnProg = 0;
        mdu_laser_target = objNull;
    };
};

// Battery empty -> loud blocking 3D error buzzer!
if (!(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) && {mdu_jam_esdCharge <= 0.1}) exitWith {
    call _clearBeam;
    missionNamespace setVariable ["#EM_Transmit", false];
    missionNamespace setVariable ["#EM_Progress", 0];
    missionNamespace setVariable ["mdu_esd_aimInfo", ["BATTERY EMPTY (0%) — PRESS R!", 0, false]];
    if ((diag_tickTime - mdu_jam_lastEmptyBuzz) >= 0.95) then {
        mdu_jam_lastEmptyBuzz = diag_tickTime;
        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 1.6, 1.05, 18];
    };
};

([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "_drainMult", "_pwrIdx"];
private _maxRange = (round (((missionNamespace getVariable ["mdu_jammer_dazzlerRange", 300]) * _rangeMult) / 5)) * 5;
private _canKill = missionNamespace getVariable ["mdu_jammer_dazzlerCanKill", true];
private _blindInf = missionNamespace getVariable ["mdu_jammer_dazzlerBlindInfantry", true];
private _now = diag_tickTime;

// Battery drain (~10%/s on STD -> quick 0.5s dazzle costs ~5%; full 3.5s close-range burnout costs ~35%!)
missionNamespace setVariable ["#EM_Transmit", true];
if !(missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false]) then {
    mdu_jam_esdCharge = (mdu_jam_esdCharge - (10.0 * _drainMult * 0.15)) max 0;
};

// Subtle high-tech optical laser capacitor hum
if (_now - (missionNamespace getVariable ["mdu_laser_lastHum", -10]) >= 0.44) then {
    mdu_laser_lastHum = _now;
    playSound3D ["mdu_jammer\sounds\mdu_laser_hum.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.12], 0.95 + (0.25 * _pwrIdx), 0.95 + (0.12 * _pwrIdx), 16];
};

// Honest tight 3.0-deg optical drone beam (NO wide radar sweep cheat!)
private _aimDir = player weaponDirection _curWpn;
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};
private _eyePos = eyePos player;
private _minDot = cos 3.0;

private _bestDrone = objNull;
private _bestDist = 0;
private _bestDot = _minDot;

private _candidates = +allUnitsUAV;
private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
if !(_extra isEqualTo []) then {
    {
        if (alive _x && {(toLower (typeOf _x)) in _extra}) then {_candidates pushBackUnique _x;};
    } forEach vehicles;
};

{
    private _d = _x;
    if (!isNull _d && {alive _d} && {!(_d getVariable ["mdu_jammed", false])} && {[_d] call MDU_fnc_isDrone}) then {
        private _dPos = (getPosASL _d) vectorAdd [0, 0, 0.15];
        private _dist = _eyePos distance _dPos;
        if (_dist >= 4 && {_dist <= _maxRange}) then {
            private _dir = vectorNormalized (_dPos vectorDiff _eyePos);
            private _dot = _aimDir vectorDotProduct _dir;
            if (_dot >= _bestDot && {!terrainIntersectASL [_eyePos, _dPos]} && {!(lineIntersects [_eyePos, _dPos, player, _d])}) then {
                _bestDot = _dot;
                _bestDrone = _d;
                _bestDist = _dist;
            };
        };
    };
} forEach _candidates;

// Realistic Glare MOUT emerald light field: blind & suppress infantry within 100m inside a 5.5-deg light cone!
if (_blindInf && {(_now - (missionNamespace getVariable ["mdu_laser_lastInfCheck", -10])) >= 0.30}) then {
    mdu_laser_lastInfCheck = _now;
    private _infConeDot = cos 5.5;
    private _nearMen = (ASLToAGL _eyePos) nearEntities ["CAManBase", 105];
    {
        if (!isNull _x && {alive _x} && {_x != player} && {!(_x isKindOf "HeadlessClient_F")}) then {
            private _uEye = eyePos _x;
            private _uDist = _eyePos distance _uEye;
            if (_uDist >= 2.5 && {_uDist <= 105}) then {
                private _toU = vectorNormalized (_uEye vectorDiff _eyePos);
                if ((_aimDir vectorDotProduct _toU) >= _infConeDot) then {
                    if (!terrainIntersectASL [_eyePos, _uEye] && {!(lineIntersects [_eyePos, _uEye, player, _x])}) then {
                        [_x, player, 4.5] remoteExecCall ["MDU_fnc_dazzleUnitLocal", _x];
                    };
                };
            };
        };
    } forEach _nearMen;
};

// Weather attenuation (fog & heavy rain degrade optical laser power realistically!)
private _weatherPen = 1.0 + (fog * 1.1) + (rain * 0.65);

private _burnProg = missionNamespace getVariable ["mdu_laser_burnProg", 0];
if (isNull _bestDrone) then {
    _burnProg = (_burnProg - 0.14) max 0;
    mdu_laser_burnProg = _burnProg;
    mdu_laser_target = objNull;
    // Honest optical status — NEVER leaks whether a drone is hidden in the sky!
    missionNamespace setVariable ["mdu_esd_aimInfo", ["OPTICAL DAZZLER ACTIVE — BEAM ON", 0.30, true]];
} else {
    if (_bestDrone isNotEqualTo (missionNamespace getVariable ["mdu_laser_target", objNull])) then {
        mdu_laser_target = _bestDrone;
        _burnProg = 0.08;
        mdu_laser_lastDazzleSend = -10;
    };

    // Instant optical camera dazzle (refreshed every 0.45s while on lens -> blinds AI 6.5s + PvP glare!)
    if (_now - (missionNamespace getVariable ["mdu_laser_lastDazzleSend", -10]) >= 0.45) then {
        mdu_laser_lastDazzleSend = _now;
        [_bestDrone, player, 6.5, false] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _bestDrone];
    };

    private _inBurnRange = _canKill && {_bestDist <= 180};
    if (_inBurnRange) then {
        _burnProg = (_burnProg + (0.15 / (3.5 * _weatherPen))) min 1.0;
        mdu_laser_burnProg = _burnProg;
        // Neutral thermal feedback only once held steady (NO free drone model name or exact meter readout!)
        missionNamespace setVariable [
            "mdu_esd_aimInfo",
            [if (_burnProg >= 0.25) then {format ["OPTICAL BEAM — THERMAL LOAD %1%%", round (_burnProg * 100)]} else {"OPTICAL DAZZLER ACTIVE — BEAM ON"}, _burnProg, true]
        ];
        if (_burnProg >= 1.0) then {
            [_bestDrone, player, 6.5, true] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _bestDrone];
            mdu_laser_burnProg = 0;
            mdu_laser_target = objNull;
        };
    } else {
        _burnProg = 0.15;
        mdu_laser_burnProg = _burnProg;
        // Beyond 180m: purely visual confirmation (sparks/beam/aborted dive) — zero HUD radar cheat!
        missionNamespace setVariable ["mdu_esd_aimInfo", ["OPTICAL DAZZLER ACTIVE — BEAM ON", 0.30, true]];
    };
};

// Sync live 3D beam (immediately on ON transition, then throttled every 0.25s while active!)
if (!(missionNamespace getVariable ["mdu_laser_localOn", false]) || {(_now - (missionNamespace getVariable ["mdu_laser_lastSyncT", -10])) >= 0.25}) then {
    mdu_laser_localOn = true;
    mdu_laser_lastSyncT = _now;
    player setVariable ["mdu_laser_beam", [true, "DAZZLER", _bestDrone, _burnProg, _maxRange], true];
};

missionNamespace setVariable ["#EM_Progress", _burnProg];
