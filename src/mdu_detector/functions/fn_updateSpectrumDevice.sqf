/*
 * Author: Maxwa
 * Live MDU EW Spectrum Gun (and optional vanilla Contact Spectrum Device) RF drone & UGV scanner.
 * Only disables Contact's campaign EM scripts when holding an MDU EW Gun (or vanilla ESD outside
 * CfgContact missions), keeping standard Contact DLC campaign 100% intact!
 */

if !(missionNamespace getVariable ["mdu_detector_spectrumEnabled", true]) exitWith {
    if (mdu_det_spectrumActive) then {
        missionNamespace setVariable ["#EM_Values", []];
        missionNamespace setVariable ["mdu_esd_activeRole", "NONE"];
        missionNamespace setVariable ["mdu_esd_aimInfo", ["", 0, false]];
        mdu_det_spectrumActive = false;
    };
};

private _curWpn = if (!isNull player && {alive player}) then {currentWeapon player} else {""};
private _holdingESD = (_curWpn != "") && {[_curWpn] call MDU_fnc_isEwGun};

if (!_holdingESD) exitWith {
    if (mdu_det_spectrumActive) then {
        missionNamespace setVariable ["#EM_Values", []];
        missionNamespace setVariable ["#EM_Transmit", false];
        missionNamespace setVariable ["#EM_Progress", 0];
        missionNamespace setVariable ["mdu_esd_activeRole", "NONE"];
        missionNamespace setVariable ["mdu_esd_aimInfo", ["", 0, false]];
        missionNamespace setVariable ["mdu_esd_scnDetail", []];
        missionNamespace setVariable ["mdu_esd_scnAimObj", objNull];
        mdu_det_scnHoldProg = 0;
        mdu_det_scnHoldTgt = objNull;
        mdu_det_lcdCache = [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1];
        mdu_det_spectrumActive = false;
    };
};

// Keep Contact DLC's campaign EM scripts off while using MDU EW Gun so the native 3D LCD renders cleanly
{
    private _scr = missionNamespace getVariable [_x, scriptNull];
    if (!isNull _scr && {!scriptDone _scr}) then {
        terminate _scr;
        missionNamespace setVariable [_x, scriptNull];
    };
} forEach [
    "bin_fnc_updateEM_script",
    "bin_fnc_updatePlayerAntenna_script",
    "bin_fnc_updateSignalDurations_script"
];
("bin_rscSpectrumAnalyzer" call BIS_fnc_rscLayer) cutText ["", "PLAIN"];

// Determine active role from attached MDU / Contact antenna
private _muzzle = toLower ((handgunItems player) param [0, ""]);
private _role = [_muzzle] call MDU_fnc_getAntennaRole;

([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "_drainMult", "_pwrIdx"];

// Scanner BOOST (150% range) uses light active amplifier power; gracefully steps back to STD if battery empties
if (_role == "SCANNER" && {_pwrIdx == 2}) then {
    private _curBat = missionNamespace getVariable ["mdu_jam_esdCharge", 100];
    private _unlimGun = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];
    if (_unlimGun || {_curBat > 0.1}) then {
        if (!_unlimGun) then {
            mdu_jam_esdCharge = (_curBat - (0.8 * 0.10)) max 0;
        };
        private _lastScanHum = missionNamespace getVariable ["mdu_det_lastScanHum", 0];
        if ((diag_tickTime - _lastScanHum) >= 2.8) then {
            mdu_det_lastScanHum = diag_tickTime;
            playSound3D ["mdu_detector\sounds\mdu_scan_lock.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 0.38, 0.72, 9];
        };
    } else {
        mdu_jam_gunPowerIdx = 1;
        _pwrIdx = 1;
        _rangeMult = 1.0;
        playSound "MDU_UI_Click";
    };
};

private _lrRange  = (round (((missionNamespace getVariable ["mdu_detector_spectrumRange", 1600]) * _rangeMult) / 5)) * 5;
private _jamRange = (round (((missionNamespace getVariable ["mdu_jammer_gunRange", 400]) * _rangeMult) / 5)) * 5;
private _hijRange = (round (((missionNamespace getVariable ["mdu_hijack_range", 400]) * _rangeMult) / 5)) * 5;
private _dazRange = (round (((missionNamespace getVariable ["mdu_jammer_dazzlerRange", 300]) * _rangeMult) / 5)) * 5;

private _antProfile = switch (_role) do {
    // [fMin, fMax, gain, beamPower, effRange, remapMil]
    case "SCANNER":  {[390, 500, 1.15, 2.2, _lrRange,           false]};
    case "EMP_GUN":  {[390, 500, 1.05, 3.6, _jamRange max 200,  false]};
    case "HIJACKER": {[78,  89,  1.05, 3.2, _hijRange max 200,  true]};
    case "DAZZLER":  {[390, 500, 0.90, 3.8, _dazRange max 100,  false]};
    default          {[390, 500, 0.60, 1.3, 200,                false]};
};
_antProfile params ["_fMin", "_fMax", "_gain", "_beamPower", "_effRange", "_remapMil"];

// Respect optional manual override only while same antenna stays mounted
private _lastMuzzle = missionNamespace getVariable ["mdu_esd_lastMuzzle", ""];
if (_muzzle != _lastMuzzle) then {
    missionNamespace setVariable ["mdu_esd_lastMuzzle", _muzzle];
    missionNamespace setVariable ["mdu_esd_manualRole", ""];
};
private _manual = missionNamespace getVariable ["mdu_esd_manualRole", ""];
if (_manual != "" && {_role != "BARE"}) then {
    _role = _manual;
};
missionNamespace setVariable ["mdu_esd_activeRole", _role];

private _prevFMin = missionNamespace getVariable ["#EM_FMin", -1];
private _prevFMax = missionNamespace getVariable ["#EM_FMax", -1];

missionNamespace setVariable ["#EM_FMin", _fMin];
missionNamespace setVariable ["#EM_FMax", _fMax];
missionNamespace setVariable ["#EM_SMin", -100];
missionNamespace setVariable ["#EM_SMax", 0];

if (!mdu_det_spectrumActive || {_prevFMin != _fMin} || {_prevFMax != _fMax}) then {
    private _span = (_fMax - _fMin) * 0.14;
    private _mid = (_fMin + _fMax) * 0.5;
    missionNamespace setVariable ["#EM_SelMin", _mid - (_span * 0.5)];
    missionNamespace setVariable ["#EM_SelMax", _mid + (_span * 0.5)];
};
mdu_det_spectrumActive = true;

if (isNil "mdu_det_scnPings") then {
    mdu_det_scnPings = createHashMap;
};

// Prune expired client-side RF pings
private _nowTick = diag_tickTime;
if (count mdu_det_scnPings > 0) then {
    private _expKeys = [];
    {
        _y params ["_pObj", "_pExp"];
        if (isNull _pObj || {!alive _pObj} || {_nowTick >= _pExp}) then {
            _expKeys pushBack _x;
        };
    } forEach mdu_det_scnPings;
    {mdu_det_scnPings deleteAt _x;} forEach _expKeys;
};

// Direct Optical Laser Dazzler is NOT an RF receiver! Zero RF scanning, zero MHz radar cheat, zero compass blips!
if (_role == "DAZZLER") exitWith {
    missionNamespace setVariable ["#EM_Values", []];
    missionNamespace setVariable ["mdu_esd_scnDetail", []];
    missionNamespace setVariable ["mdu_esd_scnAimObj", objNull];
    mdu_det_scnHoldProg = 0;
    mdu_det_scnHoldTgt = objNull;
    mdu_det_scnPingReq = false;

    if ((player ammo "Muzzle_7") == 0) then {
        for "_m" from 1 to 10 do {player addHandgunItem format ["ESD_01_DummyMagazine_%1", _m];};
    };
    private _unlimG = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];
    private _batP = if (_unlimG) then {100} else {missionNamespace getVariable ["mdu_jam_esdCharge", 100]};
    private _pwrOn = if (_unlimG || {_batP > 0.1}) then {1} else {0};
    private _txLive = missionNamespace getVariable ["#EM_Transmit", false];
    private _dazGreen = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
    private _baseWl = if (_dazGreen) then {532.0} else {450.0};
    private _dispWl = if (_nowTick < (missionNamespace getVariable ["mdu_det_lcdFlashUntil", 0])) then {
        missionNamespace getVariable ["mdu_det_lcdFlashVal", _baseWl]
    } else {_baseWl};
    private _m1d = ((round (_dispWl * 10)) max 0) min 9999;
    private _m3d = [0, 1] select _txLive;
    private _m4d = (_pwrIdx max 0) min 2;
    private _m5d = if (_txLive && {(missionNamespace getVariable ["mdu_laser_burnProg", 0]) > 0.08}) then {
        round ((missionNamespace getVariable ["mdu_laser_burnProg", 0]) * 100)
    } else {round (_batP max 0 min 100)};
    private _m6d = round ((getDir player) * 10);
    private _curD = [_m1d, 0, _m3d, _m4d, _m5d, _m6d, 1800, 1800, 1800, _pwrOn];
    private _prevD = missionNamespace getVariable ["mdu_det_lcdCache", [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]];
    if !(_curD isEqualTo _prevD) then {
        if (_pwrOn != (_prevD select 9)) then {player setAmmo ["Muzzle_10", _pwrOn];};
        if (_m1d != (_prevD select 0))   then {player setAmmo ["Muzzle_1", _m1d];};
        if (0 != (_prevD select 1))      then {player setAmmo ["Muzzle_2", 0];};
        if (_m3d != (_prevD select 2))   then {player setAmmo ["Muzzle_3", _m3d];};
        if (_m4d != (_prevD select 3))   then {player setAmmo ["Muzzle_4", _m4d];};
        if (_m5d != (_prevD select 4))   then {player setAmmo ["Muzzle_5", _m5d];};
        if (_m6d != (_prevD select 5))   then {player setAmmo ["Muzzle_6", _m6d];};
        if (1800 != (_prevD select 6))   then {player setAmmo ["Muzzle_7", 1800];};
        if (1800 != (_prevD select 7))   then {player setAmmo ["Muzzle_8", 1800];};
        if (1800 != (_prevD select 8))   then {player setAmmo ["Muzzle_9", 1800];};
        mdu_det_lcdCache = _curD;
    };
    if !(missionNamespace getVariable ["mdu_jam_esdFireDown", false]) then {
        missionNamespace setVariable ["mdu_esd_aimInfo", [format ["OPTICAL DAZZLER %1nm — VISUAL AIM ONLY", round _baseWl], 0, false]];
    };
};

private _contacts = [player, _effRange, false] call MDU_fnc_scanDrones;

// Jammer ESM (Home-on-Jam): LPDA Scanner Antenna also picks up active enemy RF Jammers as loud broadband 450 MHz beacons!
if (_role == "SCANNER" && {missionNamespace getVariable ["mdu_detector_jammerEsm", true]}) then {
    private _esmJams = [player, _effRange, true] call MDU_fnc_scanJammers;
    {
        _x params ["_jObj", "_jDist", "_jBrg"];
        if ((_contacts findIf {(_x select 0) isEqualTo _jObj}) < 0) then {
            _contacts pushBack [_jObj, _jDist, _jBrg, "JAMMER", 450.0, "EW JAM", true];
        };
    } forEach _esmJams;
};

// Sensor/Data-Relay Backpack bonus: also allow LPDA Triangle Scanner to detect & tag active enemy helis/aircraft/vehicles!
private _hasSensorBoost = (missionNamespace getVariable ["mdu_det_hasSensorBoost", false]) || {[player] call MDU_fnc_hasSensorBag};
private _scanDur = if (_hasSensorBoost) then {1.0} else {2.2};

private _aimDir = player weaponDirection _curWpn;
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

private _eyePos = eyePos player;
private _emValues = [];
private _bestAimDrone = objNull;
private _coneDeg = missionNamespace getVariable ["mdu_jammer_gunCone", 10];
private _bestAimDot = cos _coneDeg;
private _bestAimData = [];

{
    _x params ["_drone", "_dist", "_bearing", "_cat", "_freqMHz", "", "_isHostile"];

    private _dispFreq = if (_remapMil) then {
        private _t = (((_freqMHz - 390) / 110) max 0.04) min 0.96;
        (round ((78 + (_t * 11)) * 100)) / 100
    } else {
        _freqMHz
    };

    private _dirToDrone = vectorNormalized ((getPosASL _drone) vectorDiff _eyePos);
    private _dot = (_aimDir vectorDotProduct _dirToDrone) max 0;
    private _dirGain = _dot ^ _beamPower;
    private _distFactor = (1 - (_dist / (_effRange max 100))) max 0;
    private _occluded = terrainIntersectASL [_eyePos, (getPosASL _drone) vectorAdd [0, 0, 0.5]];
    private _occPenalty = if (_occluded) then {12} else {0};

    private _strength = -95 + (90 * _gain * (0.30 + 0.70 * _distFactor) * (0.28 + 0.72 * _dirGain)) - _occPenalty + ((random 2.0) - 1.0);
    _strength = (_strength max -98) min -4;

    _emValues pushBack _dispFreq;
    _emValues pushBack _strength;

    if (_dot > _bestAimDot) then {
        _bestAimDot = _dot;
        _bestAimDrone = _drone;
        _bestAimData = [_drone, _dist, _bearing, _cat, _dispFreq, _strength, _isHostile];
    };
} forEach _contacts;

// If wearing/near Sensor Backpack in SCANNER role & no drone in cone, allow scanning active helicopters/planes/vehicles (throttled to 2 Hz!)
if (isNull _bestAimDrone && {_role == "SCANNER"} && {_hasSensorBoost} && {missionNamespace getVariable ["mdu_detector_sensorTagVehicles", true]}) then {
    if ((_nowTick - (missionNamespace getVariable ["mdu_det_vehScanT", -10])) >= 0.45) then {
        mdu_det_vehScanT = _nowTick;
        mdu_det_vehCache = vehicles select {
            !isNull _x &&
            {alive _x} &&
            {_x != vehicle player} &&
            {isEngineOn _x} &&
            {!([_x] call MDU_fnc_isDrone)} &&
            {_x isKindOf "Air" || {_x isKindOf "Tank"} || {_x isKindOf "Car"}}
        };
    };
    {
        if (!isNull _x && {alive _x} && {isEngineOn _x}) then {
            private _vPos = getPosASL _x;
            private _vDist = _eyePos distance _vPos;
            if (_vDist >= 15 && {_vDist <= _effRange}) then {
                private _vDir = vectorNormalized (_vPos vectorDiff _eyePos);
                private _vDot = _aimDir vectorDotProduct _vDir;
                if (_vDot > _bestAimDot && {!terrainIntersectASL [_eyePos, _vPos vectorAdd [0, 0, 1.5]]}) then {
                    _bestAimDot = _vDot;
                    _bestAimDrone = _x;
                    private _vCat = if (_x isKindOf "Air") then {"AIR"} else {"VEH"};
                    private _vBrg = player getDir _x;
                    private _vFreq = if (_vCat == "AIR") then {462.5} else {418.0};
                    private _vStr = (-88 + (78 * (1 - (_vDist / (_effRange max 100))))) max -92;
                    private _vEnemy = [side group player, side group _x] call BIS_fnc_sideIsEnemy;
                    _bestAimData = [_x, _vDist, _vBrg, _vCat, _vFreq, _vStr, _vEnemy];
                    _emValues pushBack _vFreq;
                    _emValues pushBack _vStr;
                };
            };
        };
    } forEach (missionNamespace getVariable ["mdu_det_vehCache", []]);
};

// Direct MDU Physical 3D Pistol LCD Driver (Muzzle_1..10 on ESD_01_F.p3d) — ZERO Contact overlay needed!
//   - Muzzle_1: 4-digit XXX.X readout (live drone MHz, active band sweep when idle, or brief range/reload flash!)
//   - Muzzle_2: 6 white directional signal bars (1->6 bars as you sweep onto a drone's bearing!)
//   - Muzzle_3: Built-in orange/red TRANSMIT warning overlay during active EMP / Hijack / LPDA Scan
//   - Muzzle_4: Band-width / Power level indicator (0=ECO, 1=STD, 2=BOOST)
//   - Muzzle_5: Green horizontal bar = live Scan/Jam/Hijack progress (0-100%) while firing, or live Gun Battery % when idle!
//   - Muzzle_6: Sliding top compass ribbon
//   - Muzzle_7 / Muzzle_8 / Muzzle_9: 3 live sliding target blips on the top compass strip (2nd drone / primary drone / LPDA-tagged drone; 9999=hidden!)
//   - Muzzle_10: 1=LCD ON, 0=screen off/glitch on 0% battery or heavy Overdrive jammer noise
private _updatePistolLcd = {
    params ["_freqMHz", "_sigPct", "_txOn", "_progPct", "_focusObj", "_secondObj", "_roleName", "_powerIdx"];
    if ((player ammo "Muzzle_7") == 0) then {
        for "_m" from 1 to 10 do {
            player addHandgunItem format ["ESD_01_DummyMagazine_%1", _m];
        };
    };
    private _unlimGun = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];
    private _batPct   = if (_unlimGun) then {100} else {missionNamespace getVariable ["mdu_jam_esdCharge", 100]};
    private _batOk    = _unlimGun || {_batPct > 0.1};
    private _lcdPwr   = if (_batOk && {(missionNamespace getVariable ["mdu_det_rfNoiseLevel", 0]) < 0.75}) then {1} else {0};

    // Brief 1.15s action flash on 4-digit LCD (e.g. range change via PageUp/Dn or 100.0 on R reload)
    private _dispFreqMHz = if (_nowTick < (missionNamespace getVariable ["mdu_det_lcdFlashUntil", 0])) then {
        missionNamespace getVariable ["mdu_det_lcdFlashVal", _freqMHz]
    } else {
        _freqMHz
    };

    private _m1 = if (_roleName == "BARE") then {10000} else {((round (_dispFreqMHz * 10)) max 0) min 9999};
    private _m2 = (round (_sigPct max 0 min 100));
    private _m3 = [0, 1] select _txOn;
    private _m4 = (_powerIdx max 0) min 2;

    // Green bar: live Scan/Jam/Hijack progress while active (>2%), otherwise live Gun Battery % (blinks below 20%!)
    private _m5 = if (_progPct > 2) then {
        (round (_progPct min 100))
    } else {
        if (!_unlimGun && {_batPct < 20} && {(sin (_nowTick * 360)) < 0}) then {
            0
        } else {
            (round (_batPct max 0 min 100))
        }
    };

    private _m6 = round ((getDir player) * 10);
    // Keep Muzzle_7 >= 1: 1800 = 180 deg behind player (off-strip cleanly on [-1800..1800] loop without tripping ==0 init guard!)
    private _m7 = if (!isNull _secondObj && {alive _secondObj}) then {((round ((player getRelDir _secondObj) * 10)) max 1) min 3600} else {1800};
    private _m8 = if (!isNull _focusObj && {alive _focusObj}) then {((round ((player getRelDir _focusObj) * 10)) max 1) min 3600} else {1800};
    private _lpObj = (missionNamespace getVariable ["mdu_det_lastPing", []]) param [0, objNull];
    private _lpExp = (missionNamespace getVariable ["mdu_det_lastPing", []]) param [1, 0];
    private _m9 = if (!isNull _lpObj && {alive _lpObj} && {_nowTick < _lpExp}) then {((round ((player getRelDir _lpObj) * 10)) max 1) min 3600} else {1800};

    // Only issue setAmmo when values changed (keeps C++ animation crisp with minimal overhead!)
    private _prevLcd = missionNamespace getVariable ["mdu_det_lcdCache", [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1]];
    private _curLcd  = [_m1, _m2, _m3, _m4, _m5, _m6, _m7, _m8, _m9, _lcdPwr];
    if !(_curLcd isEqualTo _prevLcd) then {
        if (_lcdPwr != (_prevLcd select 9)) then {player setAmmo ["Muzzle_10", _lcdPwr];};
        if (_m1 != (_prevLcd select 0))     then {player setAmmo ["Muzzle_1", _m1];};
        if (_m2 != (_prevLcd select 1))     then {player setAmmo ["Muzzle_2", _m2];};
        if (_m3 != (_prevLcd select 2))     then {player setAmmo ["Muzzle_3", _m3];};
        if (_m4 != (_prevLcd select 3))     then {player setAmmo ["Muzzle_4", _m4];};
        if (_m5 != (_prevLcd select 4))     then {player setAmmo ["Muzzle_5", _m5];};
        if (_m6 != (_prevLcd select 5))     then {player setAmmo ["Muzzle_6", _m6];};
        if (_m7 != (_prevLcd select 6))     then {player setAmmo ["Muzzle_7", _m7];};
        if (_m8 != (_prevLcd select 7))     then {player setAmmo ["Muzzle_8", _m8];};
        if (_m9 != (_prevLcd select 8))     then {player setAmmo ["Muzzle_9", _m9];};
        mdu_det_lcdCache = _curLcd;
    };
};

if (_contacts isEqualTo [] && {isNull _bestAimDrone}) exitWith {
    missionNamespace setVariable ["#EM_Values", []];
    missionNamespace setVariable ["mdu_esd_scnDetail", []];
    missionNamespace setVariable ["mdu_esd_scnAimObj", objNull];
    mdu_det_scnHoldProg = 0;
    mdu_det_scnHoldTgt = objNull;
    mdu_det_scnPingReq = false;
    // Live continuous frequency sweep when sky is clear so the pistol LCD visibly scans like a real RF receiver!
    private _sweepFreq = if (_role == "HIJACKER") then {
        78.0 + ((_nowTick * 2.4) mod 11.0)
    } else {
        390.0 + ((_nowTick * 22.0) mod 110.0)
    };
    private _idleTx = (missionNamespace getVariable ["mdu_jam_esdFireDown", false]) && {_role in ["EMP_GUN", "HIJACKER"]};
    [_sweepFreq, 0, _idleTx, 0, objNull, objNull, _role, _pwrIdx] call _updatePistolLcd;
    if !(missionNamespace getVariable ["mdu_jam_esdFireDown", false]) then {
        missionNamespace setVariable ["mdu_esd_aimInfo", ["No RF signatures in range", 0, false]];
    };
};

missionNamespace setVariable ["#EM_Values", _emValues];

private _lcdFocusObj = if (!isNull _bestAimDrone) then {_bestAimDrone} else {if !(_contacts isEqualTo []) then {(_contacts select 0) select 0} else {objNull}};
private _lcdSecondObj = objNull;
{
    private _cObj = _x select 0;
    if (!isNull _cObj && {_cObj isNotEqualTo _lcdFocusObj}) exitWith {
        _lcdSecondObj = _cObj;
    };
} forEach _contacts;

private _lcdFocusFreq = if (!isNull _bestAimDrone) then {_bestAimData select 4} else {if !(_contacts isEqualTo []) then {(_contacts select 0) select 4} else {(_fMin + _fMax) * 0.5}};

// Expressive 6-bar directional DF signal strength (ESD_01_F thresholds: 15/30/45/65/80/92):
//   - Outside aim cone: climbs smoothly 1->4 bars (16..76) as you sweep toward the drone's bearing
//   - Inside aim cone:  5 bars (82..91) at cone edge -> FULL 6 BARS (94..100) when dead-center on target!
private _lcdSigPct = if (!isNull _bestAimDrone) then {
    private _coneEdge = cos _coneDeg;
    private _centerFrac = (((_bestAimDot - _coneEdge) / ((1 - _coneEdge) max 0.001)) max 0) min 1;
    private _strFrac = ((((_bestAimData select 5) + 98) / 94) max 0.35) min 1;
    (82 + (18 * (0.65 * _centerFrac + 0.35 * _strFrac))) min 100
} else {
    if (!isNull _lcdFocusObj && {!(_contacts isEqualTo [])}) then {
        private _nearD = (_contacts select 0) select 1;
        private _nearDir = vectorNormalized ((getPosASL _lcdFocusObj) vectorDiff _eyePos);
        private _align = ((_aimDir vectorDotProduct _nearDir) max 0) ^ 2.2;
        private _distFrac = (1 - (_nearD / (_effRange max 100))) max 0.15;
        (((0.22 + (0.78 * _align)) * (0.40 + (0.60 * _distFrac))) * 76) max 16
    } else {0}
};
private _lcdProgPct = switch (_role) do {
    case "SCANNER":  {(missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) * 100};
    case "EMP_GUN":  {(missionNamespace getVariable ["mdu_jam_esdProgress", 0]) * 100};
    case "HIJACKER": {if (!isNil "mdu_hijack_esdProgress") then {mdu_hijack_esdProgress * 100} else {0}};
    default          {0};
};
private _lcdTx = (missionNamespace getVariable ["#EM_Transmit", false]) || {(_role == "SCANNER") && {(missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) > 0.05 || {_nowTick < (missionNamespace getVariable ["mdu_det_scnFlashUntil", 0])}}};
if (!isNull _lcdFocusObj) then {
    private _span = (_fMax - _fMin) * 0.10;
    private _cFreq = (_lcdFocusFreq max (_fMin + (_span * 0.5))) min (_fMax - (_span * 0.5));
    missionNamespace setVariable ["#EM_SelMin", _cFreq - (_span * 0.5)];
    missionNamespace setVariable ["#EM_SelMax", _cFreq + (_span * 0.5)];
};
[_lcdFocusFreq, _lcdSigPct, _lcdTx, _lcdProgPct, _lcdFocusObj, _lcdSecondObj, _role, _pwrIdx] call _updatePistolLcd;

private _fireDown = missionNamespace getVariable ["mdu_jam_esdFireDown", false];
private _fireHeldSec = if (_fireDown) then {_nowTick - (missionNamespace getVariable ["mdu_jam_esdFireStart", _nowTick])} else {0};
private _pingReq = missionNamespace getVariable ["mdu_det_scnPingReq", false];
mdu_det_scnPingReq = false;

if (_role == "SCANNER" || {_role == "BARE"} || {!_fireDown}) then {
    if (!isNull _bestAimDrone) then {
        _bestAimData params ["_bDrone", "_bDist", "_bBrg", "_bCat", "_bFreq", "_bStr", "_bHostile"];
        private _card = [_bBrg] call MDU_fnc_getCompassDir;
        private _sigNorm = (((_bStr + 100) / 96) max 0.05) min 1.0;

        // Resolve true side/alliance & exact display name for tactical spotter identification
        private _dSide = side group _bDrone;
        if (_dSide isEqualTo sideUnknown || {_dSide isEqualTo civilian}) then {
            _dSide = [east, west, independent, civilian] param [getNumber (configOf _bDrone >> "side"), sideUnknown];
        };
        private _allyMeta = switch (_dSide) do {
            case east:        {["OPFOR",  [1.00, 0.34, 0.28, 1]]};
            case west:        {["BLUFOR", [0.36, 0.78, 1.00, 1]]};
            case independent: {["INDEP",  [0.36, 0.96, 0.52, 1]]};
            case civilian:    {["CIVIL",  [0.92, 0.92, 0.88, 1]]};
            default           {if (_bHostile) then {["HOSTILE", [1.00, 0.42, 0.28, 1]]} else {["FRIENDLY", [0.42, 0.94, 0.62, 1]]}};
        };
        _allyMeta params ["_allyTag", "_allyCol"];

        private _dispName = if (_bCat == "JAMMER") then {
            "EW JAMMER"
        } else {
            private _dn = getText (configOf _bDrone >> "displayName");
            if (_dn == "") then {_dn = typeOf _bDrone;};
            if (count _dn > 18) then {_dn = _dn select [0, 18];};
            _dn
        };
        if (_bCat == "JAMMER") then {
            _allyCol = [0.98, 0.32, 1.00, 1];
        };

        // Detect Relay Coordinator & armed gun-drones (AP-5 Bustard / Roshanak / MQ-12) for clearer role tag
        private _hasGun = (count (((_bDrone weaponsTurret [0]) + (weapons _bDrone)) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera", "Bomb_40mm_HE_lxWS"])) > 0;
        private _roleTag = if (_bDrone getVariable ["mdu_ai_isRelay", false]) then {
            "RELAY"
        } else {
            if (_hasGun && {_bCat in ["AIR_UAV", "DROPPER"]}) then {
                "GUN"
            } else {
                switch (_bCat) do {
                    case "DROPPER":    {"DRP"};
                    case "FIXED_WING": {"FW"};
                    case "AIR_UAV":    {"UAV"};
                    default            {_bCat};
                }
            }
        };

        private _altM = round (((getPosATL _bDrone) select 2) max 0);
        private _vel = velocity _bDrone;
        private _spd = round (vectorMagnitude _vel);
        private _roundDist = ((round (_bDist / 5)) * 5) max 5;
        private _brgDeg = round _bBrg;

        if (_role == "SCANNER") then {
            missionNamespace setVariable ["mdu_esd_scnAimObj", _bDrone];

            private _dKey = if (isMultiplayer) then {netId _bDrone} else {str _bDrone};
            if (_dKey isEqualTo "" || {_dKey isEqualTo "0:0"}) then {_dKey = str _bDrone;};
            private _pingDur = if (_hasSensorBoost) then {
                (missionNamespace getVariable ["mdu_detector_sensorTagDuration", 300]) max 10
            } else {
                (missionNamespace getVariable ["mdu_detector_scannerPingDuration", 60]) max 5
            };
            private _shareRange = if (_hasSensorBoost) then {
                (missionNamespace getVariable ["mdu_detector_sensorShareRange", 1500]) max 100
            } else {
                (missionNamespace getVariable ["mdu_detector_arShareRange", 500]) max 50
            };
            private _existingPing = mdu_det_scnPings getOrDefault [_dKey, []];
            private _isTagged = (count _existingPing >= 2) && {_nowTick < (_existingPing select 1)};

            private _unlimGun = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];
            private _curBat = missionNamespace getVariable ["mdu_jam_esdCharge", 100];
            private _tagCompleted = false;

            // ACTIVE RF SCAN (Hold LMB 2.2s solo / 1.0s with Sensor Backpack -> spend ~4% gun battery, tag in AR Visor & share with team!)
            if (_pingReq) then {
                _tagCompleted = true;
            } else {
                if (_fireDown && {!_isTagged}) then {
                    if (!_unlimGun && {_curBat <= 0.1}) then {
                        mdu_det_scnHoldProg = 0;
                        mdu_det_scnHoldTgt = objNull;
                        missionNamespace setVariable ["mdu_esd_aimInfo", ["BATTERY EMPTY (0%) — PRESS R!", 0, false]];
                        missionNamespace setVariable ["mdu_esd_scnDetail", ["Load MDU_Battery or ACE_UAVBattery to scan", [1, 0.28, 0.22, 1], _bDrone]];
                        private _lastB = missionNamespace getVariable ["mdu_jam_lastEmptyBuzz", 0];
                        if ((_nowTick - _lastB) >= 0.95) then {
                            mdu_jam_lastEmptyBuzz = _nowTick;
                            if (isClass (configFile >> "CfgSounds" >> "MDU_Battery_Empty")) then {
                                playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, _eyePos vectorAdd [0, 0, -0.15], 1.5, 1.05, 16];
                            };
                        };
                    } else {
                        if (_bDrone isNotEqualTo (missionNamespace getVariable ["mdu_det_scnHoldTgt", objNull])) then {
                            mdu_det_scnHoldTgt = _bDrone;
                            mdu_det_scnHoldProg = 0.08;
                        } else {
                            mdu_det_scnHoldProg = ((missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) + (0.10 / _scanDur)) min 1.0;
                        };
                        missionNamespace setVariable ["#EM_Transmit", true];
                        missionNamespace setVariable ["#EM_Progress", mdu_det_scnHoldProg];
                        private _lastScnTick = missionNamespace getVariable ["mdu_det_lastScnTick", 0];
                        if ((_nowTick - _lastScnTick) >= 0.32) then {
                            mdu_det_lastScnTick = _nowTick;
                            playSound3D ["mdu_detector\sounds\mdu_scan_lock.wav", player, false, _eyePos vectorAdd [0, 0, -0.15], 0.45, 0.78 + (0.45 * mdu_det_scnHoldProg), 9];
                        };
                        if (mdu_det_scnHoldProg >= 1.0) then {
                            _tagCompleted = true;
                            mdu_det_scnHoldProg = 0;
                            mdu_det_scnHoldTgt = objNull;
                        };
                    };
                } else {
                    mdu_det_scnHoldProg = ((missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) - 0.14) max 0;
                    if (mdu_det_scnHoldProg <= 0) then {mdu_det_scnHoldTgt = objNull;};
                };
            };

            if (_tagCompleted) then {
                if (!_unlimGun) then {
                    // ~4% on STD (~25 tags/battery), 2% on ECO, 6% on BOOST 1.5x
                    mdu_jam_esdCharge = (_curBat - (4.0 * _drainMult)) max 0;
                };
                private _expTime = _nowTick + _pingDur;
                mdu_det_scnPings set [_dKey, [_bDrone, _expTime, _allyTag, _allyCol, _dispName, _roleTag, _bCat]];
                missionNamespace setVariable ["mdu_det_lastPing", [_bDrone, _expTime, _allyTag, _allyCol, _dispName, _roleTag, _bCat, _pingDur]];
                missionNamespace setVariable ["mdu_det_scnFlashUntil", _nowTick + 1.2];
                missionNamespace setVariable ["#EM_Transmit", true];
                missionNamespace setVariable ["#EM_Progress", 1.0];
                playSound3D ["mdu_detector\sounds\mdu_scan_lock.wav", player, false, _eyePos vectorAdd [0, 0, -0.15], 1.20, 1.32, 14];
                if (missionNamespace getVariable ["mdu_detector_scannerMapMarkers", false]) then {
                    [_bDrone, _bHostile, _bCat, _altM, _dispName, _allyTag, _pingDur] call MDU_fnc_updateScannerMarker;
                };
                // Share 3D AR tag with friendly team / squad within datalink range (500m solo / 1500m with Sensor Backpack!)
                private _shareMode = missionNamespace getVariable ["mdu_detector_arShareMode", "SIDE"];
                if (_shareMode != "SELF") then {
                    private _shareTgt = if (_shareMode == "GROUP") then {group player} else {side group player};
                    [_bDrone, player, _allyTag, _allyCol, _dispName, _roleTag, _bCat, _pingDur, _shareRange] remoteExecCall ["MDU_fnc_receiveSharedArTag", _shareTgt];
                };
                _existingPing = mdu_det_scnPings getOrDefault [_dKey, []];
                _isTagged = true;
            };

            if (_isTagged) then {
                // Target is tagged -> crisp, uncluttered 2-line IFF & telemetry readout!
                private _toPlayer = vectorNormalized (_eyePos vectorDiff (getPosASL _bDrone));
                private _closingSpd = _vel vectorDotProduct _toPlayer;
                private _inbound = (_closingSpd > 6.5) && {_bDist < 450};
                private _motionTxt = if (_spd < 3) then {
                    "HOV"
                } else {
                    if (_closingSpd > 3.5) then {
                        format [if (_inbound) then {"IN! %1m/s"} else {"IN %1m/s"}, _spd]
                    } else {
                        if (_closingSpd < -3.5) then {format ["OUT %1m/s", _spd]} else {format ["%1m/s", _spd]}
                    }
                };
                private _remSec = ceil (((_existingPing select 1) - _nowTick) max 0);
                private _flashTag = if (_nowTick < (missionNamespace getVariable ["mdu_det_scnFlashUntil", 0])) then {"TAGGED! "} else {""};
                private _line1 = format ["%1[%2] %3", _flashTag, _allyTag, _dispName];
                private _line2 = format ["%1m | ALT %2m | %3 | %4s", _roundDist, _altM, _motionTxt, _remSec];
                missionNamespace setVariable ["mdu_esd_aimInfo", [_line1, _sigNorm, _inbound || {_flashTag != ""}]];
                missionNamespace setVariable ["mdu_esd_scnDetail", [_line2, _allyCol, _bDrone]];
            } else {
                private _hProg = missionNamespace getVariable ["mdu_det_scnHoldProg", 0];
                if (_hProg > 0.05) then {
                    missionNamespace setVariable ["mdu_esd_aimInfo", [format ["SCANNING RF %1%% | %2 ~%3m", round (_hProg * 100), _card, _roundDist], _hProg, true]];
                    missionNamespace setVariable ["mdu_esd_scnDetail", [format ["Hold LMB (%1s%2) to decode & share AR tag", _scanDur, if (_hasSensorBoost) then {" BOOST"} else {""}], [0.42, 0.96, 1.00, 1], _bDrone]];
                } else {
                    if (!(_fireDown && {!_unlimGun} && {_curBat <= 0.1})) then {
                        private _line1 = format ["RF %1 MHz | %2 ~%3m", _bFreq, _card, _roundDist];
                        private _line2 = format ["Hold LMB (%1s): Scan & Share (%2m)", _scanDur, round _shareRange];
                        missionNamespace setVariable ["mdu_esd_aimInfo", [_line1, _sigNorm, false]];
                        missionNamespace setVariable ["mdu_esd_scnDetail", [_line2, [1.00, 0.82, 0.34, 1], _bDrone]];
                    };
                };
            };

            // HOLD LMB past tag (or >= 0.85s on an already-tagged drone): locks live PiP video feed (drones only)!
            private _camReady = (_isTagged && {_fireHeldSec >= 0.85} && {_nowTick >= (missionNamespace getVariable ["mdu_det_scnFlashUntil", 0])}) || {_fireHeldSec >= (_scanDur + 0.85)};
            if (_fireDown && {_camReady} && {[_bDrone] call MDU_fnc_isDrone} && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}) then {
                missionNamespace setVariable ["#EM_Transmit", true];
                missionNamespace setVariable ["#EM_Progress", _sigNorm];
                if (!mdu_det_camOpen || {mdu_det_camTarget isNotEqualTo _bDrone}) then {
                    mdu_det_camTarget = _bDrone;
                    if (!mdu_det_camOpen) then {
                        mdu_det_camOpen = true;
                        if (!mdu_det_hudOpen && {isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
                            mdu_det_hudOpen = true;
                            ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutRsc ["MDU_Detector_HUD", "PLAIN", 0, false];
                        } else {
                            [] call MDU_fnc_rebuildHudIfOpen;
                        };
                    };
                    [true] call MDU_fnc_updateCamera;
                    playSound3D ["mdu_detector\sounds\mdu_scan_lock.wav", player, false, _eyePos vectorAdd [0, 0, -0.15], 1.05, 1.0, 14];
                };
            } else {
                if (!_tagCompleted && {(missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) <= 0.05}) then {
                    missionNamespace setVariable ["#EM_Transmit", false];
                    missionNamespace setVariable ["#EM_Progress", _sigNorm * 0.5];
                };
            };
        } else {
            mdu_det_scnHoldProg = 0;
            mdu_det_scnHoldTgt = objNull;
            missionNamespace setVariable ["mdu_esd_scnAimObj", objNull];
            missionNamespace setVariable ["mdu_esd_scnDetail", []];
            missionNamespace setVariable [
                "mdu_esd_aimInfo",
                [format ["[%1] %2 %3 ~%4m", _allyTag, _roleTag, _card, _roundDist], _sigNorm, false]
            ];
            if (_role == "BARE") then {
                missionNamespace setVariable ["#EM_Transmit", false];
                missionNamespace setVariable ["#EM_Progress", _sigNorm * 0.4];
            };
        };
    } else {
        private _near = _contacts select 0;
        private _nCard = [_near select 2] call MDU_fnc_getCompassDir;
        private _nDist = (round ((_near select 1) / 10)) * 10;
        mdu_det_scnHoldProg = 0;
        mdu_det_scnHoldTgt = objNull;
        missionNamespace setVariable ["mdu_esd_scnAimObj", objNull];
        missionNamespace setVariable ["mdu_esd_scnDetail", []];
        missionNamespace setVariable [
            "mdu_esd_aimInfo",
            [format ["%1 RF sig | Nearest %2 ~%3m", count _contacts, _nCard, _nDist], 0.15, false]
        ];
        if (_role == "SCANNER" || {_role == "BARE"}) then {
            missionNamespace setVariable ["#EM_Transmit", false];
            missionNamespace setVariable ["#EM_Progress", 0];
        };
    };
};
