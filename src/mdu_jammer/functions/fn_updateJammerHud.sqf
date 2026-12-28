/*
 * Author: Maxwa
 * Updates the unified EW Status Strips docked DIRECTLY UNDER the MDU Drone Radar
 * in the exact same screen corner (Amber = Jammer Backpack, Cyan = MDU EW Gun).
 * Automatically shifts the Radar HUD cleanly when strips appear/disappear so nothing ever overlaps!
 */

if (!hasInterface || {isNull player}) exitWith {};

private _showBag = (alive player) && {[player] call MDU_fnc_hasJammerBag} && {mdu_jam_active || {missionNamespace getVariable ["mdu_det_hudOpen", false]}};
private _showEsd = (alive player) && {[currentWeapon player] call MDU_fnc_isEwGun};
private _layer = "MDU_Jammer_HudLayer" call BIS_fnc_rscLayer;

// Calculate dock space needed underneath the radar (0, 30, or 60 virtual px)
private _stripCount = ([0, 1] select _showBag) + ([0, 1] select _showEsd);
private _neededDockPx = if (_stripCount > 0) then {(_stripCount * 26) + (_stripCount * 4) + 2} else {0};

if (_neededDockPx != (missionNamespace getVariable ["mdu_ew_dockHeightPx", 0])) then {
    missionNamespace setVariable ["mdu_ew_dockHeightPx", _neededDockPx];
    if (!isNil "MDU_fnc_rebuildHudIfOpen") then {
        [] call MDU_fnc_rebuildHudIfOpen;
    };
};

if (!_showBag && {!_showEsd}) exitWith {
    if (!isNull (uiNamespace getVariable ["MDU_Jammer_HUD", displayNull])) then {
        _layer cutText ["", "PLAIN"];
    };
};

private _disp = uiNamespace getVariable ["MDU_Jammer_HUD", displayNull];
if (isNull _disp) exitWith {
    _layer cutRsc ["MDU_Jammer_HUD", "PLAIN", 0, false];
};

private _refs = _disp getVariable "mdu_jamHudRefs";
if (isNil "_refs") exitWith {};

_refs params ["_jCtrls", "_eCtrls", "_maxBarW", "_x0", "_yEdge", "_pxW", "_pxH", "_barHpx", "_gapPx", "_isBottom", "_builtCorner", ["_builtScale", 1.0]];

// Rebuild if user changed radar corner or scale in CBA Settings
if (
    _builtCorner != (missionNamespace getVariable ["mdu_detector_hudCorner", "BOTTOM_RIGHT"]) ||
    {_builtScale != (missionNamespace getVariable ["mdu_detector_hudScale", 1.0])}
) exitWith {
    [_disp] call MDU_fnc_buildJammerHud;
};

_jCtrls params ["_jBorder", "_jBg", "_jFill", "_jTxtL", "_jTxtR"];
_eCtrls params ["_eBorder", "_eBg", "_eFill", "_eTxtL", "_eTxtR"];

private _radarOpen = (missionNamespace getVariable ["mdu_det_hudOpen", false]) || {!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])};

// Compute exact Y positions of the 1 or 2 strips (always directly below Radar in the same corner!)
private _slot1Y = 0; // Top strip (Jammer Backpack if both shown)
private _slot2Y = 0; // Bottom strip (MDU EW Gun)

if (_isBottom) then {
    if (_showBag && {_showEsd}) then {
        _slot2Y = _yEdge - (_barHpx * _pxH);
        _slot1Y = _slot2Y - ((_barHpx + _gapPx) * _pxH);
    } else {
        _slot1Y = _yEdge - (_barHpx * _pxH);
        _slot2Y = _slot1Y;
    };
} else {
    private _topStart = if (_radarOpen) then {
        (missionNamespace getVariable ["mdu_det_radarBottomY", _yEdge]) + (4 * _pxH)
    } else {
        _yEdge
    };
    _slot1Y = _topStart;
    _slot2Y = if (_showBag) then {_topStart + ((_barHpx + _gapPx) * _pxH)} else {_topStart};
};

// 1) Jammer Backpack Strip (Amber/Orange accent — shows live % even on standby when radar is open!)
{_x ctrlShow _showBag;} forEach _jCtrls;
if (_showBag) then {
    _jBorder ctrlSetPosition [_x0 - 2 * _pxW, _slot1Y - 1 * _pxH, _maxBarW + 4 * _pxW, (_barHpx + 2) * _pxH];
    _jBorder ctrlCommit 0;
    _jBg ctrlSetPosition [_x0, _slot1Y, _maxBarW, _barHpx * _pxH];
    _jBg ctrlCommit 0;
    _jTxtL ctrlSetPosition [_x0 + 6 * _pxW, _slot1Y + 1 * _pxH, 224 * _pxW, (_barHpx - 5) * _pxH];
    _jTxtL ctrlCommit 0;
    _jTxtR ctrlSetPosition [_x0 + 228 * _pxW, _slot1Y + 1 * _pxH, 78 * _pxW, (_barHpx - 5) * _pxH];
    _jTxtR ctrlCommit 0;

    private _bagObj = backpackContainer player;
    private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};
    private _spares = {_x in ["ACE_UAVBattery", "MDU_Battery"]} count ((items player) + (magazines player));
    private _ranges = [
        missionNamespace getVariable ["mdu_jammer_lowRange", 50],
        missionNamespace getVariable ["mdu_jammer_medRange", 100],
        missionNamespace getVariable ["mdu_jammer_highRange", 200]
    ];
    private _labels = ["LOW", "MED", "HIGH"];
    private _effTag = if ((missionNamespace getVariable ["mdu_jam_effectMode", "CRASH"]) == "OVERLOAD") then {"BOOM"} else {"FALL"};

    if (mdu_jam_active) then {
        _jTxtL ctrlSetText format ["JAMMER %1 %2m|%3", _labels select mdu_jam_powerIdx, round (_ranges select mdu_jam_powerIdx), _effTag];
        _jTxtL ctrlSetTextColor [1.0, 0.86, 0.44, 1];
        _jBorder ctrlSetBackgroundColor [0.92, 0.56, 0.14, 0.90];
    } else {
        _jTxtL ctrlSetText format ["JAMMER OFF (%1|%2)", _labels select mdu_jam_powerIdx, _effTag];
        _jTxtL ctrlSetTextColor [0.72, 0.62, 0.48, 0.85];
        _jBorder ctrlSetBackgroundColor [0.42, 0.30, 0.14, 0.65];
    };
    _jTxtR ctrlSetText format ["%1%% (%2B)", round _charge, _spares];

    private _frac = ((_charge / 100) max 0.005) min 1;
    _jFill ctrlSetPosition [_x0, _slot1Y + ((_barHpx - 4) * _pxH), (_maxBarW * _frac) max (1 * _pxW), 4 * _pxH];
    _jFill ctrlCommit 0;

    private _barCol = if (_charge < 15) then {
        [1.0, 0.22, 0.18, 0.45 + 0.55 * abs (sin (diag_tickTime * 360))]
    } else {
        if (!mdu_jam_active) then {
            [0.62, 0.46, 0.22, 0.72]
        } else {
            if (_charge < 40) then {[1.0, 0.68, 0.16, 0.96]} else {[0.98, 0.76, 0.22, 0.96]}
        }
    };
    _jFill ctrlSetBackgroundColor _barCol;
    _jTxtR ctrlSetTextColor _barCol;
};

// 2) MDU EW Spectrum Gun Strip (Cyan/Blue accent)
{_x ctrlShow _showEsd;} forEach _eCtrls;
if (_showEsd) then {
    _eBorder ctrlSetPosition [_x0 - 2 * _pxW, _slot2Y - 1 * _pxH, _maxBarW + 4 * _pxW, (_barHpx + 2) * _pxH];
    _eBorder ctrlCommit 0;
    _eBg ctrlSetPosition [_x0, _slot2Y, _maxBarW, _barHpx * _pxH];
    _eBg ctrlCommit 0;
    _eTxtL ctrlSetPosition [_x0 + 6 * _pxW, _slot2Y + 1 * _pxH, 252 * _pxW, (_barHpx - 5) * _pxH];
    _eTxtL ctrlCommit 0;
    _eTxtR ctrlSetPosition [_x0 + 258 * _pxW, _slot2Y + 1 * _pxH, 48 * _pxW, (_barHpx - 5) * _pxH];
    _eTxtR ctrlCommit 0;

    private _effTagE = if ((missionNamespace getVariable ["mdu_jam_effectMode", "CRASH"]) == "OVERLOAD") then {"BOOM"} else {"FALL"};
    private _role = missionNamespace getVariable ["mdu_esd_activeRole", "SCANNER"];
    ([] call MDU_fnc_getGunPowerProfile) params ["", "_rMult", "", "_gPwrIdx"];
    private _boostMark = if (_gPwrIdx == 2) then {"+"} else {""};
    private _empRng = (round (((missionNamespace getVariable ["mdu_jammer_gunRange", 400]) * _rMult) / 5)) * 5;
    private _hijRng = (round (((missionNamespace getVariable ["mdu_hijack_range", 400]) * _rMult) / 5)) * 5;
    private _scnRng = (round (((missionNamespace getVariable ["mdu_detector_spectrumRange", 1200]) * _rMult) / 5)) * 5;

    private _roleMeta = switch (_role) do {
        case "EMP_GUN":  {[format ["EMP %1%2|%3", _empRng, _boostMark, _effTagE], [1.00, 0.65, 0.22, 1], [0.85, 0.48, 0.14, 0.88]]};
        case "HIJACKER": {[format ["HIJ %1%2", _hijRng, _boostMark],              [0.36, 0.92, 1.00, 1], [0.16, 0.68, 0.92, 0.90]]};
        case "SCANNER":  {[format ["SCN %1%2", _scnRng, _boostMark],              [0.44, 0.98, 0.66, 1], [0.18, 0.66, 0.44, 0.88]]};
        default          {["NO ANT",                                              [0.92, 0.84, 0.42, 1], [0.55, 0.50, 0.22, 0.80]]};
    };
    _roleMeta params ["_rTag", "_rCol", "_bCol"];
    _eBorder ctrlSetBackgroundColor _bCol;

    private _batPct = round (missionNamespace getVariable ["mdu_jam_esdCharge", 100]);
    _eTxtR ctrlSetText format ["%1%%", _batPct];
    _eTxtR ctrlSetTextColor (if (_batPct < 15) then {[1, 0.25, 0.20, 1]} else {[0.55, 0.94, 1.0, 1]});

    private _aimInfo = missionNamespace getVariable ["mdu_esd_aimInfo", ["", 0, false]];
    _aimInfo params ["_infoTxt", "_barFrac", "_isTx"];

    if (_infoTxt == "") then {
        private _idle = switch (_role) do {
            case "EMP_GUN":  {"Mik + LMB"};
            case "HIJACKER": {"Mik + LMB"};
            case "SCANNER":  {"LMB = CAM"};
            default          {"Scroll: antenne"};
        };
        _eTxtL ctrlSetText format ["GUN %1 | %2", _rTag, _idle];
    } else {
        _eTxtL ctrlSetText format ["%1 | %2", _rTag, _infoTxt];
    };
    _eTxtL ctrlSetTextColor (if (_isTx) then {_rCol} else {[0.86, 0.96, 1.0, 1]});

    private _clamped = (_barFrac max 0.005) min 1;
    _eFill ctrlSetPosition [_x0, _slot2Y + ((_barHpx - 4) * _pxH), (_maxBarW * _clamped) max (1 * _pxW), 4 * _pxH];
    _eFill ctrlSetBackgroundColor _rCol;
    _eFill ctrlCommit 0;
};
