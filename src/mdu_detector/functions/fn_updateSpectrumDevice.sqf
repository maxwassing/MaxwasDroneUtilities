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

([] call MDU_fnc_getGunPowerProfile) params ["", "_rangeMult", "", "_pwrIdx"];

// Scanner BOOST (150% range) uses light active amplifier power; gracefully steps back to STD if battery empties
if (_role == "SCANNER" && {_pwrIdx == 2}) then {
    private _curBat = missionNamespace getVariable ["mdu_jam_esdCharge", 100];
    if (_curBat > 0.1) then {
        mdu_jam_esdCharge = (_curBat - (0.8 * 0.10)) max 0;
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

private _lrRange  = (round (((missionNamespace getVariable ["mdu_detector_spectrumRange", 1200]) * _rangeMult) / 5)) * 5;
private _jamRange = (round (((missionNamespace getVariable ["mdu_jammer_gunRange", 400]) * _rangeMult) / 5)) * 5;
private _hijRange = (round (((missionNamespace getVariable ["mdu_hijack_range", 400]) * _rangeMult) / 5)) * 5;

private _antProfile = switch (_role) do {
    // [fMin, fMax, gain, beamPower, effRange, remapMil]
    case "SCANNER":  {[390, 500, 1.12, 2.4, _lrRange,           false]};
    case "EMP_GUN":  {[390, 500, 1.05, 3.6, _jamRange max 200,  false]};
    case "HIJACKER": {[78,  89,  1.05, 3.2, _hijRange max 200,  true]};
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

private _contacts = [player, _effRange, false] call MDU_fnc_scanDrones;
if (_contacts isEqualTo []) exitWith {
    missionNamespace setVariable ["#EM_Values", []];
    if !(missionNamespace getVariable ["mdu_jam_esdFireDown", false]) then {
        missionNamespace setVariable ["mdu_esd_aimInfo", ["Geen RF drones in bereik", 0, false]];
    };
};

private _aimDir = player weaponDirection _curWpn;
if (_aimDir isEqualTo [0, 0, 0]) then {
    _aimDir = getCameraViewDirection player;
} else {
    _aimDir = vectorNormalized _aimDir;
};

private _eyePos = eyePos player;
private _emValues = [];
private _bestAimDrone = objNull;
private _bestAimDot = cos 22;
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

missionNamespace setVariable ["#EM_Values", _emValues];

private _fireDown = missionNamespace getVariable ["mdu_jam_esdFireDown", false];

if (_role == "SCANNER" || {_role == "BARE"} || {!_fireDown}) then {
    if (!isNull _bestAimDrone) then {
        _bestAimData params ["_bDrone", "_bDist", "_bBrg", "_bCat", "_bFreq", "_bStr", "_bHostile"];
        private _card = [_bBrg] call MDU_fnc_getCompassDir;
        private _sigNorm = (((_bStr + 100) / 96) max 0.05) min 1.0;
        private _tag = if (_bHostile) then {"HST"} else {"FRD"};

        missionNamespace setVariable [
            "mdu_esd_aimInfo",
            [format ["%1 %2 %3 ~%4m", _tag, _bCat, _card, (round (_bDist / 10)) * 10], _sigNorm, false]
        ];

        // Scanner Antenna: holding LMB locks live PiP Camera straight onto aimed drone!
        if (_role == "SCANNER" && {_fireDown} && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}) then {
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
            if (_role == "SCANNER" || {_role == "BARE"}) then {
                missionNamespace setVariable ["#EM_Transmit", false];
                missionNamespace setVariable ["#EM_Progress", _sigNorm * 0.5];
            };
        };
    } else {
        private _near = _contacts select 0;
        private _nCard = [_near select 2] call MDU_fnc_getCompassDir;
        private _nDist = (round ((_near select 1) / 10)) * 10;
        missionNamespace setVariable [
            "mdu_esd_aimInfo",
            [format ["%1 sig | %2 ~%3m", count _contacts, _nCard, _nDist], 0.15, false]
        ];
        if (_role == "SCANNER" || {_role == "BARE"}) then {
            missionNamespace setVariable ["#EM_Transmit", false];
            missionNamespace setVariable ["#EM_Progress", 0];
        };
    };
};
