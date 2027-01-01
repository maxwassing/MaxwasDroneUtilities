/*
 * Author: Maxwa
 * High-speed live updater for the MDU C-UAS Optical CLU Viewfinder (RscOptics_MDU_CUAS).
 * Automatically hides ALL CLU viewfinder controls when player exits GUNNER optics
 * (Arma keeps RscInGameUI displays loaded in hip-fire while the weapon is selected).
 */

params [["_disp", uiNamespace getVariable ["MDU_CuasOptics_Display", displayNull], [displayNull]]];
if (isNull _disp) exitWith {};

private _refs = _disp getVariable "mdu_cuasOpticsRefs";
if (isNil "_refs") exitWith {};

_refs params [
    "_allCtrls", "_topLine", "_botLine", "_retPic",
    "_txtSys", "_txtHdg", "_batTxt", "_batFill", "_batBarX", "_batBarY", "_batBarW",
    "_txtMag", "_txtMagSub", "_seekTxt", "_lkFill", "_lkBarX", "_lkBarY", "_lkBarW", "_txtTgt1", "_txtTgt2",
    "_pxW", "_pxH"
];

private _wantShow = (!isNull player) &&
    {alive player} &&
    {(currentWeapon player) == "MDU_Launcher_CUAS"} &&
    {cameraView == "GUNNER"} &&
    {!visibleMap} &&
    {!dialog};

if (_wantShow isNotEqualTo (_disp getVariable ["mdu_cuasOpticsShown", true])) then {
    _disp setVariable ["mdu_cuasOpticsShown", _wantShow];
    {_x ctrlShow _wantShow;} forEach _allCtrls;
};
if (!_wantShow) exitWith {};

// 1) Camera heading, pitch elevation, vision mode & optical zoom (smooth at Draw3D rate!)
private _vDir = getCameraViewDirection player;
_vDir params ["_vx", "_vy", "_vz"];
private _hdg = round (((_vx atan2 _vy) mod 360 + 360) mod 360);
if (_hdg == 360) then {_hdg = 0;};
private _card = [_hdg] call MDU_fnc_getCompassDir;
private _pitch = round (asin ((_vz min 1) max -1));
private _pSign = if (_pitch >= 0) then {"+"} else {""};

private _visStr = switch (currentVisionMode player) do {
    case 1: {"NVG"};
    case 2: {"TI"};
    default {"DAY"};
};
private _fov = (getObjectFOV player) max 0.04;
private _zoomVal = (round ((0.75 / _fov) * 10)) / 10;

_txtSys ctrlSetText format ["MDU C-UAS CLU-2  |  %1  |  %2x", _visStr, _zoomVal];
_txtHdg ctrlSetText format [
    "HDG %1 %2  |  EL %3%4 deg",
    if (_hdg < 10) then {format ["00%1", _hdg]} else {if (_hdg < 100) then {format ["0%1", _hdg]} else {str _hdg}},
    _card, _pSign, _pitch
];

// 2) CLU Battery Status & Bar
private _unlimClu = missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false];
private _cluChg   = if (_unlimClu) then {100} else {(missionNamespace getVariable ["mdu_cuas_cluCharge", 0]) max 0 min 100};
private _cluRound = round _cluChg;
private _hasPwr   = _unlimClu || {_cluChg > 0.1};
private _pulse    = 0.55 + (0.45 * abs (sin (diag_tickTime * 360)));

if (_unlimClu) then {
    _batTxt ctrlSetText "CLU POWER: UNLIMITED";
    _batTxt ctrlSetTextColor [0.34, 0.98, 0.56, 0.98];
    _batFill ctrlSetBackgroundColor [0.32, 0.98, 0.56, 0.96];
    _batFill ctrlSetPosition [_batBarX, _batBarY, _batBarW, 7 * _pxH];
} else {
    if (!_hasPwr) then {
        _batTxt ctrlSetText "NO CLU BATTERY [RCtrl+T]";
        _batTxt ctrlSetTextColor [1.0, 0.36, 0.24, _pulse];
        _batFill ctrlSetBackgroundColor [1.0, 0.28, 0.20, _pulse];
        _batFill ctrlSetPosition [_batBarX, _batBarY, 3 * _pxW, 7 * _pxH];
    } else {
        private _bCol = if (_cluRound <= 20) then {[1.0, 0.30, 0.22, _pulse]} else {if (_cluRound <= 40) then {[1.0, 0.74, 0.18, 0.96]} else {[0.32, 0.98, 0.56, 0.96]}};
        _batTxt ctrlSetText format ["CLU BATTERY: %1%%", _cluRound];
        _batTxt ctrlSetTextColor _bCol;
        _batFill ctrlSetBackgroundColor _bCol;
        _batFill ctrlSetPosition [_batBarX, _batBarY, (_batBarW * (_cluChg / 100)) max (2 * _pxW), 7 * _pxH];
    };
};
_batFill ctrlCommit 0;

// 3) Loaded Canister & Tube Status
private _empRad = round (missionNamespace getVariable ["mdu_jammer_cuasEmpRadius", 100]);
private _loaded = player ammo "MDU_Launcher_CUAS";
private _spares = {_x in ["MDU_Mag_CUAS_Micro", "MDU_Mag_CUAS_EMP", "MDU_Mag_CUAS_Swarm"]} count (magazines player);
private _curMag = (secondaryWeaponMagazine player) param [0, "MDU_Mag_CUAS_Micro"];

private _magInfo = switch (_curMag) do {
    case "MDU_Mag_CUAS_EMP":   {[format ["EMP PULSE [%1m]", _empRad], format ["%1m Non-Lethal RF EMP (Drops RF Swarms)", _empRad], [0.40, 0.90, 1.00, 0.98]]};
    case "MDU_Mag_CUAS_Swarm": {["SWARM FLAK [18m]", "18m Triple-Burst Anti-Swarm Flak Cloud", [1.00, 0.58, 0.26, 0.98]]};
    default                    {["MICRO FLAK [5.5m]", "5.5m Proximity Airburst | Fiber-Optic Capable", [0.98, 0.88, 0.42, 0.98]]};
};
_magInfo params ["_magLbl", "_magSub", "_magCol"];

private _tubeTxt = if (_loaded > 0) then {format ["READY (%1+%2)", _loaded, _spares]} else {if (_spares > 0) then {format ["RELOAD! (0+%1)", _spares]} else {"EMPTY (0)"}};
_txtMag ctrlSetText format ["%1  |  %2", _magLbl, _tubeTxt];
_txtMag ctrlSetTextColor (if (_loaded > 0) then {_magCol} else {[1.0, 0.34, 0.24, _pulse]});
_txtMagSub ctrlSetText _magSub;

// 4) Live Optical Contrast Seeker State, Reticle Color & Target Telemetry
private _minRng   = round (missionNamespace getVariable ["mdu_jammer_cuasMinRange", 30]);
private _maxRng   = round (missionNamespace getVariable ["mdu_jammer_cuasRange", 1000]);
private _reqLock  = missionNamespace getVariable ["mdu_jammer_cuasRequireLock", false];
private _cTgt     = missionNamespace getVariable ["mdu_cuas_target", objNull];
private _cProg    = (missionNamespace getVariable ["mdu_cuas_lockProg", 0]) max 0 min 1;
private _cLock    = missionNamespace getVariable ["mdu_cuas_locked", false];
private _cDist    = round (missionNamespace getVariable ["mdu_cuas_dist", 0]);
private _now      = diag_tickTime;
private _denied   = _now < (missionNamespace getVariable ["mdu_cuas_lockDenyUntil", 0]);
private _midDeny  = _now < (missionNamespace getVariable ["mdu_cuas_midLockDenyUntil", 0]);

private _accent  = [0.24, 0.84, 0.68, 0.84];
private _retCol  = [0.36, 0.96, 0.78, 0.88];
private _barFrac = 0.01;
private _barCol  = [0.24, 0.76, 0.64, 0.78];

if (!_hasPwr) then {
    _accent = [0.96, 0.34, 0.22, 0.90];
    _retCol = [0.96, 0.44, 0.28, 0.74];
    _barFrac = 0.01;
    _barCol = [0.96, 0.30, 0.20, 0.88];
    private _dfStr = if (_reqLock) then {"LOCK REQUIRED — PRESS RCtrl+T"} else {"NO CLU POWER — DUMBFIRE ONLY"};
    _seekTxt ctrlSetStructuredText parseText format ["<t align='center' font='PuristaBold' size='0.82' color='#FF6644'>%1</t>", _dfStr];
    _txtTgt1 ctrlSetStructuredText parseText "<t align='right' font='PuristaBold' size='0.72' color='#FF8866'>OPTICAL SEEKER OFFLINE</t>";
    _txtTgt2 ctrlSetStructuredText parseText "<t align='right' font='PuristaMedium' size='0.68' color='#FFBB99'>Press RCtrl+T to load MDU Battery</t>";
} else {
    if (_denied && {!_cLock}) then {
        _accent = [1.0, 0.24, 0.20, 0.96];
        _retCol = [1.0, 0.32, 0.24, 0.96];
        _barFrac = (_cProg max 0.08);
        _barCol = [1.0, 0.26, 0.20, 0.96];
        _seekTxt ctrlSetStructuredText parseText "<t align='center' font='PuristaBold' size='0.82' color='#FF4433'>OPTICAL LOCK REQUIRED — HOLD ON DRONE!</t>";
        _txtTgt1 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaBold' size='0.72' color='#FF9988'>ENVELOPE: %1 - %2m</t>", _minRng, _maxRng];
        _txtTgt2 ctrlSetStructuredText parseText "<t align='right' font='PuristaMedium' size='0.68' color='#FFBBAA'>Optical Gate: 6.5 deg</t>";
    } else {
        if (!isNull _cTgt && {alive _cTgt}) then {
            private _tName = getText (configOf _cTgt >> "displayName");
            private _tAlt  = round (((getPosATL _cTgt) select 2) max 0);
            private _tSpd  = round ((vectorMagnitude (velocity _cTgt)) * 3.6);
            if (_cLock) then {
                _accent = [0.22, 1.0, 0.46, 0.98];
                _retCol = [0.24, 1.0, 0.46, 0.98];
                _barFrac = 1.0;
                _barCol = [0.24, 1.0, 0.46, 0.98];
                private _fireLbl = if (_loaded > 0) then {format ["OPTICAL LOCK — FIRE! (%1)", _tName]} else {format ["OPTICAL LOCK — RELOAD! (%1)", _tName]};
                _seekTxt ctrlSetStructuredText parseText format ["<t align='center' font='PuristaBold' size='0.84' color='#44FF77'>%1</t>", _fireLbl];
                _txtTgt1 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaBold' size='0.74' color='#77FFAA'>TGT %1m  |  ALT %2m</t>", _cDist, _tAlt];
                _txtTgt2 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaMedium' size='0.68' color='#A8FFCC'>SPD %1 km/h  |  LOCKED</t>", _tSpd];
            } else {
                _accent = if (_midDeny) then {[1.0, 0.30, 0.20, 0.96]} else {[1.0, 0.72, 0.18, 0.96]};
                _retCol = if (_midDeny) then {[1.0, 0.36, 0.22, 0.96]} else {[1.0, 0.78, 0.22, 0.96]};
                _barFrac = _cProg max 0.04;
                _barCol = _accent;
                private _trkLbl = if (_midDeny) then {
                    format ["HOLD FIRE! LOCKING %1%%", round (_cProg * 100)]
                } else {
                    format ["TRACKING %1%% — %2", round (_cProg * 100), _tName]
                };
                private _trkHex = if (_midDeny) then {"#FF5533"} else {"#FFCC44"};
                _seekTxt ctrlSetStructuredText parseText format ["<t align='center' font='PuristaBold' size='0.82' color='%1'>%2</t>", _trkHex, _trkLbl];
                _txtTgt1 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaBold' size='0.74' color='#FFE088'>TGT %1m  |  ALT %2m</t>", _cDist, _tAlt];
                _txtTgt2 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaMedium' size='0.68' color='#FFEAAD'>SPD %1 km/h  |  ACQUIRING</t>", _tSpd];
            };
        } else {
            private _idleStr = if (_reqLock) then {"SEEKER READY — PLACE DRONE IN RING"} else {"SEEKER READY — LOCK OR DUMBFIRE"};
            _seekTxt ctrlSetStructuredText parseText format ["<t align='center' font='PuristaBold' size='0.80' color='#7CE8CC'>%1</t>", _idleStr];
            _txtTgt1 ctrlSetStructuredText parseText format ["<t align='right' font='PuristaBold' size='0.72' color='#8ED8C4'>RNG: %1 - %2m  |  CONE: 6.5 deg</t>", _minRng, _maxRng];
            _txtTgt2 ctrlSetStructuredText parseText "<t align='right' font='PuristaMedium' size='0.68' color='#72B8A4'>Num +/-: Zoom  |  N: Day / NVG / TI</t>";
        };
    };
};

_topLine ctrlSetBackgroundColor _accent;
_botLine ctrlSetBackgroundColor _accent;
_retPic  ctrlSetTextColor _retCol;
_lkFill  ctrlSetBackgroundColor _barCol;
_lkFill  ctrlSetPosition [_lkBarX, _lkBarY, (_lkBarW * _barFrac) max (2 * _pxW), 10 * _pxH];
_lkFill  ctrlCommit 0;
