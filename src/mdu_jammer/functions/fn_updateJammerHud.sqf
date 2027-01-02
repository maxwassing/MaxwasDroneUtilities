/*
 * Author: Maxwa
 * Updates the unified EW Status Strips docked DIRECTLY UNDER the MDU Drone Radar
 * in the exact same screen corner (Amber = Jammer Backpack, Cyan = MDU EW Gun).
 * Automatically shifts the Radar HUD cleanly when strips appear/disappear so nothing ever overlaps!
 */

if (!hasInterface || {isNull player}) exitWith {};

private _isSmart = missionNamespace getVariable ["mdu_jam_smartMode", false];
private _smartTx = _isSmart && {diag_tickTime < (missionNamespace getVariable ["mdu_jam_smartTxUntil", 0])};
private _showBag = (alive player) && {[player] call MDU_fnc_hasJammerBag} && {mdu_jam_active || _isSmart || {missionNamespace getVariable ["mdu_det_hudOpen", false]}};
private _showEsd = (alive player) && {[currentWeapon player] call MDU_fnc_isEwGun};
private _showCuas = (alive player) && {(currentWeapon player) == "MDU_Launcher_CUAS"} && {cameraView != "GUNNER"};
private _roleNow = missionNamespace getVariable ["mdu_esd_activeRole", "SCANNER"];
private _lastPing = missionNamespace getVariable ["mdu_det_lastPing", []];
private _hasLivePing = (count _lastPing >= 6) && {!isNull (_lastPing select 0)} && {alive (_lastPing select 0)} && {diag_tickTime < (_lastPing select 1)};
// Keep the compact 2-line Scanner Ping readout visible even if player switches back to their shotgun!
private _showPingOnly = (!_showEsd) && {!_showCuas} && {(alive player)} && {_hasLivePing} && {!(missionNamespace getVariable ["mdu_det_hudOpen", false])};
private _showEsdCard = _showEsd || _showCuas || _showPingOnly;
private _isTwoLineEsd = (_showEsd && {_roleNow == "SCANNER"}) || _showCuas || _showPingOnly;
private _esdHpx = if (_isTwoLineEsd) then {44} else {26};

private _layer = "MDU_Jammer_HudLayer" call BIS_fnc_rscLayer;

// Calculate dock space needed underneath the radar (dynamically adapts to 1-line or 2-line Scanner Telemetry Card!)
private _neededDockPx = 0;
if (_showBag) then {_neededDockPx = _neededDockPx + 30;};
if (_showEsdCard) then {_neededDockPx = _neededDockPx + _esdHpx + 4;};
if (_neededDockPx > 0) then {_neededDockPx = _neededDockPx + 2;};

if (_neededDockPx != (missionNamespace getVariable ["mdu_ew_dockHeightPx", 0])) then {
    missionNamespace setVariable ["mdu_ew_dockHeightPx", _neededDockPx];
    if (!isNil "MDU_fnc_rebuildHudIfOpen") then {
        [] call MDU_fnc_rebuildHudIfOpen;
    };
};

if (!_showBag && {!_showEsdCard}) exitWith {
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

// Rebuild if user changed radar corner, scale, Arma Layout Editor position, or old HUD refs lack _eTxtSub
private _curCorner = missionNamespace getVariable ["mdu_detector_hudCorner", "BOTTOM_RIGHT"];
private _layoutMoved = (_curCorner == "LAYOUT_EDITOR") && {
    (abs ((profileNamespace getVariable ["igui_grid_mdu_hud_x", _x0]) - _x0) > 0.001) ||
    {abs ((profileNamespace getVariable ["igui_grid_mdu_hud_y", _yEdge]) - _yEdge) > 0.001}
};
if (
    (count _eCtrls < 6) ||
    {_builtCorner != _curCorner} ||
    {_builtScale != (missionNamespace getVariable ["mdu_detector_hudScale", 1.0])} ||
    {_layoutMoved}
) exitWith {
    [_disp] call MDU_fnc_buildJammerHud;
};

_jCtrls params ["_jBorder", "_jBg", "_jFill", "_jTxtL", "_jTxtR"];
_eCtrls params ["_eBorder", "_eBg", "_eFill", "_eTxtL", "_eTxtR", "_eTxtSub"];

private _radarOpen = (missionNamespace getVariable ["mdu_det_hudOpen", false]) || {!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])};

// Compute exact Y positions of the 1 or 2 strips (always directly below Radar in the same corner!)
private _slot1Y = 0; // Top strip (Jammer Backpack if both shown)
private _slot2Y = 0; // Bottom strip (MDU EW Gun / Scanner Telemetry Card)

if (_isBottom) then {
    if (_showBag && {_showEsdCard}) then {
        _slot2Y = _yEdge - (_esdHpx * _pxH);
        _slot1Y = _slot2Y - ((_barHpx + _gapPx) * _pxH);
    } else {
        if (_showEsdCard) then {
            _slot2Y = _yEdge - (_esdHpx * _pxH);
            _slot1Y = _slot2Y;
        } else {
            _slot1Y = _yEdge - (_barHpx * _pxH);
            _slot2Y = _slot1Y;
        };
    };
} else {
    private _topStart = if (_radarOpen) then {
        (missionNamespace getVariable ["mdu_det_radarBottomY", _yEdge]) + (4 * _pxH)
    } else {
        _yEdge
    };
    private _totalH = (if (_showBag) then {_barHpx} else {0}) + (if (_showEsdCard) then {_esdHpx} else {0}) + (if (_showBag && _showEsdCard) then {_gapPx} else {0});
    private _maxTop = (safeZoneY + safeZoneH) - ((_totalH + 6) * _pxH);
    _topStart = (_topStart min _maxTop) max (safeZoneY + 4 * _pxH);
    _slot1Y = _topStart;
    _slot2Y = if (_showBag) then {_topStart + ((_barHpx + _gapPx) * _pxH)} else {_topStart};
};

// 1) Jammer Backpack Strip (Amber/Orange accent — shows live % or green INF if Unlimited!)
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

    private _unlimBag = missionNamespace getVariable ["mdu_jammer_bagUnlimitedBattery", false];
    private _bagObj = backpackContainer player;
    private _charge = if (_unlimBag) then {100} else {if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100}};
    private _spares = {_x in ["ACE_UAVBattery", "MDU_Battery"]} count ((items player) + (magazines player));
    private _ranges = [
        missionNamespace getVariable ["mdu_jammer_lowRange", 50],
        missionNamespace getVariable ["mdu_jammer_medRange", 100],
        missionNamespace getVariable ["mdu_jammer_highRange", 200]
    ];
    private _labels = ["LOW", "MED", "HIGH"];

    private _radCur = round (_ranges select mdu_jam_powerIdx);
    private _txActive = mdu_jam_active || _smartTx;
    if (mdu_jam_active) then {
        _jTxtL ctrlSetText format ["JAMMER %1 %2m", _labels select mdu_jam_powerIdx, _radCur];
        _jTxtL ctrlSetTextColor [1.0, 0.86, 0.44, 1];
        _jBorder ctrlSetBackgroundColor [0.92, 0.56, 0.14, 0.90];
    } else {
        if (_smartTx) then {
            private _pulse = 0.55 + 0.45 * abs (sin (diag_tickTime * 360));
            _jTxtL ctrlSetText format ["JAMMER AUTO-TX %1m!", _radCur];
            _jTxtL ctrlSetTextColor [1.0, 0.78, 0.24, 1];
            _jBorder ctrlSetBackgroundColor [1.0, 0.48, 0.12, _pulse];
        } else {
            if (_isSmart) then {
                _jTxtL ctrlSetText format ["JAMMER SMART (%1m STBY)", _radCur];
                _jTxtL ctrlSetTextColor [0.46, 0.94, 1.0, 0.95];
                _jBorder ctrlSetBackgroundColor [0.18, 0.74, 0.88, 0.82];
            } else {
                _jTxtL ctrlSetText format ["JAMMER OFF (%1)", _labels select mdu_jam_powerIdx];
                _jTxtL ctrlSetTextColor [0.72, 0.62, 0.48, 0.85];
                _jBorder ctrlSetBackgroundColor [0.42, 0.30, 0.14, 0.65];
            };
        };
    };
    _jTxtR ctrlSetText (if (_unlimBag) then {"INF"} else {format ["%1%% (%2B)", round _charge, _spares]});

    private _frac = ((_charge / 100) max 0.005) min 1;
    _jFill ctrlSetPosition [_x0, _slot1Y + ((_barHpx - 4) * _pxH), (_maxBarW * _frac) max (1 * _pxW), 4 * _pxH];
    _jFill ctrlCommit 0;

    private _barCol = if (_unlimBag) then {
        [0.36, 0.98, 0.56, 0.95]
    } else {
        if (_charge < 15) then {
            [1.0, 0.22, 0.18, 0.45 + 0.55 * abs (sin (diag_tickTime * 360))]
        } else {
            if (_isSmart && {!_smartTx}) then {
                [0.34, 0.86, 0.96, 0.85]
            } else {
                if (!_txActive) then {
                    [0.62, 0.46, 0.22, 0.72]
                } else {
                    if (_charge < 40) then {[1.0, 0.68, 0.16, 0.96]} else {[0.98, 0.76, 0.22, 0.96]}
                }
            }
        }
    };
    _jFill ctrlSetBackgroundColor _barCol;
    _jTxtR ctrlSetTextColor _barCol;
};

// 2) MDU EW Spectrum Gun / Tactical Scanner Telemetry Card (1-line or 2-line!)
{_x ctrlShow _showEsdCard;} forEach _eCtrls;
if (_showEsdCard) then {
    _eBorder ctrlSetPosition [_x0 - 2 * _pxW, _slot2Y - 1 * _pxH, _maxBarW + 4 * _pxW, (_esdHpx + 2) * _pxH];
    _eBorder ctrlCommit 0;
    _eBg ctrlSetPosition [_x0, _slot2Y, _maxBarW, _esdHpx * _pxH];
    _eBg ctrlCommit 0;
    _eTxtL ctrlSetPosition [_x0 + 6 * _pxW, _slot2Y + 2 * _pxH, 252 * _pxW, 19 * _pxH];
    _eTxtL ctrlCommit 0;
    _eTxtR ctrlSetPosition [_x0 + 258 * _pxW, _slot2Y + 2 * _pxH, 48 * _pxW, 19 * _pxH];
    _eTxtR ctrlCommit 0;
    _eTxtSub ctrlShow _isTwoLineEsd;
    if (_isTwoLineEsd) then {
        _eTxtSub ctrlSetPosition [_x0 + 6 * _pxW, _slot2Y + 21 * _pxH, 300 * _pxW, 18 * _pxH];
        _eTxtSub ctrlCommit 0;
    };

    private _unlimGun = missionNamespace getVariable ["mdu_jammer_gunUnlimitedBattery", false];

    if (_showCuas) then {
        // MDU C-UAS Optical Interceptor Launcher status card (optics-only CLU + MDU_Battery shot charge!)
        private _minRng = round (missionNamespace getVariable ["mdu_jammer_cuasMinRange", 30]);
        private _maxRng = round (missionNamespace getVariable ["mdu_jammer_cuasRange", 1000]);
        private _empRad = round (missionNamespace getVariable ["mdu_jammer_cuasEmpRadius", 100]);
        private _loaded = player ammo "MDU_Launcher_CUAS";
        private _spares = {_x in ["MDU_Mag_CUAS_Micro", "MDU_Mag_CUAS_EMP", "MDU_Mag_CUAS_Swarm"]} count (magazines player);
        private _unlimClu = missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false];
        private _cluChg = if (_unlimClu) then {100} else {round (missionNamespace getVariable ["mdu_cuas_cluCharge", 0])};
        private _cluStr = if (_unlimClu) then {"INF"} else {format ["%1%%", _cluChg]};
        private _curMag = (secondaryWeaponMagazine player) param [0, "MDU_Mag_CUAS_Micro"];
        private _magMeta = switch (_curMag) do {
            case "MDU_Mag_CUAS_EMP":   {[format ["EMP %1m", _empRad], format ["%1m Non-Lethal RF EMP (FALL)", _empRad]]};
            case "MDU_Mag_CUAS_Swarm": {["SWARM 18m", "18m Triple-Burst Anti-Swarm Flak"]};
            default                    {["MICRO",     "5.5m Proximity Airburst Flak"]};
        };
        _magMeta params ["_magTag", "_magDesc"];

        private _cTgt   = missionNamespace getVariable ["mdu_cuas_target", objNull];
        private _cProg  = missionNamespace getVariable ["mdu_cuas_lockProg", 0];
        private _cLock  = missionNamespace getVariable ["mdu_cuas_locked", false];
        private _cDist  = round (missionNamespace getVariable ["mdu_cuas_dist", 0]);
        private _denied = diag_tickTime < (missionNamespace getVariable ["mdu_cuas_lockDenyUntil", 0]);

        _eTxtR ctrlSetText format ["%1+%2", _loaded, _spares];
        _eTxtR ctrlSetTextColor (
            if (_loaded == 0 && {_spares == 0}) then {
                [1.0, 0.24, 0.20, 1]
            } else {
                if (_loaded == 0) then {[1.0, 0.72, 0.22, 1]} else {[0.42, 0.98, 0.62, 1]}
            }
        );

        if (_cluChg <= 0) then {
            _eBorder ctrlSetBackgroundColor [0.96, 0.42, 0.14, 0.94];
            _eTxtL ctrlSetText format ["CUAS [%1] | CLU NO BATTERY", _magTag];
            _eTxtL ctrlSetTextColor [1.00, 0.56, 0.24, 1];
            _eTxtSub ctrlSetText "RCtrl+T / Scroll: Load MDU Battery (Dumbfire OK)";
            _eTxtSub ctrlSetTextColor [1.00, 0.84, 0.62, 0.95];
            _eFill ctrlSetBackgroundColor [0.96, 0.34, 0.16, 0.90];
            _cProg = 0.02;
        } else {
        if (_denied && {!_cLock}) then {
            _eBorder ctrlSetBackgroundColor [1.00, 0.24, 0.20, 0.96];
            _eTxtL ctrlSetText format ["CUAS [%1] — OPTICAL LOCK REQUIRED!", _magTag];
            _eTxtL ctrlSetTextColor [1.00, 0.36, 0.28, 1];
            _eTxtSub ctrlSetText "Look through CLU sight until 100% LOCK before firing";
            _eTxtSub ctrlSetTextColor [1.00, 0.76, 0.70, 0.96];
            _eFill ctrlSetBackgroundColor [1.00, 0.26, 0.20, 0.96];
        } else {
            if (!isNull _cTgt && {alive _cTgt}) then {
                private _cName = getText (configOf _cTgt >> "displayName");
                private _cAlt  = round (((getPosATL _cTgt) select 2) max 0);
                if (_cLock) then {
                    private _isPre = missionNamespace getVariable ["mdu_cuas_arPreLocked", false];
                    private _lkLbl = if (_isPre) then {"PRE-LOCK"} else {"LOCKED"};
                    _eBorder ctrlSetBackgroundColor [0.20, 0.96, 0.44, 0.96];
                    _eTxtL ctrlSetText (if (_loaded > 0) then {format ["%1 [%2] — FIRE! %3", _lkLbl, _magTag, _cName]} else {format ["%1 (RELOAD!) %2", _lkLbl, _cName]});
                    _eTxtL ctrlSetTextColor [0.32, 1.00, 0.50, 1];
                    _eTxtSub ctrlSetText format ["%1m | ALT %2m | CLU %3 | %4", _cDist, _cAlt, _cluStr, _magDesc];
                    _eTxtSub ctrlSetTextColor [0.84, 1.00, 0.88, 0.96];
                    _eFill ctrlSetBackgroundColor [0.26, 0.98, 0.48, 0.96];
                } else {
                    private _midDeny = diag_tickTime < (missionNamespace getVariable ["mdu_cuas_midLockDenyUntil", 0]);
                    _eBorder ctrlSetBackgroundColor (if (_midDeny) then {[1.00, 0.28, 0.18, 0.96]} else {[0.96, 0.66, 0.16, 0.92]});
                    _eTxtL ctrlSetText (if (_midDeny) then {format ["HOLD FIRE — LOCKING %1%%!", round (_cProg * 100)]} else {format ["LOCKING %1%% [%2] — %3", round (_cProg * 100), _magTag, _cName]});
                    _eTxtL ctrlSetTextColor (if (_midDeny) then {[1.00, 0.42, 0.26, 1]} else {[1.00, 0.84, 0.34, 1]});
                    _eTxtSub ctrlSetText format ["%1m | ALT %2m | CLU %3 | Wait for 100%% LOCK (or aim away for dumbfire)", _cDist, _cAlt, _cluStr];
                    _eTxtSub ctrlSetTextColor [0.96, 0.90, 0.72, 0.94];
                    _eFill ctrlSetBackgroundColor [0.98, 0.72, 0.18, 0.96];
                };
            } else {
                _eBorder ctrlSetBackgroundColor [0.22, 0.62, 0.88, 0.86];
                _eTxtL ctrlSetText format ["CUAS [%1] | CLU %2 | %3-%4m", _magTag, _cluStr, _minRng, _maxRng];
                _eTxtL ctrlSetTextColor [0.76, 0.92, 1.00, 1];
                _eTxtSub ctrlSetText format ["Look in optics (RMB) to lock | %1", _magDesc];
                _eTxtSub ctrlSetTextColor [0.62, 0.82, 0.94, 0.88];
                _eFill ctrlSetBackgroundColor [0.26, 0.68, 0.94, 0.80];
                _cProg = (_cluChg / 100) max 0.01;
            };
        };
        };

        private _clampedC = (_cProg max 0.005) min 1;
        _eFill ctrlSetPosition [_x0, _slot2Y + ((_esdHpx - 4) * _pxH), (_maxBarW * _clampedC) max (1 * _pxW), 4 * _pxH];
        _eFill ctrlCommit 0;
    } else {
    if (_showPingOnly) then {
        // Player switched back to their shotgun (no RD-1 open) -> keep sleek RF Ping readout live for configured duration!
        _lastPing params ["_pDrone", "_pExp", "_pAlly", "_pCol", "_pName", "_pRole", "", ["_pDur", 60]];
        private _rem = ceil ((_pExp - diag_tickTime) max 0);
        private _pDist = ((round (((player distance _pDrone) / 5))) * 5) max 5;
        private _pAlt = round (((getPosATL _pDrone) select 2) max 0);
        private _pBrg = round (player getDir _pDrone);
        private _pCard = [_pBrg] call MDU_fnc_getCompassDir;

        _eBorder ctrlSetBackgroundColor [0.22, 0.86, 0.62, 0.90];
        _eTxtL ctrlSetText format ["RF PING | [%1] %2 (%3)", _pAlly, _pName, _pRole];
        _eTxtL ctrlSetTextColor _pCol;
        _eTxtR ctrlSetText format ["%1s", _rem];
        _eTxtR ctrlSetTextColor [0.46, 0.98, 0.72, 1];
        _eTxtSub ctrlSetText format ["DIST %1m | ALT %2m | BRG %3 (%4)", _pDist, _pAlt, _pCard, _pBrg];
        _eTxtSub ctrlSetTextColor [0.86, 0.98, 0.92, 0.96];

        private _fracP = ((_rem / (_pDur max 5)) max 0.01) min 1;
        _eFill ctrlSetPosition [_x0, _slot2Y + ((_esdHpx - 4) * _pxH), (_maxBarW * _fracP) max (1 * _pxW), 4 * _pxH];
        _eFill ctrlSetBackgroundColor _pCol;
        _eFill ctrlCommit 0;
    } else {
        private _role = _roleNow;
        ([] call MDU_fnc_getGunPowerProfile) params ["", "_rMult", "", "_gPwrIdx"];
        private _boostMark = if (_gPwrIdx == 2) then {"+"} else {""};
        private _empRng = (round (((missionNamespace getVariable ["mdu_jammer_gunRange", 400]) * _rMult) / 5)) * 5;
        private _hijRng = (round (((missionNamespace getVariable ["mdu_hijack_range", 400]) * _rMult) / 5)) * 5;
        private _scnRng = (round (((missionNamespace getVariable ["mdu_detector_spectrumRange", 1600]) * _rMult) / 5)) * 5;
        private _dazRng = (round (((missionNamespace getVariable ["mdu_jammer_dazzlerRange", 300]) * _rMult) / 5)) * 5;

        private _dazGreenHud = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
        private _roleMeta = switch (_role) do {
            case "EMP_GUN":  {[format ["EMP %1%2", _empRng, _boostMark], [1.00, 0.65, 0.22, 1], [0.85, 0.48, 0.14, 0.88]]};
            case "HIJACKER": {[format ["HIJ %1%2", _hijRng, _boostMark], [0.36, 0.92, 1.00, 1], [0.16, 0.68, 0.92, 0.90]]};
            case "DAZZLER":  {[
                format ["LAZ %1%2", _dazRng, _boostMark],
                if (_dazGreenHud) then {[0.32, 1.00, 0.56, 1]} else {[0.62, 0.56, 1.00, 1]},
                if (_dazGreenHud) then {[0.14, 0.82, 0.42, 0.92]} else {[0.40, 0.32, 0.96, 0.94]}
            ]};
            case "SCANNER":  {[format ["SCN %1%2", _scnRng, _boostMark], [0.44, 0.98, 0.66, 1], [0.18, 0.66, 0.44, 0.88]]};
            default          {["NO ANT",                                 [0.92, 0.84, 0.42, 1], [0.55, 0.50, 0.22, 0.80]]};
        };
        _roleMeta params ["_rTag", "_rCol", "_bCol"];
        _eBorder ctrlSetBackgroundColor _bCol;

        private _batPct = round (missionNamespace getVariable ["mdu_jam_esdCharge", 100]);
        if (_unlimGun) then {
            _eTxtR ctrlSetText "INF";
            _eTxtR ctrlSetTextColor [0.36, 0.98, 0.56, 1];
        } else {
            _eTxtR ctrlSetText format ["%1%%", _batPct];
            _eTxtR ctrlSetTextColor (if (_batPct < 15) then {[1, 0.25, 0.20, 1]} else {[0.55, 0.94, 1.0, 1]});
        };

        private _aimInfo = missionNamespace getVariable ["mdu_esd_aimInfo", ["", 0, false]];
        _aimInfo params ["_infoTxt", "_barFrac", "_isTx"];
        private _scnDetail = missionNamespace getVariable ["mdu_esd_scnDetail", []];

        if (_role == "SCANNER" && {count _scnDetail >= 2}) then {
            _scnDetail params ["_subTxt", "_allyCol"];
            _eTxtL ctrlSetText format ["%1 | %2", _rTag, _infoTxt];
            _eTxtL ctrlSetTextColor _allyCol;
            _eTxtSub ctrlSetText _subTxt;
            _eTxtSub ctrlSetTextColor (if (_isTx) then {[1.0, 0.34, 0.24, 1]} else {[0.86, 0.98, 0.92, 0.96]});
            _eBorder ctrlSetBackgroundColor (if (_isTx) then {[0.32, 0.98, 0.56, 0.96]} else {_bCol});
        } else {
            if (_infoTxt == "") then {
                private _idle = switch (_role) do {
                    case "EMP_GUN":  {"Aim + LMB"};
                    case "HIJACKER": {"Aim + LMB"};
                    case "DAZZLER":  {"LMB: Optical Laser (Anti-Fiber)"};
                    case "SCANNER":  {"Hold LMB (1.5s): Scan"};
                    default          {"Scroll: Antenna"};
                };
                _eTxtL ctrlSetText format ["GUN %1 | %2", _rTag, _idle];
            } else {
                _eTxtL ctrlSetText format ["%1 | %2", _rTag, _infoTxt];
            };
            _eTxtL ctrlSetTextColor (if (_isTx) then {_rCol} else {[0.86, 0.96, 1.0, 1]});

            // Line 2 when holding Scanner but currently panned away from target: show active Ping Lock if any!
            if (_isTwoLineEsd) then {
                if (_hasLivePing) then {
                    _lastPing params ["_pDrone", "_pExp", "_pAlly", "_pCol", "_pName"];
                    private _rem = ceil ((_pExp - diag_tickTime) max 0);
                    private _pDist = ((round (((player distance _pDrone) / 5))) * 5) max 5;
                    private _pAlt = round (((getPosATL _pDrone) select 2) max 0);
                    private _pCard = [player getDir _pDrone] call MDU_fnc_getCompassDir;
                    _eTxtSub ctrlSetText format ["PING %1s: [%2] %3 | %4m A:%5m %6", _rem, _pAlly, _pName, _pDist, _pAlt, _pCard];
                    _eTxtSub ctrlSetTextColor _pCol;
                } else {
                    _eTxtSub ctrlSetText "Aim at RF peak -> Hold LMB 1.5s: Scan & Share AR Tag";
                    _eTxtSub ctrlSetTextColor [0.58, 0.84, 0.72, 0.85];
                };
            };
        };

        private _clamped = (_barFrac max 0.005) min 1;
        _eFill ctrlSetPosition [_x0, _slot2Y + ((_esdHpx - 4) * _pxH), (_maxBarW * _clamped) max (1 * _pxW), 4 * _pxH];
        _eFill ctrlSetBackgroundColor _rCol;
        _eFill ctrlCommit 0;
    };
    };
};
