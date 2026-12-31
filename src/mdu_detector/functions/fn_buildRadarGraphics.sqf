/*
 * Author: Maxwa
 * Dynamically constructs the MDU Drone Detector (RD-1) UI on either
 * MDU_Detector_HUD (RscTitles) or MDU_Detector_Dialog (clickable interactive mode).
 *
 * Uses exact pixelW/pixelH aspect correction so the MW2-style semicircle radar
 * (and 360/N-UP modes) render as a true circle on all resolutions & aspect ratios.
 *
 * Arguments:
 * 0: Display <DISPLAY>
 * 1: Interactive Mode (clickable buttons) <BOOL>
 */

params [
    ["_display", displayNull, [displayNull]],
    ["_isInteractive", false, [false]]
];

if (isNull _display) exitWith {};

// Clean up any previously constructed MDU controls on this display (for live rebuilds)
private _oldCtrls = _display getVariable ["mdu_allCtrls", []];
{
    if (!isNull _x) then {ctrlDelete _x;};
} forEach _oldCtrls;

private _allCtrls = [];
private _mk = {
    params ["_cls", "_pos"];
    private _c = _display ctrlCreate [_cls, -1];
    _c ctrlSetPosition _pos;
    _c ctrlCommit 0;
    _allCtrls pushBack _c;
    _c
};

// Pixel-exact scaling (1080p virtual pixels scaled by resolution & CBA hudScale)
private _resH = (getResolution select 1) max 720;
private _scale = missionNamespace getVariable ["mdu_detector_hudScale", 1.0];
private _px = (_resH / 1080) * _scale;
private _pxW = _px * pixelW;
private _pxH = _px * pixelH;

private _modeName = mdu_det_modes param [mdu_det_modeIdx, "ARC"];
private _isArc = (_modeName == "ARC");
private _camShown = mdu_det_camOpen && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]};

// Dimensions in virtual 1080p pixels
private _panelWpx   = 312;
private _headerHpx  = 24;
private _canvasHpx  = if (_isArc) then {176} else {276};
private _statusHpx  = 24;
private _footerHpx  = if (_isInteractive) then {30} else {18};
private _panelHpx   = _headerHpx + _canvasHpx + _statusHpx + _footerHpx;

private _camWpx     = _panelWpx;
private _camHdrHpx  = 22;
private _camFeedHpx = 175; // 304 x 171 inner feed = clean 16:9 widescreen aspect ratio
private _camFtrHpx  = if (_isInteractive) then {26} else {18};
private _camHpx     = _camHdrHpx + _camFeedHpx + _camFtrHpx;
private _camGapPx   = 6;

private _marginPx   = 18;
private _corner     = missionNamespace getVariable ["mdu_detector_hudCorner", "BOTTOM_RIGHT"];
private _useLayout  = (_corner == "LAYOUT_EDITOR");
private _isRight    = (_corner in ["BOTTOM_RIGHT", "TOP_RIGHT"]);
private _isBottom   = (_corner in ["BOTTOM_RIGHT", "BOTTOM_LEFT"]);
private _ewDockPx   = missionNamespace getVariable ["mdu_ew_dockHeightPx", 0];

private _x0 = if (_useLayout) then {
    profileNamespace getVariable ["igui_grid_mdu_hud_x", safeZoneX + safeZoneW - ((_panelWpx + _marginPx) * _pxW)]
} else {
    if (_isRight) then {
        safeZoneX + safeZoneW - ((_panelWpx + _marginPx) * _pxW)
    } else {
        safeZoneX + (_marginPx * _pxW)
    }
};

private _y0 = if (_useLayout) then {
    private _ly = profileNamespace getVariable ["igui_grid_mdu_hud_y", safeZoneY + safeZoneH - ((_panelHpx + _marginPx + _ewDockPx) * _pxH)];
    private _maxY = (safeZoneY + safeZoneH) - ((_panelHpx + _ewDockPx + 6) * _pxH);
    (_ly min _maxY) max (safeZoneY + 4 * _pxH)
} else {
    if (_isBottom) then {
        safeZoneY + safeZoneH - ((_panelHpx + _marginPx + _ewDockPx) * _pxH)
    } else {
        safeZoneY + (_marginPx * _pxH)
    }
};
if (_useLayout) then {
    missionNamespace setVariable ["mdu_det_lastLayoutX", profileNamespace getVariable ["igui_grid_mdu_hud_x", _x0]];
    missionNamespace setVariable ["mdu_det_lastLayoutY", profileNamespace getVariable ["igui_grid_mdu_hud_y", _y0]];
};

// Expose exact radar anchor X & bottom Y so unified EW status strips dock cleanly even when dragged in Arma Layout Editor!
missionNamespace setVariable ["mdu_det_radarX0", _x0];
missionNamespace setVariable ["mdu_det_radarBottomY", _y0 + (_panelHpx * _pxH)];

private _w = _panelWpx * _pxW;
private _h = _panelHpx * _pxH;

// ============================================================================
// 1. DEVICE BEZEL & HEADER
// ============================================================================
private _bgOuter = ["MDU_RscText", [_x0 - 2 * _pxW, _y0 - 2 * _pxH, _w + 4 * _pxW, _h + 4 * _pxH]] call _mk;
_bgOuter ctrlSetBackgroundColor (if (_isInteractive) then {[0.18, 0.55, 0.34, 0.85]} else {[0.10, 0.28, 0.18, 0.72]});

private _bgMain = ["MDU_RscText", [_x0, _y0, _w, _h]] call _mk;
_bgMain ctrlSetBackgroundColor [0.025, 0.055, 0.042, 0.90];

private _bgHeader = ["MDU_RscText", [_x0, _y0, _w, _headerHpx * _pxH]] call _mk;
_bgHeader ctrlSetBackgroundColor [0.045, 0.115, 0.080, 0.96];

private _ledCtrl = ["MDU_RscPicture", [_x0 + 6 * _pxW, _y0 + 6 * _pxH, 12 * _pxW, 12 * _pxH]] call _mk;
_ledCtrl ctrlSetText "\a3\ui_f\data\map\markers\military\dot_ca.paa";
_ledCtrl ctrlSetTextColor [0.22, 0.98, 0.48, 1];

private _hdrLeft = ["MDU_RscText", [_x0 + 21 * _pxW, _y0 + 1 * _pxH, 165 * _pxW, (_headerHpx - 2) * _pxH]] call _mk;
_hdrLeft ctrlSetFontHeight (17 * _pxH);
_hdrLeft ctrlSetTextColor [0.76, 0.98, 0.84, 1];
_hdrLeft ctrlSetText "MDU RD-1";

private _hdrRight = ["MDU_RscTextRight", [_x0 + 165 * _pxW, _y0 + 1 * _pxH, (_panelWpx - 172) * _pxW, (_headerHpx - 2) * _pxH]] call _mk;
_hdrRight ctrlSetFontHeight (16 * _pxH);
_hdrRight ctrlSetTextColor [0.58, 0.92, 0.72, 0.95];
_hdrRight ctrlSetText "500m | ARC";

// ============================================================================
// 2. RADAR CANVAS & VECTOR RINGS (MW2 SEMICIRCLE OR FULL 360)
// ============================================================================
private _yCanvas = _y0 + (_headerHpx * _pxH);
private _bgCanvas = ["MDU_RscText", [_x0 + 4 * _pxW, _yCanvas + 2 * _pxH, _w - 8 * _pxW, (_canvasHpx - 4) * _pxH]] call _mk;
_bgCanvas ctrlSetBackgroundColor [0.015, 0.042, 0.030, 0.95];

private _cx = _x0 + ((_panelWpx * 0.5) * _pxW);
private _cy = if (_isArc) then {
    _yCanvas + (152 * _pxH)
} else {
    _yCanvas + ((_canvasHpx * 0.5) * _pxH)
};
private _rPx = if (_isArc) then {122} else {110};
private _rx = _rPx * _pxW;
private _ry = _rPx * _pxH;

// Helper to draw a vector arc using crisp ST_LINE segments
// Clamps near-zero dx/dy because Arma ST_LINE hides controls with w==0 or h==0
private _radarGeomCtrls = [];
private _minDx = 0.65 * pixelW;
private _minDy = 0.65 * pixelH;
private _drawArc = {
    params ["_radFrac", "_startDeg", "_endDeg", "_steps", "_col"];
    private _stepDeg = (_endDeg - _startDeg) / _steps;
    for "_i" from 0 to (_steps - 1) do {
        private _a1 = _startDeg + (_i * _stepDeg);
        private _a2 = _a1 + _stepDeg;
        private _p1x = _cx + (sin _a1) * (_rx * _radFrac);
        private _p1y = _cy - (cos _a1) * (_ry * _radFrac);
        private _p2x = _cx + (sin _a2) * (_rx * _radFrac);
        private _p2y = _cy - (cos _a2) * (_ry * _radFrac);
        private _dx = _p2x - _p1x;
        private _dy = _p2y - _p1y;
        if (abs _dx < _minDx) then {_dx = if (_dx < 0) then {-_minDx} else {_minDx};};
        if (abs _dy < _minDy) then {_dy = if (_dy < 0) then {-_minDy} else {_minDy};};
        private _ln = ["MDU_RscLine", [_p1x, _p1y, _dx, _dy]] call _mk;
        _ln ctrlSetTextColor _col;
        _radarGeomCtrls pushBack _ln;
    };
};

// Outer (100%), Mid (66%), and Inner Danger (33%) range rings
if (_isArc) then {
    [1.00, -90, 90, 24, [0.22, 0.85, 0.48, 0.68]] call _drawArc;
    [0.66, -90, 90, 18, [0.18, 0.68, 0.40, 0.38]] call _drawArc;
    [0.33, -90, 90, 14, [0.90, 0.32, 0.22, 0.42]] call _drawArc;

    // Horizon baseline across bottom of semicircle (thin solid bar so it never culls)
    private _baseLn = ["MDU_RscText", [_cx - _rx, _cy - (0.6 * _pxH), _rx * 2, 1.3 * _pxH]] call _mk;
    _baseLn ctrlSetBackgroundColor [0.22, 0.85, 0.48, 0.65];
    _radarGeomCtrls pushBack _baseLn;

    // Vertical center bearing line (0 deg) as solid 1px bar
    private _sp0 = ["MDU_RscText", [_cx - (0.5 * _pxW), _cy - _ry, 1.1 * _pxW, _ry]] call _mk;
    _sp0 ctrlSetBackgroundColor [0.18, 0.66, 0.38, 0.32];
    _radarGeomCtrls pushBack _sp0;

    // Diagonal bearing spokes (-45, +45)
    {
        private _ex = _cx + (sin _x) * _rx;
        private _ey = _cy - (cos _x) * _ry;
        private _sp = ["MDU_RscLine", [_cx, _cy, _ex - _cx, _ey - _cy]] call _mk;
        _sp ctrlSetTextColor [0.18, 0.66, 0.38, 0.30];
        _radarGeomCtrls pushBack _sp;
    } forEach [-45, 45];
} else {
    [1.00, 0, 360, 32, [0.22, 0.85, 0.48, 0.68]] call _drawArc;
    [0.66, 0, 360, 24, [0.18, 0.68, 0.40, 0.38]] call _drawArc;
    [0.33, 0, 360, 16, [0.90, 0.32, 0.22, 0.42]] call _drawArc;

    // Horizontal & vertical crosshairs as crisp solid 1px bars
    private _hLn = ["MDU_RscText", [_cx - _rx, _cy - (0.5 * _pxH), _rx * 2, 1.1 * _pxH]] call _mk;
    _hLn ctrlSetBackgroundColor [0.18, 0.66, 0.38, 0.30];
    _radarGeomCtrls pushBack _hLn;
    private _vLn = ["MDU_RscText", [_cx - (0.5 * _pxW), _cy - _ry, 1.1 * _pxW, _ry * 2]] call _mk;
    _vLn ctrlSetBackgroundColor [0.18, 0.66, 0.38, 0.30];
    _radarGeomCtrls pushBack _vLn;
};

// Live radar sweep beam + soft ghost trail + active Scanner-tag bearing lock vector
private _sweepTrail = ["MDU_RscLine", [_cx, _cy, _minDx, -_ry]] call _mk;
_sweepTrail ctrlSetTextColor [0.24, 0.95, 0.56, 0.24];
_radarGeomCtrls pushBack _sweepTrail;

private _sweepLine = ["MDU_RscLine", [_cx, _cy, _minDx, -_ry]] call _mk;
_sweepLine ctrlSetTextColor [0.34, 1.00, 0.62, 0.74];
_radarGeomCtrls pushBack _sweepLine;

// High-contrast bearing lock vector drawn from center directly to your actively Scanner-tagged target!
private _tagLine = ["MDU_RscLine", [_cx, _cy, _minDx, -_ry]] call _mk;
_tagLine ctrlSetTextColor [1.0, 0.34, 0.28, 0.85];
_tagLine ctrlShow false;

// Clear radar-tier status badge inside the bottom of the radar canvas (only shown in TRI-2 / TRI-3+ / DF ARRAY!)
private _radarModeBanner = ["MDU_RscTextCenter", [_x0 + 8 * _pxW, _yCanvas + (_canvasHpx - 17) * _pxH, _w - 16 * _pxW, 15 * _pxH]] call _mk;
_radarModeBanner ctrlSetFontHeight (11.5 * _pxH);
_radarModeBanner ctrlSetTextColor [0.42, 0.98, 0.68, 0.92];
_radarModeBanner ctrlSetText "";
_radarModeBanner ctrlShow false;

// ============================================================================
// 2b. DIGITAL TSUKOROK RF SIGNAL METER (SOLO POCKET RD-1 VIEW — SAME 312px BOX!)
// ============================================================================
private _meterCtrls = [];
private _mTitleY = _yCanvas + (14 * _pxH);
private _mTitle = ["MDU_RscTextCenter", [_x0 + 10 * _pxW, _mTitleY, _w - 20 * _pxW, 24 * _pxH]] call _mk;
_mTitle ctrlSetFontHeight (19 * _pxH);
_mTitle ctrlSetTextColor [0.48, 0.94, 0.66, 0.95];
_mTitle ctrlSetText "CLEAR — NO RF SIGNALS";
_meterCtrls pushBack _mTitle;

// 12-Segment Tactical RF Strength Bar Graph (Green -> Amber -> Pulsing Red!)
private _mBarWpx = 276;
private _mBarX0  = _x0 + (((_panelWpx - _mBarWpx) * 0.5) * _pxW);
private _mBarY0  = _yCanvas + (44 * _pxH);
private _mBarHpx = 34;

private _mBarsBg = ["MDU_RscText", [_mBarX0 - 4 * _pxW, _mBarY0 - 4 * _pxH, (_mBarWpx + 8) * _pxW, (_mBarHpx + 8) * _pxH]] call _mk;
_mBarsBg ctrlSetBackgroundColor [0.008, 0.022, 0.016, 0.96];
_meterCtrls pushBack _mBarsBg;

private _mSegs = [];
private _segCount = 12;
private _segGapPx = 4;
private _segWpx   = (_mBarWpx - ((_segCount - 1) * _segGapPx)) / _segCount;
for "_s" from 0 to (_segCount - 1) do {
    private _sx = _mBarX0 + ((_s * (_segWpx + _segGapPx)) * _pxW);
    private _seg = ["MDU_RscText", [_sx, _mBarY0, _segWpx * _pxW, _mBarHpx * _pxH]] call _mk;
    _seg ctrlSetBackgroundColor [0.06, 0.14, 0.10, 0.75];
    _mSegs pushBack _seg;
    _meterCtrls pushBack _seg;
};

private _mMetric = ["MDU_RscTextCenter", [_x0 + 10 * _pxW, _yCanvas + (88 * _pxH), _w - 20 * _pxW, 20 * _pxH]] call _mk;
_mMetric ctrlSetFontHeight (15.5 * _pxH);
_mMetric ctrlSetTextColor [0.76, 0.98, 0.86, 0.95];
_mMetric ctrlSetText "0 RF CONTACTS  |  PASSIVE LISTEN";
_meterCtrls pushBack _mMetric;

private _mBands = ["MDU_RscTextCenter", [_x0 + 10 * _pxW, _yCanvas + (110 * _pxH), _w - 20 * _pxW, 18 * _pxH]] call _mk;
_mBands ctrlSetFontHeight (13 * _pxH);
_mBands ctrlSetTextColor [0.46, 0.86, 0.94, 0.88];
_mBands ctrlSetText "BANDS: SCANNING 433 / 915 / 2.4 / 5.8 GHz";
_meterCtrls pushBack _mBands;

private _mLockBg = ["MDU_RscText", [_x0 + 10 * _pxW, _yCanvas + (134 * _pxH), _w - 20 * _pxW, 30 * _pxH]] call _mk;
_mLockBg ctrlSetBackgroundColor [0.04, 0.08, 0.06, 0.92];
_meterCtrls pushBack _mLockBg;

private _mLockTxt = ["MDU_RscTextCenter", [_x0 + 12 * _pxW, _yCanvas + (139 * _pxH), _w - 24 * _pxW, 20 * _pxH]] call _mk;
_mLockTxt ctrlSetFontHeight (13.2 * _pxH);
_mLockTxt ctrlSetTextColor [0.96, 0.78, 0.34, 0.92];
_mLockTxt ctrlSetText "NO BEARING — SCAN (LPDA) / SQUAD / SENSOR BAG";
_meterCtrls pushBack _mLockTxt;

{_x ctrlShow false;} forEach _meterCtrls;

// 8 Rotating compass direction labels (N, NE, E, SE, S, SW, W, NW)
private _compassCtrls = [];
private _dirs = [
    ["N", 0], ["NE", 45], ["E", 90], ["SE", 135],
    ["S", 180], ["SW", 225], ["W", 270], ["NW", 315]
];
{
    _x params ["_lbl", "_deg"];
    private _c = ["MDU_RscTextCenter", [_cx - 14 * _pxW, _cy - 9 * _pxH, 28 * _pxW, 18 * _pxH]] call _mk;
    _c ctrlSetFontHeight (if (_lbl == "N") then {16 * _pxH} else {13.5 * _pxH});
    _c ctrlSetText _lbl;
    _c ctrlSetTextColor (if (_lbl == "N") then {[1.0, 0.78, 0.24, 1]} else {[0.62, 0.90, 0.72, 0.85]});
    _compassCtrls pushBack [_c, _lbl, _deg];
} forEach _dirs;

// 3 Range ring labels (Inner 33%, Mid 66%, Outer 100%) neatly aligned along the center axis
private _ringLbl1 = ["MDU_RscText", [_cx + 3 * _pxW, _cy - (_ry * 0.33) - 11 * _pxH, 48 * _pxW, 14 * _pxH]] call _mk;
_ringLbl1 ctrlSetFontHeight (11.5 * _pxH);
_ringLbl1 ctrlSetTextColor [0.96, 0.48, 0.38, 0.88];
_ringLbl1 ctrlSetText "165m";

private _ringLbl2 = ["MDU_RscText", [_cx + 3 * _pxW, _cy - (_ry * 0.66) - 11 * _pxH, 48 * _pxW, 14 * _pxH]] call _mk;
_ringLbl2 ctrlSetFontHeight (11.5 * _pxH);
_ringLbl2 ctrlSetTextColor [0.46, 0.88, 0.62, 0.85];
_ringLbl2 ctrlSetText "330m";

private _ringLbl3 = ["MDU_RscText", [_cx + 3 * _pxW, _cy - (_ry * 0.98) + 2 * _pxH, 52 * _pxW, 14 * _pxH]] call _mk;
_ringLbl3 ctrlSetFontHeight (11.5 * _pxH);
_ringLbl3 ctrlSetTextColor [0.68, 0.98, 0.78, 0.92];
_ringLbl3 ctrlSetText "500m";

private _ringLbls = [_ringLbl1, _ringLbl2, _ringLbl3];
{_radarGeomCtrls pushBack _x;} forEach _ringLbls;
{_radarGeomCtrls pushBack (_x select 0);} forEach _compassCtrls;

// 24 Pooled blip controls (halo ring + core icon) for zero-lag swarm rendering
private _blipCtrls = [];
for "_i" from 0 to 23 do {
    private _halo = ["MDU_RscPicture", [_cx, _cy, 18 * _pxW, 18 * _pxH]] call _mk;
    _halo ctrlSetText "\a3\ui_f\data\map\markers\military\circle_ca.paa";
    _halo ctrlSetTextColor [0.25, 0.92, 1.0, 0.85];
    _halo ctrlShow false;

    private _dot = ["MDU_RscPicture", [_cx, _cy, 11 * _pxW, 11 * _pxH]] call _mk;
    _dot ctrlSetText "\a3\ui_f\data\map\markers\military\dot_ca.paa";
    _dot ctrlSetTextColor [0.45, 0.98, 0.45, 0.95];
    _dot ctrlShow false;

    _blipCtrls pushBack [_dot, _halo];
};

// Player center chevron icon (drawn above grid & blips)
private _playerIcon = ["MDU_RscPicture", [_cx - 7 * _pxW, _cy - 7 * _pxH, 14 * _pxW, 14 * _pxH]] call _mk;
_playerIcon ctrlSetText "\a3\ui_f\data\map\markers\military\arrow2_ca.paa";
_playerIcon ctrlSetTextColor [0.32, 0.92, 1.0, 0.95];
_radarGeomCtrls pushBack _playerIcon;

// ============================================================================
// 3. STATUS BAR & FOOTER / CLICKABLE BUTTONS
// ============================================================================
private _yStatus = _yCanvas + (_canvasHpx * _pxH);
private _bgStatus = ["MDU_RscText", [_x0, _yStatus, _w, _statusHpx * _pxH]] call _mk;
_bgStatus ctrlSetBackgroundColor [0.038, 0.095, 0.068, 0.96];

private _statusLeft = ["MDU_RscText", [_x0 + 7 * _pxW, _yStatus + 2 * _pxH, 224 * _pxW, (_statusHpx - 4) * _pxH]] call _mk;
_statusLeft ctrlSetFontHeight (15.5 * _pxH);
_statusLeft ctrlSetTextColor [0.76, 0.98, 0.84, 1];
_statusLeft ctrlSetText "SCANNING... NO RF CONTACTS";

private _statusRight = ["MDU_RscTextRight", [_x0 + 226 * _pxW, _yStatus + 2 * _pxH, (_panelWpx - 233) * _pxW, (_statusHpx - 4) * _pxH]] call _mk;
_statusRight ctrlSetFontHeight (14.5 * _pxH);
_statusRight ctrlSetTextColor [0.48, 0.95, 0.64, 0.95];
_statusRight ctrlSetText "SND:ON";

private _yFooter = _yStatus + (_statusHpx * _pxH);
private _btnCtrls = createHashMap;

if (_isInteractive) then {
    private _bgBtn = ["MDU_RscText", [_x0, _yFooter, _w, _footerHpx * _pxH]] call _mk;
    _bgBtn ctrlSetBackgroundColor [0.025, 0.062, 0.045, 0.98];

    private _defs = [
        ["RNG", "RNG",  "Cycle radar range (250m / 500m / 1000m)", {[] call MDU_fnc_cycleRange;}],
        ["MOD", "MOD",  "Switch radar display (ARC / 360 / N-UP)", {[] call MDU_fnc_cycleMode;}],
        ["SND", "100%", "Cycle 3D audible beeps (Full / Half / Off)", {[] call MDU_fnc_toggleAudio;}],
        ["PWR", "PWR",  "Power detector ON / OFF",                 {[] call MDU_fnc_togglePower;}],
        ["CAM", "CAM",  "Toggle live PiP drone camera intercept",  {[] call MDU_fnc_toggleCam;}],
        ["CLS", "X",    "Close clickable panel (ESC / RCtrl+S)",   {closeDialog 0;}]
    ];

    private _padPx = 4;
    private _gapPx = 3;
    private _btnCount = count _defs;
    private _btnWpx = ((_panelWpx - (2 * _padPx) - ((_btnCount - 1) * _gapPx)) / _btnCount);

    {
        _x params ["_key", "_lbl", "_tip", "_code"];
        private _bx = _x0 + ((_padPx + _forEachIndex * (_btnWpx + _gapPx)) * _pxW);
        private _by = _yFooter + (3 * _pxH);
        private _btn = ["MDU_RscButton", [_bx, _by, _btnWpx * _pxW, (_footerHpx - 6) * _pxH]] call _mk;
        _btn ctrlSetFontHeight (14 * _pxH);
        _btn ctrlSetText _lbl;
        _btn ctrlSetTooltip _tip;
        _btn ctrlAddEventHandler ["ButtonClick", _code];
        _btnCtrls set [_key, _btn];
    } forEach _defs;
} else {
    private _bgFtr = ["MDU_RscText", [_x0, _yFooter, _w, _footerHpx * _pxH]] call _mk;
    _bgFtr ctrlSetBackgroundColor [0.020, 0.048, 0.036, 0.92];

    private _ftrTxt = ["MDU_RscTextCenter", [_x0 + 4 * _pxW, _yFooter + 1 * _pxH, _w - 8 * _pxW, (_footerHpx - 2) * _pxH]] call _mk;
    _ftrTxt ctrlSetFontHeight (12.5 * _pxH);
    _ftrTxt ctrlSetTextColor [0.46, 0.72, 0.56, 0.85];
    _ftrTxt ctrlSetText "RCtrl+S: MENU | RCtrl+A: CAM | RCtrl+B: SND";
};

// ============================================================================
// 4. OPTIONAL ON-DEMAND LIVE CAMERA INTERCEPT PANEL (PiP)
// ============================================================================
private _camCtrls = [];
if (_camShown) then {
    private _camAboveY = _y0 - ((_camHpx + _camGapPx) * _pxH);
    private _placeAbove = if (_useLayout) then {_camAboveY >= (safeZoneY + 4 * _pxH)} else {_isBottom};
    private _cy0 = if (_placeAbove) then {
        _camAboveY
    } else {
        _y0 + ((_panelHpx + _ewDockPx + _camGapPx) * _pxH)
    };
    private _cw = _camWpx * _pxW;
    private _ch = _camHpx * _pxH;

    private _camBorder = ["MDU_RscText", [_x0 - 2 * _pxW, _cy0 - 2 * _pxH, _cw + 4 * _pxW, _ch + 4 * _pxH]] call _mk;
    _camBorder ctrlSetBackgroundColor [0.16, 0.64, 0.82, 0.82];

    private _camBg = ["MDU_RscText", [_x0, _cy0, _cw, _ch]] call _mk;
    _camBg ctrlSetBackgroundColor [0.02, 0.045, 0.055, 0.94];

    private _camHdrBg = ["MDU_RscText", [_x0, _cy0, _cw, _camHdrHpx * _pxH]] call _mk;
    _camHdrBg ctrlSetBackgroundColor [0.04, 0.11, 0.14, 0.96];

    private _camHdr = ["MDU_RscText", [_x0 + 6 * _pxW, _cy0 + 1 * _pxH, _cw - 12 * _pxW, (_camHdrHpx - 2) * _pxH]] call _mk;
    _camHdr ctrlSetFontHeight (14.5 * _pxH);
    _camHdr ctrlSetTextColor [0.58, 0.94, 1.0, 1];
    _camHdr ctrlSetText "VIDEO INTERCEPT | SCANNING...";

    private _yFeed = _cy0 + (_camHdrHpx * _pxH);
    private _feedH = _camFeedHpx * _pxH;

    // Live PiP RTT feed (256x256 @ 16:9 = 4x fewer pixels than 512x512 -> massive FPS gain & authentic analog FPV look!)
    private _camPic = ["MDU_RscPicture", [_x0 + 4 * _pxW, _yFeed + 2 * _pxH, _cw - 8 * _pxW, _feedH - 4 * _pxH]] call _mk;
    _camPic ctrlSetText "#(argb,256,256,1)r2t(mdu_cam_rtt,1.78)";

    // Analog static / signal-noise veil over PiP
    private _camNoise = ["MDU_RscText", [_x0 + 4 * _pxW, _yFeed + 2 * _pxH, _cw - 8 * _pxW, _feedH - 4 * _pxH]] call _mk;
    _camNoise ctrlSetBackgroundColor [0.75, 0.82, 0.80, 0.08];

    // 3 subtle analog scanline bars that shift subtly when signal degrades
    private _scanBars = [];
    for "_s" from 0 to 2 do {
        private _bar = ["MDU_RscText", [_x0 + 4 * _pxW, _yFeed + ((24 + _s * 42) * _pxH), _cw - 8 * _pxW, 3 * _pxH]] call _mk;
        _bar ctrlSetBackgroundColor [0.85, 0.95, 0.92, 0.10];
        _scanBars pushBack _bar;
    };

    // Centered NO SIGNAL / WEAK SIGNAL overlay
    private _camOverlay = ["MDU_RscTextCenter", [_x0 + 8 * _pxW, _yFeed + ((_camFeedHpx * 0.40) * _pxH), _cw - 16 * _pxW, 26 * _pxH]] call _mk;
    _camOverlay ctrlSetFontHeight (18 * _pxH);
    _camOverlay ctrlSetTextColor [1.0, 0.35, 0.25, 0.95];
    _camOverlay ctrlSetText "NO VIDEO SIGNAL";

    private _yCamFtr = _yFeed + _feedH;
    private _camSigTxt = controlNull;

    if (_isInteractive) then {
        private _bPrev = ["MDU_RscButton", [_x0 + 4 * _pxW, _yCamFtr + 3 * _pxH, 68 * _pxW, (_camFtrHpx - 6) * _pxH]] call _mk;
        _bPrev ctrlSetFontHeight (13.5 * _pxH);
        _bPrev ctrlSetText "< PREV";
        _bPrev ctrlAddEventHandler ["ButtonClick", {[-1] call MDU_fnc_cycleChannel;}];

        _camSigTxt = ["MDU_RscTextCenter", [_x0 + 74 * _pxW, _yCamFtr + 3 * _pxH, 92 * _pxW, (_camFtrHpx - 6) * _pxH]] call _mk;
        _camSigTxt ctrlSetFontHeight (13.5 * _pxH);
        _camSigTxt ctrlSetTextColor [0.58, 0.94, 1.0, 0.95];
        _camSigTxt ctrlSetText "SIG: --%";

        private _bNext = ["MDU_RscButton", [_x0 + 168 * _pxW, _yCamFtr + 3 * _pxH, 68 * _pxW, (_camFtrHpx - 6) * _pxH]] call _mk;
        _bNext ctrlSetFontHeight (13.5 * _pxH);
        _bNext ctrlSetText "NEXT >";
        _bNext ctrlAddEventHandler ["ButtonClick", {[1] call MDU_fnc_cycleChannel;}];

        private _bOff = ["MDU_RscButton", [_x0 + 240 * _pxW, _yCamFtr + 3 * _pxH, 64 * _pxW, (_camFtrHpx - 6) * _pxH]] call _mk;
        _bOff ctrlSetFontHeight (13.5 * _pxH);
        _bOff ctrlSetText "CAM OFF";
        _bOff ctrlSetBackgroundColor [0.35, 0.08, 0.08, 0.92];
        _bOff ctrlAddEventHandler ["ButtonClick", {[] call MDU_fnc_toggleCam;}];
    } else {
        _camSigTxt = ["MDU_RscTextCenter", [_x0 + 4 * _pxW, _yCamFtr + 1 * _pxH, _cw - 8 * _pxW, (_camFtrHpx - 2) * _pxH]] call _mk;
        _camSigTxt ctrlSetFontHeight (12.5 * _pxH);
        _camSigTxt ctrlSetTextColor [0.52, 0.85, 0.95, 0.88];
        _camSigTxt ctrlSetText "RCtrl+Q/E: SWITCH CH | SIG: --%";
    };

    _camCtrls = [_camHdr, _camPic, _camNoise, _camOverlay, _camSigTxt, _scanBars, _yFeed, _camFeedHpx, _isInteractive];
};

// ============================================================================
// 5. DIALOG KEY HANDLER (Keep Right-Ctrl shortcuts working while Dialog is focused)
// ============================================================================
if (_isInteractive && {!(_display getVariable ["mdu_keyEhAdded", false])}) then {
    _display setVariable ["mdu_keyEhAdded", true];
    _display displayAddEventHandler ["KeyDown", {
        params ["", "_dik", "", "_ctrl"];
        if (_dik == 29) exitWith {mdu_det_lctrlDown = true; false};
        if (_dik == 157) exitWith {mdu_det_rctrlDown = true; false};
        if (!_ctrl) exitWith {false};
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {mdu_det_lctrlDown && {!mdu_det_rctrlDown}}) exitWith {false};

        switch (_dik) do {
            case 31: {closeDialog 0; playSound "MDU_UI_Click"; true};             // RCtrl + S
            case 32: {mdu_det_hudWasOpen = true; closeDialog 0; playSound "MDU_UI_Click"; true}; // RCtrl + D
            case 48: {[] call MDU_fnc_toggleAudio; true};                        // RCtrl + B
            case 30: {[] call MDU_fnc_toggleCam; true};                          // RCtrl + A
            case 16: {[-1] call MDU_fnc_cycleChannel; true};                     // RCtrl + Q
            case 18: {[1] call MDU_fnc_cycleChannel; true};                      // RCtrl + E
            default  {false};
        };
    }];
    _display displayAddEventHandler ["KeyUp", {
        params ["", "_dik"];
        if (_dik == 29) then {mdu_det_lctrlDown = false;};
        if (_dik == 157) then {mdu_det_rctrlDown = false;};
        false
    }];
};

// Store all dynamic handles on display for 20 Hz updater
_display setVariable ["mdu_allCtrls", _allCtrls];
_display setVariable ["mdu_geo", [_cx, _cy, _rx, _ry, _pxW, _pxH, _isArc, _modeName]];
_display setVariable ["mdu_uiRefs", [
    _ledCtrl, _hdrLeft, _hdrRight, _sweepLine, _sweepTrail,
    _compassCtrls, _ringLbls, _blipCtrls, _playerIcon,
    _statusLeft, _statusRight, _btnCtrls, _camCtrls,
    _tagLine, _radarModeBanner, _radarGeomCtrls,
    [_mTitle, _mBarsBg, _mSegs, _mMetric, _mBands, _mLockBg, _mLockTxt],
    _meterCtrls
]];
_display setVariable ["mdu_lastShownBlips", 24];
_display setVariable ["mdu_lastRadarView", -1];

// Immediately populate one frame so there is zero blank-frame flicker
[_display, _isInteractive] call MDU_fnc_updateDisplay;
