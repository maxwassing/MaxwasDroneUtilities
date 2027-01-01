/*
 * Author: Maxwa
 * Builds the dedicated MDU C-UAS Optical CLU Viewfinder UI (RscOptics_MDU_CUAS)
 * with clean non-overlapping tactical layout (zero collision with Arma's top-right
 * weapon box or DUI Radar/Compass!), true-round 6.5-deg reticle, and instant
 * hide whenever exiting GUNNER optics view.
 *
 * Arguments:
 * 0: Optics Display <DISPLAY>
 */

params [["_disp", displayNull, [displayNull]]];
if (isNull _disp) exitWith {};

private _pxW = safeZoneW / 1280;
private _pxH = safeZoneH / 720;

private _sx = safeZoneX;
private _sy = safeZoneY;
private _sw = safeZoneW;
private _sh = safeZoneH;
private _cx = _sx + (_sw * 0.5);
private _cy = _sy + (_sh * 0.5);

private _allCtrls = [];

// 1) Subtle matte tactical CLU side trims + bottom telemetry bar (leaves top-center DUI compass & top-right weapon box 100% clear!)
private _botH = 62 * _pxH;
private _by0  = _sy + _sh - _botH;

private _sideW = 18 * _pxW;
private _sideL = _disp ctrlCreate ["RscText", 94905];
_sideL ctrlSetPosition [_sx, _sy, _sideW, _sh - _botH];
_sideL ctrlSetBackgroundColor [0.01, 0.02, 0.03, 0.52];
_sideL ctrlCommit 0;
_allCtrls pushBack _sideL;

private _sideR = _disp ctrlCreate ["RscText", 94906];
_sideR ctrlSetPosition [_sx + _sw - _sideW, _sy, _sideW, _sh - _botH];
_sideR ctrlSetBackgroundColor [0.01, 0.02, 0.03, 0.52];
_sideR ctrlCommit 0;
_allCtrls pushBack _sideR;

private _botBg = _disp ctrlCreate ["RscText", 94903];
_botBg ctrlSetPosition [_sx, _by0, _sw, _botH];
_botBg ctrlSetBackgroundColor [0.02, 0.04, 0.05, 0.84];
_botBg ctrlCommit 0;
_allCtrls pushBack _botBg;

private _botLine = _disp ctrlCreate ["RscText", 94904];
_botLine ctrlSetPosition [_sx, _by0 - (2 * _pxH), _sw, 2 * _pxH];
_botLine ctrlSetBackgroundColor [0.22, 0.80, 0.66, 0.78];
_botLine ctrlCommit 0;
_allCtrls pushBack _botLine;

// 2) True-square central C-UAS Optical Seeker Reticle (512x512 DXT5 .paa — guaranteed round on any aspect ratio!)
private _retH = _sh * 0.70;
private _retW = _retH * (pixelW / pixelH);
private _retPic = _disp ctrlCreate ["RscPicture", 94910];
_retPic ctrlSetText "\mdu_jammer\data\mdu_cuas_optics_ca.paa";
_retPic ctrlSetPosition [_cx - (_retW * 0.5), _cy - (_retH * 0.5) - (12 * _pxH), _retW, _retH];
_retPic ctrlSetTextColor [0.36, 0.96, 0.78, 0.88];
_retPic ctrlCommit 0;
_allCtrls pushBack _retPic;

// 3) Clean Floating Top-Left CLU System & Battery Telemetry Card (sits below DUI top compass, clear of weapon box!)
private _cardX = _sx + (30 * _pxW);
private _cardY = _sy + (42 * _pxH);
private _cardW = 290 * _pxW;
private _cardH = 88 * _pxH;

private _topLine = _disp ctrlCreate ["RscText", 94902];
_topLine ctrlSetPosition [_cardX - (2 * _pxW), _cardY, 3 * _pxW, _cardH];
_topLine ctrlSetBackgroundColor [0.22, 0.80, 0.66, 0.85];
_topLine ctrlCommit 0;
_allCtrls pushBack _topLine;

private _topBg = _disp ctrlCreate ["RscText", 94901];
_topBg ctrlSetPosition [_cardX + (1 * _pxW), _cardY, _cardW, _cardH];
_topBg ctrlSetBackgroundColor [0.02, 0.04, 0.05, 0.78];
_topBg ctrlCommit 0;
_allCtrls pushBack _topBg;

private _txtSys = _disp ctrlCreate ["RscText", 94911];
_txtSys ctrlSetFont "PuristaBold";
_txtSys ctrlSetFontHeight (15 * _pxH);
_txtSys ctrlSetPosition [_cardX + (10 * _pxW), _cardY + (6 * _pxH), _cardW - (16 * _pxW), 20 * _pxH];
_txtSys ctrlSetText "MDU C-UAS CLU-2  |  DAY  |  2.5x";
_txtSys ctrlSetTextColor [0.46, 0.98, 0.82, 0.98];
_txtSys ctrlCommit 0;
_allCtrls pushBack _txtSys;

private _txtHdg = _disp ctrlCreate ["RscText", 94912];
_txtHdg ctrlSetFont "PuristaMedium";
_txtHdg ctrlSetFontHeight (14 * _pxH);
_txtHdg ctrlSetPosition [_cardX + (10 * _pxW), _cardY + (28 * _pxH), _cardW - (16 * _pxW), 18 * _pxH];
_txtHdg ctrlSetText "HDG 000 N  |  EL +0 deg";
_txtHdg ctrlSetTextColor [0.84, 0.96, 0.92, 0.94];
_txtHdg ctrlCommit 0;
_allCtrls pushBack _txtHdg;

private _batTxt = _disp ctrlCreate ["RscText", 94913];
_batTxt ctrlSetFont "PuristaBold";
_batTxt ctrlSetFontHeight (14 * _pxH);
_batTxt ctrlSetPosition [_cardX + (10 * _pxW), _cardY + (50 * _pxH), _cardW - (16 * _pxW), 18 * _pxH];
_batTxt ctrlSetText "CLU BATTERY: 100%";
_batTxt ctrlSetTextColor [0.34, 0.98, 0.56, 0.96];
_batTxt ctrlCommit 0;
_allCtrls pushBack _batTxt;

private _batBarX = _cardX + (10 * _pxW);
private _batBarY = _cardY + (72 * _pxH);
private _batBarW = _cardW - (22 * _pxW);
private _batBg = _disp ctrlCreate ["RscText", 94914];
_batBg ctrlSetPosition [_batBarX, _batBarY, _batBarW, 7 * _pxH];
_batBg ctrlSetBackgroundColor [0.10, 0.16, 0.14, 0.90];
_batBg ctrlCommit 0;
_allCtrls pushBack _batBg;

private _batFill = _disp ctrlCreate ["RscText", 94915];
_batFill ctrlSetPosition [_batBarX, _batBarY, _batBarW, 7 * _pxH];
_batFill ctrlSetBackgroundColor [0.30, 0.96, 0.56, 0.96];
_batFill ctrlCommit 0;
_allCtrls pushBack _batFill;

// Bottom-left & Bottom-right compact floating cards (keeps bottom-center 100% open for @dui_gui squad radar!)
ctrlDelete _botBg;
ctrlDelete _botLine;
_allCtrls = _allCtrls - [_botBg, _botLine];

private _botCardH = 54 * _pxH;
private _botCardY = _sy + _sh - _botCardH - (14 * _pxH);
private _botCardW = 372 * _pxW;

private _botBgL = _disp ctrlCreate ["RscText", 94903];
_botBgL ctrlSetPosition [_sx + (30 * _pxW), _botCardY, _botCardW, _botCardH];
_botBgL ctrlSetBackgroundColor [0.02, 0.04, 0.05, 0.80];
_botBgL ctrlCommit 0;
_allCtrls pushBack _botBgL;

private _botBgR = _disp ctrlCreate ["RscText", 94907];
_botBgR ctrlSetPosition [_sx + _sw - (30 * _pxW) - _botCardW, _botCardY, _botCardW, _botCardH];
_botBgR ctrlSetBackgroundColor [0.02, 0.04, 0.05, 0.80];
_botBgR ctrlCommit 0;
_allCtrls pushBack _botBgR;

private _botLine = _disp ctrlCreate ["RscText", 94904];
_botLine ctrlSetPosition [_cx - (220 * _pxW), _sy + (42 * _pxH), 440 * _pxW, 2 * _pxH];
_botLine ctrlSetBackgroundColor [0.22, 0.80, 0.66, 0.85];
_botLine ctrlCommit 0;
_allCtrls pushBack _botLine;

private _seekBg = _disp ctrlCreate ["RscText", 94908];
_seekBg ctrlSetPosition [_cx - (220 * _pxW), _sy + (44 * _pxH), 440 * _pxW, 48 * _pxH];
_seekBg ctrlSetBackgroundColor [0.02, 0.04, 0.05, 0.80];
_seekBg ctrlCommit 0;
_allCtrls pushBack _seekBg;

// 4) Bottom-Left Canister | Top-Center Seeker & Lock Bar | Bottom-Right Envelope/Target
private _txtMag = _disp ctrlCreate ["RscText", 94920];
_txtMag ctrlSetFont "PuristaBold";
_txtMag ctrlSetFontHeight (15 * _pxH);
_txtMag ctrlSetPosition [_sx + (40 * _pxW), _botCardY + (6 * _pxH), _botCardW - (18 * _pxW), 20 * _pxH];
_txtMag ctrlSetText "MICRO FLAK [5.5m]  |  READY (1+1)";
_txtMag ctrlSetTextColor [0.98, 0.88, 0.44, 0.98];
_txtMag ctrlCommit 0;
_allCtrls pushBack _txtMag;

private _txtMagSub = _disp ctrlCreate ["RscText", 94921];
_txtMagSub ctrlSetFont "PuristaMedium";
_txtMagSub ctrlSetFontHeight (13 * _pxH);
_txtMagSub ctrlSetPosition [_sx + (40 * _pxW), _botCardY + (29 * _pxH), _botCardW - (18 * _pxW), 18 * _pxH];
_txtMagSub ctrlSetText "5.5m Proximity Airburst | Fiber-Optic Capable";
_txtMagSub ctrlSetTextColor [0.70, 0.86, 0.80, 0.88];
_txtMagSub ctrlCommit 0;
_allCtrls pushBack _txtMagSub;

// Top-center Optical Seeker Status + Live Lock Progress Bar (100% clear of DUI top compass & bottom radar!)
private _seekTxt = _disp ctrlCreate ["RscStructuredText", 94922];
_seekTxt ctrlSetPosition [_cx - (214 * _pxW), _sy + (48 * _pxH), 428 * _pxW, 24 * _pxH];
_seekTxt ctrlCommit 0;
_allCtrls pushBack _seekTxt;

private _lkBarW = 380 * _pxW;
private _lkBarX = _cx - (_lkBarW * 0.5);
private _lkBarY = _sy + (75 * _pxH);
private _lkBg = _disp ctrlCreate ["RscText", 94923];
_lkBg ctrlSetPosition [_lkBarX, _lkBarY, _lkBarW, 9 * _pxH];
_lkBg ctrlSetBackgroundColor [0.08, 0.14, 0.12, 0.94];
_lkBg ctrlCommit 0;
_allCtrls pushBack _lkBg;

private _lkFill = _disp ctrlCreate ["RscText", 94924];
_lkFill ctrlSetPosition [_lkBarX, _lkBarY, 2 * _pxW, 9 * _pxH];
_lkFill ctrlSetBackgroundColor [0.28, 0.96, 0.56, 0.96];
_lkFill ctrlCommit 0;
_allCtrls pushBack _lkFill;

// Bottom-right Target Range / Envelope Info (2 clean non-clipping lines!)
private _txtTgt1 = _disp ctrlCreate ["RscStructuredText", 94925];
_txtTgt1 ctrlSetPosition [_sx + _sw - (30 * _pxW) - _botCardW + (8 * _pxW), _botCardY + (6 * _pxH), _botCardW - (18 * _pxW), 21 * _pxH];
_txtTgt1 ctrlCommit 0;
_allCtrls pushBack _txtTgt1;

private _txtTgt2 = _disp ctrlCreate ["RscStructuredText", 94926];
_txtTgt2 ctrlSetPosition [_sx + _sw - (30 * _pxW) - _botCardW + (8 * _pxW), _botCardY + (29 * _pxH), _botCardW - (18 * _pxW), 21 * _pxH];
_txtTgt2 ctrlCommit 0;
_allCtrls pushBack _txtTgt2;

_disp setVariable ["mdu_cuasOpticsShown", true];
_disp setVariable ["mdu_cuasOpticsRefs", [
    _allCtrls, _topLine, _botLine, _retPic,
    _txtSys, _txtHdg, _batTxt, _batFill, _batBarX, _batBarY, _batBarW,
    _txtMag, _txtMagSub, _seekTxt, _lkFill, _lkBarX, _lkBarY, _lkBarW, _txtTgt1, _txtTgt2,
    _pxW, _pxH
]];

[_disp] call MDU_fnc_updateCuasOptics;
