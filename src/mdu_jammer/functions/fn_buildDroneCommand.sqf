/*
 * Author: Maxwa
 * Dynamically builds and updates the clickable MDU Drone Swarm Command Panel (MDU_DroneCmd_Dialog).
 * Features:
 *   - Scope switcher: [ALL SWARM] vs [SINGLE SELECTED DRONE] + [LINK / VIEW CAM] 1-click jump!
 *   - Clickable 5-row Friendly & Hijacked Drone Roster with pagination (< PREV / NEXT >) so you can
 *     click ANY exact drone in the list to select it, inspect/toggle its Target Filter, or link its camera!
 *   - 5 live Target-Filter Checkmarks (Infantry, Light Veh, Heavy Armor, Helis/Air, Enemy Drones)
 *   - One-click orders: ESCORT ME, AIR-DEF CAP, HARD STRIKE (MAP), STRIKE SCOUT CAM,
 *     INTERCEPT LPDA, GUARD HERE, HOLD/FREE FIRE, MANUAL CONTROL
 */

params [["_disp", displayNull, [displayNull]]];
if (isNull _disp) exitWith {};

// Helper: query friendly/hijacked drones (1500m tactical quadcopters/UGVs, 6000m SATCOM for Fixed-Wing & Heavy Heli UAVs!)
private _getDrones = {
    private _pSide = side group player;
    private _raw = allUnitsUAV select {
        private _maxCmdR = if (_x isKindOf "Plane" || {(_x isKindOf "Helicopter") && {(sizeOf (typeOf _x)) >= 8}}) then {6000} else {1500};
        !isNull _x && {alive _x} && {!(_x getVariable ["mdu_jammed", false])} && {[_x] call MDU_fnc_isDrone} && {(player distance _x) <= _maxCmdR} && {
            private _s = side group _x;
            if (_s isEqualTo sideUnknown || {_s isEqualTo civilian}) then {
                _s = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
            };
            _s isEqualTo _pSide
        }
    };
    [_raw, [], {player distance _x}, "ASCEND"] call BIS_fnc_sortBy
};

if (isNil "mdu_cmd_rosterPage") then {mdu_cmd_rosterPage = 0;};
private _initDrones = call _getDrones;
private _curSel = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
if (isNull _curSel || {!alive _curSel} || {!(_curSel in _initDrones)}) then {
    private _conn = getConnectedUAV player;
    _curSel = if (!isNull _conn && {_conn in _initDrones}) then {
        _conn
    } else {
        if !(_initDrones isEqualTo []) then {_initDrones select 0} else {objNull}
    };
    mdu_cmd_selectedDrone = _curSel;
};
if (!isNull _curSel) then {
    private _dMask = _curSel getVariable ["mdu_ai_targetMask", []];
    if (_dMask isEqualType [] && {count _dMask >= 5}) then {
        mdu_cmd_targetMask = +_dMask;
    };
};

// Centered panel geometry (scales cleanly across 16:9, 21:9, 4K)
private _pw = safeZoneW * 0.50;
private _ph = safeZoneH * 0.64;
private _px = safeZoneX + (safeZoneW - _pw) * 0.5;
private _py = safeZoneY + (safeZoneH - _ph) * 0.5;
private _pad = safeZoneW * 0.010;
private _innerW = _pw - (2 * _pad);

// 1) Main backdrop + crisp top accent bar
private _bg = _disp ctrlCreate ["MDU_RscText", 94800];
_bg ctrlSetPosition [_px, _py, _pw, _ph];
_bg ctrlSetBackgroundColor [0.04, 0.07, 0.06, 0.94];
_bg ctrlCommit 0;

private _hdrBg = _disp ctrlCreate ["MDU_RscText", 94801];
_hdrBg ctrlSetPosition [_px, _py, _pw, safeZoneH * 0.046];
_hdrBg ctrlSetBackgroundColor [0.08, 0.22, 0.16, 0.98];
_hdrBg ctrlCommit 0;

private _accent = _disp ctrlCreate ["MDU_RscText", 94802];
_accent ctrlSetPosition [_px, _py + safeZoneH * 0.046, _pw, safeZoneH * 0.004];
_accent ctrlSetBackgroundColor [0.22, 0.88, 0.62, 0.95];
_accent ctrlCommit 0;

private _title = _disp ctrlCreate ["MDU_RscText", 94803];
_title ctrlSetPosition [_px + _pad, _py + safeZoneH * 0.006, _innerW - safeZoneW * 0.04, safeZoneH * 0.034];
_title ctrlSetFont "PuristaBold";
_title ctrlSetFontHeight (0.027 * safeZoneH);
_title ctrlSetTextColor [0.76, 0.98, 0.88, 1];
_title ctrlSetText "MDU DRONE SWARM COMMAND TERMINAL";
_title ctrlCommit 0;

private _btnClose = _disp ctrlCreate ["MDU_RscButton", 94804];
_btnClose ctrlSetPosition [_px + _pw - safeZoneW * 0.034, _py + safeZoneH * 0.006, safeZoneW * 0.028, safeZoneH * 0.034];
_btnClose ctrlSetText "X";
_btnClose ctrlSetBackgroundColor [0.36, 0.10, 0.10, 0.95];
_btnClose ctrlAddEventHandler ["ButtonClick", {closeDialog 0;}];
_btnClose ctrlCommit 0;

// 2) Scope Toggle Buttons + Quick [LINK / CAM] button
private _row1Y = _py + safeZoneH * 0.060;
private _gap1 = safeZoneW * 0.006;
private _wAll = _innerW * 0.37;
private _wOne = _innerW * 0.39;
private _wCam = _innerW - _wAll - _wOne - (2 * _gap1);

private _btnAll = _disp ctrlCreate ["MDU_RscButton", 94810];
_btnAll ctrlSetPosition [_px + _pad, _row1Y, _wAll, safeZoneH * 0.038];
_btnAll ctrlSetFontHeight (0.020 * safeZoneH);
_btnAll ctrlAddEventHandler ["ButtonClick", {
    mdu_cmd_uiAllSwarm = true;
    playSound "MDU_UI_Click";
    [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
}];
_btnAll ctrlCommit 0;

private _btnOne = _disp ctrlCreate ["MDU_RscButton", 94811];
_btnOne ctrlSetPosition [_px + _pad + _wAll + _gap1, _row1Y, _wOne, safeZoneH * 0.038];
_btnOne ctrlSetFontHeight (0.020 * safeZoneH);
_btnOne ctrlAddEventHandler ["ButtonClick", {
    mdu_cmd_uiAllSwarm = false;
    playSound "MDU_UI_Click";
    [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
}];
_btnOne ctrlCommit 0;

private _btnLink = _disp ctrlCreate ["MDU_RscButton", 94812];
_btnLink ctrlSetPosition [_px + _pad + _wAll + _wOne + (2 * _gap1), _row1Y, _wCam, safeZoneH * 0.038];
_btnLink ctrlSetFontHeight (0.019 * safeZoneH);
_btnLink ctrlSetBackgroundColor [0.10, 0.24, 0.34, 0.96];
_btnLink ctrlSetText "LINK / CAM";
_btnLink ctrlSetTooltip "Connect UAV Terminal to the selected drone (click again while linked to jump straight into its live camera!)";
_btnLink ctrlAddEventHandler ["ButtonClick", {
    private _sel = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
    if (isNull _sel || {!alive _sel}) exitWith {playSound "MDU_UI_Click";};
    playSound "MDU_UI_Click";
    if ((getConnectedUAV player) isEqualTo _sel) then {
        closeDialog 0;
        if (!isNull (gunner _sel)) then {
            player action ["SwitchToUAVGunner", _sel];
        } else {
            player action ["SwitchToUAVDriver", _sel];
        };
    } else {
        player connectTerminalToUAV _sel;
        [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
    };
}];
_btnLink ctrlCommit 0;

// 3) Clickable Live Friendly Drone Roster (5 clickable buttons + < PREV / NEXT > paging!)
private _rostHdrY = _row1Y + safeZoneH * 0.044;
private _rostHdr = _disp ctrlCreate ["MDU_RscText", 94813];
_rostHdr ctrlSetPosition [_px + _pad, _rostHdrY, _innerW * 0.72, safeZoneH * 0.024];
_rostHdr ctrlSetFont "PuristaSemiBold";
_rostHdr ctrlSetFontHeight (0.019 * safeZoneH);
_rostHdr ctrlSetTextColor [0.68, 0.92, 0.84, 0.95];
_rostHdr ctrlSetText "DRONE ROSTER (CLICK ANY DRONE TO SELECT INDIVIDUALLY):";
_rostHdr ctrlCommit 0;

private _btnPrev = _disp ctrlCreate ["MDU_RscButton", 94822];
_btnPrev ctrlSetPosition [_px + _pw - _pad - safeZoneW * 0.116, _rostHdrY, safeZoneW * 0.055, safeZoneH * 0.024];
_btnPrev ctrlSetFontHeight (0.017 * safeZoneH);
_btnPrev ctrlSetBackgroundColor [0.10, 0.16, 0.14, 0.95];
_btnPrev ctrlSetText "< PREV";
_btnPrev ctrlAddEventHandler ["ButtonClick", {
    mdu_cmd_rosterPage = ((missionNamespace getVariable ["mdu_cmd_rosterPage", 0]) - 1) max 0;
    playSound "MDU_UI_Click";
    [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
}];
_btnPrev ctrlCommit 0;

private _btnNext = _disp ctrlCreate ["MDU_RscButton", 94823];
_btnNext ctrlSetPosition [_px + _pw - _pad - safeZoneW * 0.056, _rostHdrY, safeZoneW * 0.056, safeZoneH * 0.024];
_btnNext ctrlSetFontHeight (0.017 * safeZoneH);
_btnNext ctrlSetBackgroundColor [0.10, 0.16, 0.14, 0.95];
_btnNext ctrlSetText "NEXT >";
_btnNext ctrlAddEventHandler ["ButtonClick", {
    mdu_cmd_rosterPage = (missionNamespace getVariable ["mdu_cmd_rosterPage", 0]) + 1;
    playSound "MDU_UI_Click";
    [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
}];
_btnNext ctrlCommit 0;

private _rostY = _rostHdrY + safeZoneH * 0.027;
private _rostH = safeZoneH * 0.165;
private _rostBg = _disp ctrlCreate ["MDU_RscText", 94814];
_rostBg ctrlSetPosition [_px + _pad, _rostY, _innerW, _rostH];
_rostBg ctrlSetBackgroundColor [0.02, 0.04, 0.04, 0.90];
_rostBg ctrlCommit 0;

for "_r" from 0 to 4 do {
    private _rb = _disp ctrlCreate ["MDU_RscButton", 94815 + _r];
    _rb ctrlSetPosition [_px + _pad + safeZoneW * 0.004, _rostY + safeZoneH * (0.005 + _r * 0.0315), _innerW - safeZoneW * 0.008, safeZoneH * 0.0285];
    _rb ctrlSetFont "PuristaMedium";
    _rb ctrlSetFontHeight (0.019 * safeZoneH);
    _rb ctrlAddEventHandler ["ButtonClick", {
        params ["_ctrl"];
        private _rowIdx = (ctrlIDC _ctrl) - 94815;
        private _shown = missionNamespace getVariable ["mdu_cmd_rosterPageDrones", []];
        if (_rowIdx >= 0 && {_rowIdx < count _shown}) then {
            private _picked = _shown select _rowIdx;
            if (!isNull _picked && {alive _picked}) then {
                mdu_cmd_selectedDrone = _picked;
                mdu_cmd_uiAllSwarm = false; // Clicking a specific drone immediately targets SINGLE (<Drone>)!
                private _dm = _picked getVariable ["mdu_ai_targetMask", []];
                if (_dm isEqualType [] && {count _dm >= 5}) then {
                    mdu_cmd_targetMask = +_dm;
                };
                playSound "MDU_UI_Click";
                [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
            };
        };
    }];
    _rb ctrlCommit 0;
};

// 4) 5 Interactive Target-Filter Checkmarks ("ENGAGE TARGET CLASSES")
private _fltLblY = _rostY + _rostH + safeZoneH * 0.012;
private _fltLbl = _disp ctrlCreate ["MDU_RscText", 94829];
_fltLbl ctrlSetPosition [_px + _pad, _fltLblY, _innerW, safeZoneH * 0.024];
_fltLbl ctrlSetFont "PuristaSemiBold";
_fltLbl ctrlSetFontHeight (0.020 * safeZoneH);
_fltLbl ctrlSetTextColor [0.94, 0.82, 0.30, 1];
_fltLbl ctrlSetText "TARGET FILTER (CLICK TO TOGGLE LIVE ON SELECTED DRONE / SWARM):";
_fltLbl ctrlCommit 0;

private _chkY = _fltLblY + safeZoneH * 0.027;
private _chkGap = safeZoneW * 0.005;
private _chkW = (_innerW - (4 * _chkGap)) / 5;

for "_i" from 0 to 4 do {
    private _cb = _disp ctrlCreate ["MDU_RscButton", 94830 + _i];
    _cb ctrlSetPosition [_px + _pad + (_i * (_chkW + _chkGap)), _chkY, _chkW, safeZoneH * 0.042];
    _cb ctrlSetFontHeight (0.0185 * safeZoneH);
    _cb ctrlAddEventHandler ["ButtonClick", {
        params ["_ctrl"];
        private _idx = (ctrlIDC _ctrl) - 94830;
        if (_idx >= 0 && {_idx < 5}) then {
            private _m = +(missionNamespace getVariable ["mdu_cmd_targetMask", [true, true, false, true, true]]);
            _m set [_idx, !(_m select _idx)];
            mdu_cmd_targetMask = _m;
            ["SET_MASK", missionNamespace getVariable ["mdu_cmd_uiAllSwarm", true], _m] call MDU_fnc_orderFriendlyDrones;
            [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
        };
    }];
    _cb ctrlCommit 0;
};

// 5) Tactical Order Buttons (2 rows x 4 buttons)
private _ordLblY = _chkY + safeZoneH * 0.052;
private _ordLbl = _disp ctrlCreate ["MDU_RscText", 94839];
_ordLbl ctrlSetPosition [_px + _pad, _ordLblY, _innerW, safeZoneH * 0.024];
_ordLbl ctrlSetFont "PuristaSemiBold";
_ordLbl ctrlSetFontHeight (0.020 * safeZoneH);
_ordLbl ctrlSetTextColor [0.42, 0.90, 0.98, 1];
_ordLbl ctrlSetText "TACTICAL SWARM ORDERS:";
_ordLbl ctrlCommit 0;

private _ordSpecs = [
    ["ESCORT ME",        "ESCORT",        [0.09, 0.25, 0.16, 0.95], "Follow your squad within 200m (Scout -> AR contacts, Gun/FPV -> Defend)"],
    ["AIR-DEF CAP",      "INTERCEPT_AIR", [0.08, 0.22, 0.28, 0.95], "High-altitude Anti-Drone / Anti-Heli CAP escort above your squad"],
    ["HARD STRIKE (MAP)","STRIKE_HARD",   [0.34, 0.16, 0.07, 0.95], "Click map -> drones fly directly there first, sweep matching targets, and HOVER if empty!"],
    ["STRIKE SCOUT CAM", "STRIKE_CAM",    [0.36, 0.11, 0.10, 0.95], "Hard Strike straight onto your captured Scout UAV / optics crosshair (Scout stays overhead!)"],
    ["INTERCEPT LPDA",   "INTERCEPT_TAG", [0.22, 0.12, 0.28, 0.95], "Vector immediately onto your active LPDA-tagged hostile drone, heli, or jammer"],
    ["GUARD HERE",       "GUARD",         [0.10, 0.18, 0.14, 0.95], "Hold and patrol current drone area"],
    ["HOLD / FREE FIRE", "HOLD_FIRE",     [0.24, 0.20, 0.07, 0.95], "Toggle Weapons Hold / Weapons Free without stopping flight"],
    ["MANUAL CONTROL",   "MANUAL",        [0.16, 0.16, 0.18, 0.95], "Pause autonomous AI for manual vanilla UAV Terminal flying"]
];

private _btnGap = safeZoneW * 0.006;
private _btnW = (_innerW - (3 * _btnGap)) / 4;
private _btnH = safeZoneH * 0.056;
private _rowA_Y = _ordLblY + safeZoneH * 0.028;
private _rowB_Y = _rowA_Y + _btnH + safeZoneH * 0.011;

{
    _x params ["_lbl", "_ordKey", "_col", "_tip"];
    private _r = floor (_forEachIndex / 4);
    private _c = _forEachIndex mod 4;
    private _bx = _px + _pad + (_c * (_btnW + _btnGap));
    private _by = if (_r == 0) then {_rowA_Y} else {_rowB_Y};

    private _b = _disp ctrlCreate ["MDU_RscButton", 94840 + _forEachIndex];
    _b ctrlSetPosition [_bx, _by, _btnW, _btnH];
    _b ctrlSetFontHeight (0.0195 * safeZoneH);
    _b ctrlSetText _lbl;
    _b ctrlSetTooltip _tip;
    _b ctrlSetBackgroundColor _col;
    _b ctrlAddEventHandler ["ButtonClick", {
        params ["_ctrl"];
        private _ordKeys = ["ESCORT", "INTERCEPT_AIR", "STRIKE_HARD", "STRIKE_CAM", "INTERCEPT_TAG", "GUARD", "HOLD_FIRE", "MANUAL"];
        private _ord = _ordKeys param [(ctrlIDC _ctrl) - 94840, "ESCORT"];
        private _all = missionNamespace getVariable ["mdu_cmd_uiAllSwarm", true];
        private _mask = +(missionNamespace getVariable ["mdu_cmd_targetMask", [true, true, false, true, true]]);
        if (_ord == "STRIKE_HARD") then {
            closeDialog 0;
            ["SET_MASK", _all, _mask] call MDU_fnc_orderFriendlyDrones;
            ["STRIKE_HARD", _all] call MDU_fnc_orderFriendlyDrones;
        } else {
            if (_ord == "STRIKE_CAM") then {
                private _cPos = missionNamespace getVariable ["mdu_cmd_camCrosshairASL", getPosASL player];
                closeDialog 0;
                ["SET_MASK", _all, _mask] call MDU_fnc_orderFriendlyDrones;
                ["STRIKE_CAM", _all, _cPos] call MDU_fnc_orderFriendlyDrones;
            } else {
                if !(_ord in ["MANUAL", "HOLD_FIRE"]) then {
                    ["SET_MASK", _all, _mask] call MDU_fnc_orderFriendlyDrones;
                };
                [_ord, _all] call MDU_fnc_orderFriendlyDrones;
                [uiNamespace getVariable ["MDU_DroneCmd_Dialog", displayNull]] call MDU_fnc_refreshDroneCmdUI;
            };
        };
    }];
    _b ctrlCommit 0;
} forEach _ordSpecs;

// 6) Footer telemetry line (captured crosshair grid + tip)
private _ftrY = _py + _ph - safeZoneH * 0.036;
private _ftr = _disp ctrlCreate ["MDU_RscText", 94855];
_ftr ctrlSetPosition [_px + _pad, _ftrY, _innerW, safeZoneH * 0.028];
_ftr ctrlSetFont "PuristaMedium";
_ftr ctrlSetFontHeight (0.0185 * safeZoneH);
_ftr ctrlSetTextColor [0.68, 0.80, 0.76, 0.95];
_ftr ctrlCommit 0;

// Live refresh helper (refreshes clickable roster rows, paging, selected highlight, scope & checkmarks!)
MDU_fnc_refreshDroneCmdUI = {
    params [["_d", displayNull, [displayNull]]];
    if (isNull _d) exitWith {};

    private _pSide = side group player;
    private _conn = getConnectedUAV player;
    private _rawD = allUnitsUAV select {
        private _maxCmdR = if (_x isKindOf "Plane" || {(_x isKindOf "Helicopter") && {(sizeOf (typeOf _x)) >= 8}}) then {6000} else {1500};
        !isNull _x && {alive _x} && {!(_x getVariable ["mdu_jammed", false])} && {[_x] call MDU_fnc_isDrone} && {(player distance _x) <= _maxCmdR} && {
            private _s = side group _x;
            if (_s isEqualTo sideUnknown || {_s isEqualTo civilian}) then {
                _s = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
            };
            _s isEqualTo _pSide
        }
    };
    private _drones = [_rawD, [], {player distance _x}, "ASCEND"] call BIS_fnc_sortBy;

    private _sel = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
    if (isNull _sel || {!alive _sel} || {!(_sel in _drones)}) then {
        _sel = if (!isNull _conn && {_conn in _drones}) then {_conn} else {if !(_drones isEqualTo []) then {_drones select 0} else {objNull}};
        mdu_cmd_selectedDrone = _sel;
    };

    private _all = missionNamespace getVariable ["mdu_cmd_uiAllSwarm", true];
    private _mask = missionNamespace getVariable ["mdu_cmd_targetMask", [true, true, false, true, true]];

    // Update Scope Buttons + Link/Cam Button
    private _cAll = _d displayCtrl 94810;
    private _cOne = _d displayCtrl 94811;
    private _cLnk = _d displayCtrl 94812;
    _cAll ctrlSetText format ["%1 ALL SWARM (%2)", if (_all) then {"[ON]"} else {""}, count _drones];
    _cAll ctrlSetBackgroundColor (if (_all) then {[0.12, 0.38, 0.24, 0.98]} else {[0.08, 0.11, 0.10, 0.85]});
    _cAll ctrlCommit 0;

    private _oneName = if (!isNull _sel) then {
        private _nm = getText (configOf _sel >> "displayName");
        if (count _nm > 16) then {_nm select [0, 16]} else {_nm}
    } else {"NONE"};
    _cOne ctrlSetText format ["%1 SINGLE: %2", if (!_all) then {"[ON]"} else {""}, _oneName];
    _cOne ctrlSetBackgroundColor (if (!_all) then {[0.10, 0.32, 0.38, 0.98]} else {[0.08, 0.11, 0.10, 0.85]});
    _cOne ctrlCommit 0;

    if (!isNull _sel && {_sel isEqualTo _conn}) then {
        _cLnk ctrlSetText "OPEN CAM";
        _cLnk ctrlSetBackgroundColor [0.12, 0.36, 0.42, 0.98];
    } else {
        _cLnk ctrlSetText "LINK DRONE";
        _cLnk ctrlSetBackgroundColor [0.10, 0.22, 0.30, 0.95];
    };
    _cLnk ctrlCommit 0;

    // Pagination math (5 clickable rows per page)
    private _maxPage = ((ceil ((count _drones) / 5)) - 1) max 0;
    private _page = ((missionNamespace getVariable ["mdu_cmd_rosterPage", 0]) min _maxPage) max 0;
    mdu_cmd_rosterPage = _page;
    private _startIdx = _page * 5;
    private _pageSlice = [];

    private _cHdr = _d displayCtrl 94813;
    _cHdr ctrlSetText format ["DRONE ROSTER (CLICK ROW TO PICK DRONE | PAGE %1/%2):", _page + 1, _maxPage + 1];
    _cHdr ctrlCommit 0;

    private _cPrev = _d displayCtrl 94822;
    private _cNext = _d displayCtrl 94823;
    _cPrev ctrlEnable (_page > 0);
    _cNext ctrlEnable (_page < _maxPage);

    // Update 5 Clickable Drone Roster Rows
    for "_r" from 0 to 4 do {
        private _rb = _d displayCtrl (94815 + _r);
        private _idx = _startIdx + _r;
        if (_drones isEqualTo []) then {
            if (_r == 0) then {
                _rb ctrlShow true;
                _rb ctrlEnable false;
                _rb ctrlSetBackgroundColor [0.06, 0.08, 0.08, 0.70];
                _rb ctrlSetTextColor [0.95, 0.65, 0.28, 1];
                _rb ctrlSetText "No friendly or hijacked drones active within 1500m.";
            } else {
                _rb ctrlShow false;
            };
        } else {
            if (_idx < count _drones) then {
                private _u = _drones select _idx;
                _pageSlice pushBack _u;
                private _dn = getText (configOf _u >> "displayName");
                private _st = if (_u getVariable ["mdu_ai_running", false]) then {_u getVariable ["mdu_ai_style", "AI"]} else {"MANUAL"};
                private _ord = _u getVariable ["mdu_ai_order", if (_u getVariable ["mdu_ai_running", false]) then {"GUARD"} else {"MANUAL"}];
                private _hf = if (_u getVariable ["mdu_ai_holdFire", false]) then {" [HOLD]"} else {""};
                private _isSel = (_u isEqualTo _sel);
                private _isConn = (_u isEqualTo _conn);
                private _pre = if (_isSel) then {"> "} else {"  "};
                private _lnkTag = if (_isConn) then {" [LINKED]"} else {""};
                private _altM = round (((getPosATL _u) select 2) max 0);

                _rb ctrlShow true;
                _rb ctrlEnable true;
                _rb ctrlSetText format ["%1#%2 %3  [%4 / %5%6]%7  |  %8m (ALT %9m)", _pre, _idx + 1, _dn, _st, _ord, _hf, _lnkTag, round (player distance _u), _altM];
                if (_isSel && {!_all}) then {
                    _rb ctrlSetBackgroundColor [0.10, 0.34, 0.26, 0.96];
                    _rb ctrlSetTextColor [0.90, 1.00, 0.94, 1];
                } else {
                    if (_isSel) then {
                        _rb ctrlSetBackgroundColor [0.08, 0.22, 0.18, 0.90];
                        _rb ctrlSetTextColor [0.68, 0.98, 0.84, 1];
                    } else {
                        _rb ctrlSetBackgroundColor [0.05, 0.08, 0.08, 0.82];
                        _rb ctrlSetTextColor [0.82, 0.88, 0.86, 0.92];
                    };
                };
            } else {
                _rb ctrlShow false;
            };
        };
        _rb ctrlCommit 0;
    };
    mdu_cmd_rosterPageDrones = _pageSlice;

    // Update 5 Target-Filter Checkmarks
    private _names = ["INFANTRY", "LIGHT VEH", "HEAVY ARMOR", "HELIS / AIR", "DRONES"];
    for "_i" from 0 to 4 do {
        private _cb = _d displayCtrl (94830 + _i);
        private _on = _mask param [_i, true];
        _cb ctrlSetText format ["[%1] %2", if (_on) then {"X"} else {" "}, _names select _i];
        _cb ctrlSetBackgroundColor (if (_on) then {[0.10, 0.34, 0.20, 0.96]} else {[0.10, 0.10, 0.11, 0.80]});
        _cb ctrlSetTextColor (if (_on) then {[0.88, 1.00, 0.90, 1]} else {[0.52, 0.56, 0.54, 0.85]});
        _cb ctrlCommit 0;
    };

    // Update Footer with captured camera crosshair coordinates!
    private _cASL = missionNamespace getVariable ["mdu_cmd_camCrosshairASL", getPosASL player];
    private _fromUav = missionNamespace getVariable ["mdu_cmd_camFromUav", false];
    private _cDist = round ((getPosASL player) distance2D _cASL);
    private _cGrid = mapGridPosition (ASLToAGL _cASL);
    private _fCtrl = _d displayCtrl 94855;
    _fCtrl ctrlSetText format [
        "%1 Crosshair: Grid %2 (%3m) | Connected drones obey orders (only manual piloting pauses AI) | ESC/RCtrl+O",
        if (_fromUav) then {"SCOUT CAM"} else {"OPTICS"},
        _cGrid,
        _cDist
    ];
    _fCtrl ctrlCommit 0;
};

[_disp] call MDU_fnc_refreshDroneCmdUI;
