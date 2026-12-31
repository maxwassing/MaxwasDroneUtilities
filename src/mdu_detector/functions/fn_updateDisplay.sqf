/*
 * Author: Maxwa
 * Updates the live MW2-style semicircle / 360 radar, rotating compass directions,
 * sweep beam, semi-realistic blips, status bar, buttons, and camera noise overlay.
 * Runs at 20 Hz while HUD or Interactive Dialog is visible.
 *
 * Arguments:
 * 0: Display <DISPLAY>
 * 1: Is Interactive Dialog <BOOL>
 */

params [
    ["_display", displayNull, [displayNull]],
    ["_isInteractive", false, [false]]
];

if (isNull _display) exitWith {};

private _geo = _display getVariable "mdu_geo";
private _refs = _display getVariable "mdu_uiRefs";
if (isNil "_geo" || {isNil "_refs"}) exitWith {};

_geo params ["_cx", "_cy", "_rx", "_ry", "_pxW", "_pxH", "_isArc", "_builtMode"];
_refs params [
    "_ledCtrl", "_hdrLeft", "_hdrRight", "_sweepLine", "_sweepTrail",
    "_compassCtrls", "_ringLbls", "_blipCtrls", "_playerIcon",
    "_statusLeft", "_statusRight", "_btnCtrls", "_camCtrls",
    ["_tagLine", controlNull], ["_omniRing", controlNull], ["_soloNote", controlNull]
];

private _effCap = missionNamespace getVariable ["mdu_det_effMaxRange", missionNamespace getVariable ["mdu_detector_soloRange", 300]];
private _range = (mdu_det_ranges select mdu_det_rangeIdx) min _effCap;
private _triTier = missionNamespace getVariable ["mdu_det_triTier", 0];
private _rfNoise = missionNamespace getVariable ["mdu_det_rfNoiseLevel", 0];
private _modeName = mdu_det_modes param [mdu_det_modeIdx, "ARC"];
private _now = diag_tickTime;

// Player camera view heading (smooth during freelook AND inside vehicles)
(getCameraViewDirection player) params ["_vx", "_vy"];
private _heading = (_vx atan2 _vy) mod 360;
if (_heading < 0) then {_heading = _heading + 360;};

// ============================================================================
// 1. HEADER, LED & BUTTON STATES (FIXED HUD SIZE — ONLY PRECISION TIER UPDATES!)
// ============================================================================
private _tierTag = switch (_triTier) do {
    case 3:  {"ARR"};
    case 2:  {format ["TRI-%1", missionNamespace getVariable ["mdu_det_triCount", 3]]};
    case 1:  {"TRI-2"};
    default  {"SOLO"};
};
if (_rfNoise > 0.35 && {(sin (_now * 360)) > 0}) then {
    _hdrRight ctrlSetText format ["%1m | RF NOISE!", round _range];
    _hdrRight ctrlSetTextColor [1.0, 0.45, 0.18, 1];
} else {
    _hdrRight ctrlSetText format ["%1m | %2 | %3", round _range, _modeName, _tierTag];
    _hdrRight ctrlSetTextColor (switch (_triTier) do {
        case 3:  {[0.38, 1.00, 0.68, 0.98]};
        case 2:  {[0.58, 0.96, 0.72, 0.95]};
        case 1:  {[1.00, 0.80, 0.34, 0.95]};
        default  {[0.65, 0.86, 0.95, 0.92]};
    });
};
(_ringLbls select 0) ctrlSetText format ["%1m", (round ((_range * 0.33) / 5)) * 5];
(_ringLbls select 1) ctrlSetText format ["%1m", (round ((_range * 0.66) / 5)) * 5];
(_ringLbls select 2) ctrlSetText format ["%1m", round _range];

if (mdu_det_powerOn) then {
    private _ledPulse = 0.65 + (0.35 * sin (_now * 260));
    _ledCtrl ctrlSetTextColor [0.20, 0.98, 0.48, _ledPulse];
} else {
    _ledCtrl ctrlSetTextColor [0.92, 0.22, 0.20, 0.90];
};

if (mdu_det_powerOn) then {
    private _aLvl = missionNamespace getVariable ["mdu_det_audioLevel", if (mdu_det_audioOn) then {2} else {0}];
    private _sndTxt = ["SND:OFF", "SND:50%", "SND:100%"] select _aLvl;
    private _sndCol = [
        [0.95, 0.42, 0.24, 0.90],
        [0.45, 0.88, 1.00, 0.95],
        [0.42, 0.96, 0.62, 0.95]
    ] select _aLvl;
    _statusRight ctrlSetText _sndTxt;
    _statusRight ctrlSetTextColor _sndCol;
} else {
    _statusRight ctrlSetText "PWR:OFF";
    _statusRight ctrlSetTextColor [0.95, 0.28, 0.25, 0.95];
};

// Update interactive button highlights if dialog is open
if (_isInteractive && {count _btnCtrls > 0}) then {
    private _bSnd = _btnCtrls getOrDefault ["SND", controlNull];
    if (!isNull _bSnd) then {
        private _aLvlB = missionNamespace getVariable ["mdu_det_audioLevel", if (mdu_det_audioOn) then {2} else {0}];
        _bSnd ctrlSetText (["OFF", "50%", "100%"] select _aLvlB);
        _bSnd ctrlSetBackgroundColor ([
            [0.36, 0.16, 0.08, 0.95],
            [0.10, 0.26, 0.34, 0.95],
            [0.09, 0.26, 0.16, 0.95]
        ] select _aLvlB);
    };
    private _bPwr = _btnCtrls getOrDefault ["PWR", controlNull];
    if (!isNull _bPwr) then {
        _bPwr ctrlSetBackgroundColor (if (mdu_det_powerOn) then {[0.09, 0.28, 0.16, 0.95]} else {[0.42, 0.09, 0.09, 0.95]});
    };
    private _bCam = _btnCtrls getOrDefault ["CAM", controlNull];
    if (!isNull _bCam) then {
        _bCam ctrlSetBackgroundColor (if (mdu_det_camOpen) then {[0.08, 0.34, 0.44, 0.96]} else {[0.07, 0.14, 0.10, 0.92]});
    };
};

// ============================================================================
// 2. SWEEP BEAM & ROTATING COMPASS LABELS
// ============================================================================
if (mdu_det_powerOn) then {
    _sweepLine ctrlShow true;
    _sweepTrail ctrlShow true;

    private _sweepDeg = 0;
    private _trailDeg = 0;
    if (_isArc) then {
        // Oscillating MW2 heartbeat/sonar sweep across -88..+88 deg
        private _phase = (_now * 145) mod 360;
        _sweepDeg = 88 * sin _phase;
        _trailDeg = 88 * sin (_phase - 12);
    } else {
        _sweepDeg = (_now * 130) mod 360;
        _trailDeg = (_sweepDeg - 14) mod 360;
    };

    private _minDx = 0.65 * pixelW;
    private _minDy = 0.65 * pixelH;
    private _sdx = (sin _sweepDeg) * _rx;
    private _sdy = -(cos _sweepDeg) * _ry;
    if (abs _sdx < _minDx) then {_sdx = if (_sdx < 0) then {-_minDx} else {_minDx};};
    if (abs _sdy < _minDy) then {_sdy = if (_sdy < 0) then {-_minDy} else {_minDy};};

    private _tdx = (sin _trailDeg) * _rx;
    private _tdy = -(cos _trailDeg) * _ry;
    if (abs _tdx < _minDx) then {_tdx = if (_tdx < 0) then {-_minDx} else {_minDx};};
    if (abs _tdy < _minDy) then {_tdy = if (_tdy < 0) then {-_minDy} else {_minDy};};

    _sweepLine ctrlSetPosition [_cx, _cy, _sdx, _sdy];
    _sweepLine ctrlCommit 0;
    _sweepTrail ctrlSetPosition [_cx, _cy, _tdx, _tdy];
    _sweepTrail ctrlCommit 0;
} else {
    _sweepLine ctrlShow false;
    _sweepTrail ctrlShow false;
};

// Position 8 compass labels smoothly around the arc/circle
private _lblRx = _rx + (14 * _pxW);
private _lblRy = _ry + (13 * _pxH);
private _isHeadingUp = (_modeName != "N-UP");

{
    _x params ["_ctrl", "_lbl", "_dirDeg"];
    private _rel = if (_isHeadingUp) then {
        ((_dirDeg - _heading + 540) mod 360) - 180
    } else {
        ((_dirDeg + 540) mod 360) - 180
    };

    if (_isArc) then {
        if (abs _rel <= 98) then {
            private _lx = _cx + (sin _rel) * _lblRx;
            private _ly = _cy - (cos _rel) * _lblRy;
            private _edgeFade = if (abs _rel > 82) then {1 - ((abs _rel - 82) / 16)} else {1};
            private _baseAlpha = if (mdu_det_powerOn) then {_edgeFade max 0.05} else {0.25 * _edgeFade};
            _ctrl ctrlShow true;
            _ctrl ctrlSetPosition [_lx - 14 * _pxW, _ly - 9 * _pxH, 28 * _pxW, 18 * _pxH];
            if (_lbl == "N") then {
                _ctrl ctrlSetTextColor [1.0, 0.78, 0.24, _baseAlpha];
            } else {
                _ctrl ctrlSetTextColor [0.62, 0.92, 0.72, 0.85 * _baseAlpha];
            };
            _ctrl ctrlCommit 0;
        } else {
            _ctrl ctrlShow false;
        };
    } else {
        private _lx = _cx + (sin _rel) * _lblRx;
        private _ly = _cy - (cos _rel) * _lblRy;
        private _a = if (mdu_det_powerOn) then {0.92} else {0.25};
        _ctrl ctrlShow true;
        _ctrl ctrlSetPosition [_lx - 14 * _pxW, _ly - 9 * _pxH, 28 * _pxW, 18 * _pxH];
        if (_lbl == "N") then {
            _ctrl ctrlSetTextColor [1.0, 0.78, 0.24, _a];
        } else {
            _ctrl ctrlSetTextColor [0.62, 0.92, 0.72, 0.85 * _a];
        };
        _ctrl ctrlCommit 0;
    };
} forEach _compassCtrls;

// Rotate player center arrow in N-UP mode (or keep pointing straight up in HDG-UP)
if (_isHeadingUp) then {
    _playerIcon ctrlSetAngle [0, 0.5, 0.5];
} else {
    _playerIcon ctrlSetAngle [_heading, 0.5, 0.5];
};

// ============================================================================
// 3. PLOT MULTI-DRONE BLIPS (SOLO OMNI-RF vs TRI-2 / TRI-3+ / ARR + SCANNER LOCKS!)
// ============================================================================
private _contacts = if (mdu_det_powerOn) then {+mdu_det_lastContacts} else {[]};
private _scnPings = missionNamespace getVariable ["mdu_det_scnPings", createHashMap];
private _maxBlips = count _blipCtrls;
private _pulseFast = 0.45 + (0.55 * abs (sin (_now * 380)));

// Also inject ANY active Scanner-tagged contacts (yours OR shared by friendly spotters!) even if beyond SOLO 300m range!
if (mdu_det_powerOn && {count _scnPings > 0}) then {
    {
        _y params ["_pObj", "_pExp", "", "", "", "", ["_pCat", "AIR_UAV"]];
        if (!isNull _pObj && {alive _pObj} && {_now < _pExp}) then {
            if ((_contacts findIf {(_x select 0) isEqualTo _pObj}) < 0) then {
                private _pDist = (getPosASL player) distance (getPosASL _pObj);
                if (_pDist <= ((missionNamespace getVariable ["mdu_detector_sensorShareRange", 1500]) max 1000)) then {
                    _contacts pushBack [_pObj, _pDist, player getDir _pObj, _pCat, 440, "TAG", true];
                };
            };
        };
    } forEach _scnPings;
};

private _total = count _contacts;
private _untaggedCount = 0;
private _nearestUntaggedDist = 99999;
private _shownIdx = 0;
private _tagVecDrawn = false;
private _lastPingObj = (missionNamespace getVariable ["mdu_det_lastPing", []]) param [0, objNull];

for "_i" from 0 to ((_total min _maxBlips) - 1) do {
    (_contacts select _i) params ["_drone", "_dist", "_bearing", "_cat", "_freqMHz", "_bandLabel", "_isHostile"];

    // Check if this drone was Scanner-tagged (yours OR shared by a friendly spotter!)
    private _dKey = if (isMultiplayer) then {netId _drone} else {str _drone};
    if (_dKey isEqualTo "" || {_dKey isEqualTo "0:0"}) then {_dKey = str _drone;};
    private _pingEntry = _scnPings getOrDefault [_dKey, []];
    private _isPinged = (count _pingEntry >= 4) && {_now < (_pingEntry select 1)};

    // In SOLO Tsukorok mode (Tier 0), untagged RF contacts have NO compass bearing -> shown via centered omni-RF ring instead of fake north dots!
    if (!_isPinged && {_triTier == 0}) then {
        _untaggedCount = _untaggedCount + 1;
        _nearestUntaggedDist = _nearestUntaggedDist min _dist;
    } else {
        (_blipCtrls select _shownIdx) params ["_dot", "_halo"];
        _shownIdx = _shownIdx + 1;

        private _seed = (_freqMHz * 17.3);
        private _noiseBoost = if (_isPinged) then {0} else {_rfNoise};
        private _jitterFactor = if (_isPinged) then {0} else {(((_dist / _range) min 1) * 0.042) + (_noiseBoost * 0.14)};
        private _angJitter = if (_isPinged) then {0} else {((sin ((_now * 55) + _seed)) * (6.5 * ((_dist / _range) min 1))) + ((sin ((_now * 410) + _seed)) * (_noiseBoost * 32))};
        private _radJitter = if (_isPinged) then {0} else {(cos ((_now * 43) + _seed)) * _jitterFactor};

        private _rNorm = (((_dist / _range) + _radJitter) max 0.08) min 0.96;
        private _plotBearing = if (!_isPinged && {_triTier == 1}) then {
            ((round (_bearing / 45)) * 45) + (_angJitter * 0.6)
        } else {
            _bearing + _angJitter
        };
        private _rel = if (_isHeadingUp) then {
            ((_plotBearing - _heading + 540) mod 360) - 180
        } else {
            ((_plotBearing + 540) mod 360) - 180
        };

        // Threat color: Scanner-tagged drones show crisp verified ALLIANCE color (Red/Blue/Green/White)!
        private _col = if (_isPinged) then {
            _pingEntry select 3
        } else {
            if (_dist < 120) then {
                [1.0, 0.18, 0.15, _pulseFast]
            } else {
                if (_dist < (_range * 0.62)) then {
                    [1.0, 0.64, 0.14, if (_triTier <= 1) then {0.78} else {0.95}]
                } else {
                    [0.44, 0.98, 0.46, if (_triTier <= 1) then {0.70} else {0.88}]
                }
            }
        };

        private _bx = _cx;
        private _by = _cy;
        private _icon = if (_isPinged) then {
            "\a3\ui_f\data\map\markers\military\objective_ca.paa"
        } else {
            if (_cat == "UGV" || {_cat == "STATIC"}) then {
                "\a3\ui_f\data\map\markers\military\box_ca.paa"
            } else {
                if (_triTier == 1) then {"\a3\ui_f\data\map\markers\military\circle_ca.paa"} else {"\a3\ui_f\data\map\markers\military\dot_ca.paa"}
            }
        };
        private _sizePx = if (_isPinged) then {
            15
        } else {
            if (_triTier == 1) then {15} else {if (_dist < 150) then {13} else {11}}
        };

        private _isBehindArc = (_isArc && {abs _rel > 95});
        if (_isBehindArc) then {
            private _rearSide = if (_rel > 0) then {1} else {-1};
            private _rearFrac = 0.18 + (0.80 * (1 - (((abs _rel) - 95) / 85)));
            _bx = _cx + (_rearSide * _rearFrac * _rx);
            _by = _cy + (6 * _pxH);
            _icon = "\a3\ui_f\data\map\markers\military\triangle_ca.paa";
            _sizePx = if (_isPinged) then {14} else {12};
        } else {
            private _plotAngle = if (_isArc) then {(_rel max -90) min 90} else {_rel};
            _bx = _cx + (sin _plotAngle) * (_rNorm * _rx);
            _by = _cy - (cos _plotAngle) * (_rNorm * _ry);
        };

        _dot ctrlSetText _icon;
        _dot ctrlSetTextColor _col;
        _dot ctrlSetPosition [_bx - (_sizePx * 0.5 * _pxW), _by - (_sizePx * 0.5 * _pxH), _sizePx * _pxW, _sizePx * _pxH];
        _dot ctrlShow true;
        _dot ctrlCommit 0;

        // Draw live bearing lock vector line straight to your actively Scanner-tagged target!
        if (_isPinged && {!_isBehindArc} && {!isNull _tagLine} && {!_tagVecDrawn || {_drone isEqualTo _lastPingObj}}) then {
            private _minDxT = 0.65 * pixelW;
            private _minDyT = 0.65 * pixelH;
            private _tdx2 = _bx - _cx;
            private _tdy2 = _by - _cy;
            if (abs _tdx2 < _minDxT) then {_tdx2 = if (_tdx2 < 0) then {-_minDxT} else {_minDxT};};
            if (abs _tdy2 < _minDyT) then {_tdy2 = if (_tdy2 < 0) then {-_minDyT} else {_minDyT};};
            _tagLine ctrlSetPosition [_cx, _cy, _tdx2, _tdy2];
            _tagLine ctrlSetTextColor [_col select 0, _col select 1, _col select 2, 0.72];
            _tagLine ctrlShow true;
            _tagLine ctrlCommit 0;
            _tagVecDrawn = true;
        };

        // Highlight active live-camera target in cyan, Scanner-tagged drone in crisp glowing lock halo, or close threat in pulsing red
        private _isCamLocked = (mdu_det_camOpen && {_drone isEqualTo mdu_det_camTarget});
        if (_isCamLocked || {_isPinged} || {_dist < 150}) then {
            private _hSize = if (_isPinged) then {_sizePx + 11} else {_sizePx + 9};
            _halo ctrlSetPosition [_bx - (_hSize * 0.5 * _pxW), _by - (_hSize * 0.5 * _pxH), _hSize * _pxW, _hSize * _pxH];
            if (_isCamLocked) then {
                _halo ctrlSetTextColor [0.22, 0.94, 1.0, 0.95];
            } else {
                if (_isPinged) then {
                    _halo ctrlSetTextColor [_col select 0, _col select 1, _col select 2, 0.70 + (0.28 * abs (sin (_now * 260)))];
                } else {
                    _halo ctrlSetTextColor [1.0, 0.22, 0.18, _pulseFast * 0.75];
                };
            };
            _halo ctrlShow true;
            _halo ctrlCommit 0;
        } else {
            _halo ctrlShow false;
        };
    };
};

// Hide only blips that were previously shown (avoids 24 redundant UI commits every tick!)
private _prevShown = _display getVariable ["mdu_lastShownBlips", _maxBlips];
if (_prevShown > _shownIdx) then {
    for "_j" from _shownIdx to ((_prevShown - 1) min (_maxBlips - 1)) do {
        (_blipCtrls select _j) params ["_dot", "_halo"];
        _dot ctrlShow false;
        _halo ctrlShow false;
    };
};
_display setVariable ["mdu_lastShownBlips", _shownIdx];

if (!_tagVecDrawn && {!isNull _tagLine}) then {
    _tagLine ctrlShow false;
};

// SOLO Tsukorok mode centered Omni-RF pulse ring & clear "NO DIR" label (stays cleanly above baseline!)
if (!isNull _omniRing && {!isNull _soloNote}) then {
    if (mdu_det_powerOn && {_triTier == 0} && {_untaggedCount > 0}) then {
        private _proxNorm = (1 - ((_nearestUntaggedDist / _range) min 1)) max 0.08;
        private _ringPx = 24 + (_proxNorm * 44) + ((sin (_now * 320)) * 5);
        private _ringY = if (_isArc) then {_cy - ((_ringPx * 0.52) * _pxH)} else {_cy};
        private _ringCol = if (_nearestUntaggedDist < 110) then {
            [1.0, 0.20, 0.16, 0.55 + (0.35 * abs (sin (_now * 360)))]
        } else {
            if (_nearestUntaggedDist < (_range * 0.62)) then {[1.0, 0.66, 0.16, 0.62]} else {[0.38, 0.96, 0.50, 0.52]}
        };
        _omniRing ctrlSetPosition [_cx - (_ringPx * 0.5 * _pxW), _ringY - (_ringPx * 0.5 * _pxH), _ringPx * _pxW, _ringPx * _pxH];
        _omniRing ctrlSetTextColor _ringCol;
        _omniRing ctrlShow true;
        _omniRing ctrlCommit 0;

        _soloNote ctrlSetText (if (_shownIdx > 0) then {"SOLO: LPDA LOCK ACTIVE"} else {"OMNI RF (NO DIR) — SCAN WITH LPDA"});
        _soloNote ctrlSetTextColor _ringCol;
        _soloNote ctrlShow true;
    } else {
        _omniRing ctrlShow false;
        if (mdu_det_powerOn && {_triTier == 0} && {_shownIdx > 0}) then {
            _soloNote ctrlSetText "LPDA TAG LOCKED — TRUE BEARING";
            _soloNote ctrlSetTextColor [0.46, 0.98, 0.70, 0.90];
            _soloNote ctrlShow true;
        } else {
            _soloNote ctrlShow false;
        };
    };
};

// ============================================================================
// 4. STATUS TEXT (VERIFIED SCANNER PING READOUT OR GLOBAL DISTANCE + CARDINAL)
// ============================================================================
private _lastPing = missionNamespace getVariable ["mdu_det_lastPing", []];
private _hasActivePing = (count _lastPing >= 6) && {!isNull (_lastPing select 0)} && {alive (_lastPing select 0)} && {_now < (_lastPing select 1)};

if (!mdu_det_powerOn) then {
    _statusLeft ctrlSetText "DETECTOR STANDBY (POWER OFF)";
    _statusLeft ctrlSetTextColor [0.85, 0.36, 0.32, 0.90];
} else {
    if (_hasActivePing) then {
        _lastPing params ["_pDrone", "", "_pAlly", "_pCol", "_pName"];
        private _pDist = ((round ((player distance _pDrone) / 5)) * 5) max 5;
        private _pAlt = round (((getPosATL _pDrone) select 2) max 0);
        private _pCard = [player getDir _pDrone] call MDU_fnc_getCompassDir;
        _statusLeft ctrlSetText format ["PING [%1] %2 %3 %4m A:%5m", _pAlly, _pName, _pCard, _pDist, _pAlt];
        _statusLeft ctrlSetTextColor _pCol;
    } else {
        if (_total == 0) then {
            _statusLeft ctrlSetText "SCANNING... NO RF CONTACTS";
            _statusLeft ctrlSetTextColor [0.55, 0.85, 0.66, 0.88];
        } else {
            (_contacts select 0) params ["", "_nearDist", "_nearBearing"];
            private _cardinal = [_nearBearing] call MDU_fnc_getCompassDir;
            private _approxDist = ((round (_nearDist / 10)) * 10) max 10;
            if (_triTier == 0) then {
                // Solo Tsukorok: signal strength band & rough distance only (no bearing!)
                private _bandLbl = if (_nearDist < 110) then {"STRONG"} else {if (_nearDist < (_range * 0.65)) then {"MED"} else {"WEAK"}};
                _statusLeft ctrlSetText format ["RF: %1 | %2 ~%3m [SOLO]", _total, _bandLbl, _approxDist];
            } else {
                if (_triTier == 1) then {
                    _statusLeft ctrlSetText format ["RF: %1 | ~%2 ~%3m [SECTOR]", _total, _cardinal, _approxDist];
                } else {
                    _statusLeft ctrlSetText format ["SIG: %1 | NEAR: %2 ~%3m", _total, _cardinal, _approxDist];
                };
            };
            if (_nearDist < 150) then {
                _statusLeft ctrlSetTextColor [1.0, 0.30, 0.24, 1];
            } else {
                if (_nearDist < (_range * 0.60)) then {
                    _statusLeft ctrlSetTextColor [1.0, 0.72, 0.22, 1];
                } else {
                    _statusLeft ctrlSetTextColor [0.76, 0.98, 0.84, 1];
                };
            };
        };
    };
};

// ============================================================================
// 5. LIVE CAMERA INTERCEPT PANEL NOISE & CHANNEL STATUS
// ============================================================================
if (count _camCtrls > 0) then {
    _camCtrls params ["_camHdr", "_camPic", "_camNoise", "_camOverlay", "_camSigTxt", "_scanBars", "_yFeed", "_camFeedHpx", "_camInteractive"];

    if (!mdu_det_powerOn || {isNull mdu_det_camTarget} || {!alive mdu_det_camTarget}) then {
        _camHdr ctrlSetText "VIDEO INTERCEPT | NO LOCK";
        _camNoise ctrlSetBackgroundColor [0.06, 0.08, 0.08, 0.92];
        _camOverlay ctrlShow true;
        _camOverlay ctrlSetText (if (mdu_det_powerOn) then {"NO RF VIDEO SIGNAL"} else {"POWER OFF"});
        _camOverlay ctrlSetTextColor [1.0, 0.35, 0.28, 0.95];
        _camSigTxt ctrlSetText (if (_camInteractive) then {"SIG: 0%"} else {"RCtrl+Q/E: CH | SIG: 0%"});
        {_x ctrlShow false;} forEach _scanBars;
    } else {
        // Locate locked drone info in contact list (or compute directly when locked long-range via Scanner Antenna!)
        private _idx = _contacts findIf {(_x select 0) isEqualTo mdu_det_camTarget};
        private _cDrone = mdu_det_camTarget;
        private _cDist = 0;
        private _cFreq = 433.0;
        private _cBand = "2.4 GHz";
        private _refRange = _range max 250;

        if (_idx >= 0) then {
            (_contacts select _idx) params ["", "_d0", "", "", "_f0", "_b0"];
            _cDist = _d0;
            _cFreq = _f0;
            _cBand = _b0;
        } else {
            _cDist = (getPosASL player) distance (getPosASL _cDrone);
            ([_cDrone] call MDU_fnc_getDroneFrequency) params ["_f0", "_b0"];
            _cFreq = _f0;
            _cBand = _b0;
            _refRange = (missionNamespace getVariable ["mdu_detector_spectrumRange", 1200]) max _refRange;
        };

        // Compute realistic analog signal quality from distance + cached terrain occlusion (0 raycasts in UI PFH!) + Overdrive jammer noise!
        private _distLoss = (_cDist / _refRange) min 1;
        private _occluded = missionNamespace getVariable ["mdu_det_camOccluded", false];
        private _sig = (1.0 - (0.58 * _distLoss) - ([0, 0.28] select _occluded) - (_rfNoise * 0.45)) max 0.06;
        private _sigPct = round (_sig * 100);
        private _noiseAlpha = ((1 - _sig) * 0.58) + (_rfNoise * 0.28) + (random 0.04);

        private _chLabel = if (_idx >= 0) then {
            format ["CH %1/%2", _idx + 1, _total]
        } else {
            format ["LR ~%1m", (round (_cDist / 10)) * 10]
        };
        _camHdr ctrlSetText format ["%1 | %2 MHz [%3]", _chLabel, _cFreq, _cBand];
        _camNoise ctrlSetBackgroundColor [0.70, 0.78, 0.75, _noiseAlpha min 0.72];

        // Animate analog horizontal interference bars
        {
            private _barY = _yFeed + ((((_now * (28 + _forEachIndex * 19) + _forEachIndex * 47) mod (_camFeedHpx - 8)) + 3) * _pxH);
            private _pos = ctrlPosition _x;
            _x ctrlSetPosition [_pos select 0, _barY, _pos select 2, _pos select 3];
            _x ctrlSetBackgroundColor [0.85, 0.95, 0.92, (0.06 + (1 - _sig) * 0.28) min 0.40];
            _x ctrlShow true;
            _x ctrlCommit 0;
        } forEach _scanBars;

        if (_sigPct < 30) then {
            _camOverlay ctrlShow true;
            _camOverlay ctrlSetText "WEAK ANALOG SIGNAL";
            _camOverlay ctrlSetTextColor [1.0, 0.72, 0.20, 0.88];
        } else {
            _camOverlay ctrlShow false;
        };

        _camSigTxt ctrlSetText (if (_camInteractive) then {
            format ["SIG: %1%%", _sigPct]
        } else {
            format ["RCtrl+Q/E: CH %1/%2 | SIG: %3%%", _idx + 1, _total, _sigPct]
        });
    };
};
