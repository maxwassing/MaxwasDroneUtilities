/*
 * Author: Maxwa
 * Unified EW Status Strip Builder (MDU_Jammer_HUD):
 * Docks sleek 1-line Amber (Jammer Backpack) & Cyan (MDU EW Gun) strips
 * DIRECTLY UNDER the MDU Drone Radar in the EXACT SAME SCREEN CORNER (matching 312px width!)
 * so the player's eyes stay in one single visual spot!
 */

params [["_display", displayNull, [displayNull]]];
if (isNull _display) exitWith {};

private _old = _display getVariable ["mdu_jamHudCtrls", []];
{if (!isNull _x) then {ctrlDelete _x;};} forEach _old;

private _all = [];
private _mk = {
    params ["_cls", "_pos"];
    private _c = _display ctrlCreate [_cls, -1];
    _c ctrlSetPosition _pos;
    _c ctrlCommit 0;
    _all pushBack _c;
    _c
};

private _resH = (getResolution select 1) max 720;
private _scale = missionNamespace getVariable ["mdu_detector_hudScale", 1.0];
private _px = (_resH / 1080) * _scale;
private _pxW = _px * pixelW;
private _pxH = _px * pixelH;

// Exact same width (312px) and corner as MDU Drone Radar HUD!
private _wPx = 312;
private _barHpx = 26;
private _gapPx = 4;
private _marginPx = 18;

private _corner = missionNamespace getVariable ["mdu_detector_hudCorner", "BOTTOM_RIGHT"];
private _useLayout = (_corner == "LAYOUT_EDITOR");
private _isRight = (_corner in ["BOTTOM_RIGHT", "TOP_RIGHT"]);
private _isBottom = (_corner in ["BOTTOM_RIGHT", "BOTTOM_LEFT"]);

private _x0 = if (_useLayout) then {
    profileNamespace getVariable ["igui_grid_mdu_hud_x", safeZoneX + safeZoneW - ((_wPx + _marginPx) * _pxW)]
} else {
    if (_isRight) then {
        safeZoneX + safeZoneW - ((_wPx + _marginPx) * _pxW)
    } else {
        safeZoneX + (_marginPx * _pxW)
    }
};
private _yEdge = if (_useLayout) then {
    profileNamespace getVariable ["igui_grid_mdu_hud_y", safeZoneY + safeZoneH - (_marginPx * _pxH)]
} else {
    if (_isBottom) then {
        safeZoneY + safeZoneH - (_marginPx * _pxH)
    } else {
        safeZoneY + (_marginPx * _pxH)
    }
};

// --- Strip 1: Jammer Backpack (Amber/Orange tactical accent) ---
private _jBorder = ["MDU_RscText", [_x0 - 2 * _pxW, _yEdge, (_wPx + 4) * _pxW, (_barHpx + 2) * _pxH]] call _mk;
_jBorder ctrlSetBackgroundColor [0.88, 0.52, 0.14, 0.85];

private _jBg = ["MDU_RscText", [_x0, _yEdge, _wPx * _pxW, _barHpx * _pxH]] call _mk;
_jBg ctrlSetBackgroundColor [0.055, 0.036, 0.018, 0.92];

private _jFill = ["MDU_RscText", [_x0, _yEdge, _wPx * _pxW, 4 * _pxH]] call _mk;
_jFill ctrlSetBackgroundColor [0.95, 0.65, 0.18, 0.95];

private _jTxtL = ["MDU_RscText", [_x0 + 6 * _pxW, _yEdge, 224 * _pxW, (_barHpx - 5) * _pxH]] call _mk;
_jTxtL ctrlSetFontHeight (13.8 * _pxH);
_jTxtL ctrlSetTextColor [1.0, 0.84, 0.48, 1];

private _jTxtR = ["MDU_RscTextRight", [_x0 + 228 * _pxW, _yEdge, (_wPx - 234) * _pxW, (_barHpx - 5) * _pxH]] call _mk;
_jTxtR ctrlSetFontHeight (13.8 * _pxH);
_jTxtR ctrlSetTextColor [1.0, 0.88, 0.42, 1];

// --- Strip 2: MDU EW Spectrum Gun (Cyan/Blue tactical accent) ---
private _eBorder = ["MDU_RscText", [_x0 - 2 * _pxW, _yEdge, (_wPx + 4) * _pxW, (_barHpx + 2) * _pxH]] call _mk;
_eBorder ctrlSetBackgroundColor [0.16, 0.68, 0.90, 0.85];

private _eBg = ["MDU_RscText", [_x0, _yEdge, _wPx * _pxW, _barHpx * _pxH]] call _mk;
_eBg ctrlSetBackgroundColor [0.018, 0.044, 0.062, 0.92];

private _eFill = ["MDU_RscText", [_x0, _yEdge, 1 * _pxW, 4 * _pxH]] call _mk;
_eFill ctrlSetBackgroundColor [0.30, 0.90, 1.0, 0.95];

private _eTxtL = ["MDU_RscText", [_x0 + 6 * _pxW, _yEdge, 250 * _pxW, (_barHpx - 5) * _pxH]] call _mk;
_eTxtL ctrlSetFontHeight (13.6 * _pxH);
_eTxtL ctrlSetTextColor [0.80, 0.96, 1.0, 1];

private _eTxtR = ["MDU_RscTextRight", [_x0 + 256 * _pxW, _yEdge, (_wPx - 262) * _pxW, (_barHpx - 5) * _pxH]] call _mk;
_eTxtR ctrlSetFontHeight (13.6 * _pxH);
_eTxtR ctrlSetTextColor [0.46, 0.94, 1.0, 1];

// Extra 2nd telemetry / RF Ping line shown cleanly when using Scanner Antenna (standalone OR with RD-1!)
private _eTxtSub = ["MDU_RscText", [_x0 + 6 * _pxW, _yEdge, (_wPx - 12) * _pxW, 18 * _pxH]] call _mk;
_eTxtSub ctrlSetFontHeight (12.8 * _pxH);
_eTxtSub ctrlSetTextColor [0.72, 0.98, 0.84, 0.96];
_eTxtSub ctrlShow false;

_display setVariable ["mdu_jamHudCtrls", _all];
_display setVariable ["mdu_jamHudRefs", [
    [_jBorder, _jBg, _jFill, _jTxtL, _jTxtR],
    [_eBorder, _eBg, _eFill, _eTxtL, _eTxtR, _eTxtSub],
    _wPx * _pxW,
    _x0, _yEdge, _pxW, _pxH, _barHpx, _gapPx, _isBottom, _corner, _scale
]];

[] call MDU_fnc_updateJammerHud;
