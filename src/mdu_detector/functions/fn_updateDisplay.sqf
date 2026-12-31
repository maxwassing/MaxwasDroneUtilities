/*
 * Author: Maxwa
 * Updates the MDU RD-1 Drone Detector HUD with unmistakable visual tier separation
 * inside the exact same fixed-size 312px frame (never resizes or jumps!):
 *   - Tier 0 (SOLO pocket RD-1): Digital Tsukorok RF Signal-Strength Meter (NO fake compass radar!)
 *   - Tier 1 (TRI-2, 2 spaced RD-1s): 45-deg Directional Sector Arc
 *   - Tier 2 (TRI-3+, 3+ spaced RD-1s) / Tier 3 (MDU Sensor Backpack): Full Pinpoint 2D Compass Radar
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
    ["_tagLine", controlNull], ["_radarModeBanner", controlNull], ["_radarGeomCtrls", []],
    ["_meterParts", []], ["_meterCtrls", []]
];

private _effCap   = missionNamespace getVariable ["mdu_det_effMaxRange", missionNamespace getVariable ["mdu_detector_soloRange", 300]];
private _range    = (mdu_det_ranges select mdu_det_rangeIdx) min _effCap;
private _triTier  = missionNamespace getVariable ["mdu_det_triTier", 0];
private _rfNoise  = missionNamespace getVariable ["mdu_det_rfNoiseLevel", 0];
private _modeName = mdu_det_modes param [mdu_det_modeIdx, "ARC"];
private _now      = diag_tickTime;
private _showRadarView = (_triTier >= 1);

// Player camera view heading (smooth during freelook AND inside vehicles)
(getCameraViewDirection player) params ["_vx", "_vy"];
private _heading = (_vx atan2 _vy) mod 360;
if (_heading < 0) then {_heading = _heading + 360;};

// ============================================================================
// 1. HEADER, LED, AUDIO & INTERACTIVE BUTTON STATES
// ============================================================================
if (_rfNoise > 0.35 && {(sin (_now * 360)) > 0}) then {
    _hdrRight ctrlSetText format ["%1m | RF NOISE!", round _range];
    _hdrRight ctrlSetTextColor [1.0, 0.45, 0.18, 1];
} else {
    switch (_triTier) do {
        case 3: {
            _hdrRight ctrlSetText format ["DF RADAR | %1m", round _range];
            _hdrRight ctrlSetTextColor [0.34, 1.00, 0.66, 0.98];
        };
        case 2: {
            _hdrRight ctrlSetText format ["TRI-%1 | %2m", missionNamespace getVariable ["mdu_det_triCount", 3], round _range];
            _hdrRight ctrlSetTextColor [0.54, 0.98, 0.72, 0.96];
        };
        case 1: {
            _hdrRight ctrlSetText format ["SECTOR | %1m", round _range];
            _hdrRight ctrlSetTextColor [1.00, 0.80, 0.30, 0.96];
        };
        default {
            _hdrRight ctrlSetText format ["SIGNAL METER | %1m", round _range];
            _hdrRight ctrlSetTextColor [0.46, 0.88, 1.00, 0.96];
        };
    };
};

if (mdu_det_powerOn) then {
    private _ledPulse = 0.65 + (0.35 * sin (_now * 260));
    _ledCtrl ctrlSetTextColor [0.20, 0.98, 0.48, _ledPulse];

    private _aLvl = missionNamespace getVariable ["mdu_det_audioLevel", if (mdu_det_audioOn) then {2} else {0}];
    _statusRight ctrlSetText (["SND:OFF", "SND:50%", "SND:100%"] select _aLvl);
    _statusRight ctrlSetTextColor ([
        [0.95, 0.42, 0.24, 0.90],
        [0.45, 0.88, 1.00, 0.95],
        [0.42, 0.96, 0.62, 0.95]
    ] select _aLvl);
} else {
    _ledCtrl ctrlSetTextColor [0.92, 0.22, 0.20, 0.90];
    _statusRight ctrlSetText "PWR:OFF";
    _statusRight ctrlSetTextColor [0.95, 0.28, 0.25, 0.95];
};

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
// 2. SWITCH CLEANLY BETWEEN SOLO SIGNAL METER AND COMPASS RADAR (ZERO CHURN!)
// ============================================================================
private _wantViewId = [0, 1] select _showRadarView;
if ((_display getVariable ["mdu_lastRadarView", -1]) != _wantViewId) then {
    _display setVariable ["mdu_lastRadarView", _wantViewId];
    {_x ctrlShow _showRadarView;} forEach _radarGeomCtrls;
    {_x ctrlShow (!_showRadarView);} forEach _meterCtrls;
    if (!_showRadarView) then {
        if (!isNull _tagLine) then {_tagLine ctrlShow false;};
        if (!isNull _radarModeBanner) then {_radarModeBanner ctrlShow false;};
        {
            _x params ["_d0", "_h0"];
            _d0 ctrlShow false;
            _h0 ctrlShow false;
        } forEach _blipCtrls;
        _display setVariable ["mdu_lastShownBlips", 0];
    };
};

private _contacts  = if (mdu_det_powerOn) then {+mdu_det_lastContacts} else {[]};
private _jammers   = if (mdu_det_powerOn) then {+(missionNamespace getVariable ["mdu_det_lastJammers", []])} else {[]};
private _scnPings  = missionNamespace getVariable ["mdu_det_scnPings", createHashMap];
private _lastPing  = missionNamespace getVariable ["mdu_det_lastPing", []];
private _hasActivePing = (count _lastPing >= 6) && {!isNull (_lastPing select 0)} && {alive (_lastPing select 0)} && {_now < (_lastPing select 1)};
private _pulseFast = 0.45 + (0.55 * abs (sin (_now * 380)));

if (!_showRadarView) then {
    // ========================================================================
    // VIEW A: SOLO DIGITAL TSUKOROK RF SIGNAL-STRENGTH METER (NO FAKE RADAR!)
    // ========================================================================
    if (count _meterParts >= 7) then {
        _meterParts params ["_mTitle", "", "_mSegs", "_mMetric", "_mBands", "_mLockBg", "_mLockTxt"];

        private _cnt = count _contacts;
        private _litSegs = 0;
        private _sigPct = 0;
        private _nearD = 99999;

        if (!mdu_det_powerOn) then {
            _mTitle ctrlSetText "DETECTOR STANDBY (OFF)";
            _mTitle ctrlSetTextColor [0.88, 0.36, 0.32, 0.90];
            _mMetric ctrlSetText "POWER OFF — PRESS RCtrl+S OR ACE";
            _mMetric ctrlSetTextColor [0.68, 0.56, 0.54, 0.80];
            _mBands ctrlSetText "NO ACTIVE RF MONITORING";
            _mBands ctrlSetTextColor [0.55, 0.55, 0.55, 0.65];
        } else {
            if (_cnt == 0) then {
                _mTitle ctrlSetText "CLEAR — NO RF DRONES";
                _mTitle ctrlSetTextColor [0.44, 0.94, 0.64, 0.92];
                _mMetric ctrlSetText format ["0 RF SIGNALS  |  RANGE %1m", round _range];
                _mMetric ctrlSetTextColor [0.62, 0.88, 0.72, 0.86];
                _mBands ctrlSetText "LISTENING: 433 MHz  ·  915 MHz  ·  2.4 / 5.8 GHz";
                _mBands ctrlSetTextColor [0.42, 0.74, 0.82, 0.80];
            } else {
                _nearD = (_contacts select 0) select 1;
                private _prox = (1 - ((_nearD / (_range max 100)) min 1)) max 0.08;
                private _noiseJit = if (_rfNoise > 0.25) then {((sin (_now * 520)) * 0.14 * _rfNoise)} else {0};
                _sigPct = round ((((_prox + _noiseJit) max 0.06) min 1.0) * 100);
                _litSegs = (ceil ((_sigPct / 100) * (count _mSegs))) max 1;

                if (_nearD < 110) then {
                    _mTitle ctrlSetText "RF THREAT: DANGER!";
                    _mTitle ctrlSetTextColor [1.0, 0.22, 0.18, 0.55 + (0.45 * abs (sin (_now * 420)))];
                } else {
                    if (_nearD < (_range * 0.62)) then {
                        _mTitle ctrlSetText "RF WARNING — MEDIUM";
                        _mTitle ctrlSetTextColor [1.0, 0.72, 0.18, 0.98];
                    } else {
                        _mTitle ctrlSetText "RF DETECTED — WEAK";
                        _mTitle ctrlSetTextColor [0.46, 0.98, 0.54, 0.96];
                    };
                };

                private _approxD = ((round (_nearD / 10)) * 10) max 10;
                _mMetric ctrlSetText format ["%1 RF CONTACT%2  |  NEAR ~%3m  |  %4%%", _cnt, if (_cnt == 1) then {""} else {"S"}, _approxD, _sigPct];
                _mMetric ctrlSetTextColor [0.88, 0.98, 0.92, 0.96];

                // Build unique active frequency band chips (e.g. [915MHz] [2.4GHz])
                private _bandSet = [];
                {
                    private _b = _x select 5;
                    if (_b != "" && {!(_b in _bandSet)}) then {_bandSet pushBack _b;};
                } forEach _contacts;
                if (_bandSet isEqualTo []) then {_bandSet = ["RF"];};
                _mBands ctrlSetText format ["BANDS: [%1]", _bandSet joinString "]  ["];
                _mBands ctrlSetTextColor [0.46, 0.94, 1.00, 0.92];
            };
        };

        // Light the 12 digital RF signal bars cleanly (1-4 green, 5-8 amber, 9-12 pulsing red!)
        {
            private _lit = mdu_det_powerOn && {(_forEachIndex + 1) <= _litSegs};
            if (_lit) then {
                private _colSeg = if (_forEachIndex >= 8) then {
                    [1.0, 0.22, 0.18, 0.65 + (0.35 * abs (sin (_now * 420)))]
                } else {
                    if (_forEachIndex >= 4) then {[1.0, 0.70, 0.16, 0.95]} else {[0.32, 0.96, 0.52, 0.95]}
                };
                _x ctrlSetBackgroundColor _colSeg;
            } else {
                _x ctrlSetBackgroundColor [0.05, 0.11, 0.08, 0.72];
            };
        } forEach _mSegs;

        // Bottom Lock Card inside Signal Meter: lights up vividly whenever YOU or a TEAMMATE tags a drone with LPDA,
        // or warns clearly if an enemy broadband RF Jammer is detected via ESM!
        if (mdu_det_powerOn && {_hasActivePing}) then {
            _lastPing params ["_pDrone", "", "_pAlly", "_pCol", "_pName"];
            private _pDist = ((round ((player distance _pDrone) / 5)) * 5) max 5;
            private _pAlt  = round (((getPosATL _pDrone) select 2) max 0);
            private _pCard = [player getDir _pDrone] call MDU_fnc_getCompassDir;
            _mLockBg ctrlSetBackgroundColor [(_pCol select 0) * 0.22, (_pCol select 1) * 0.22, (_pCol select 2) * 0.22, 0.95];
            _mLockTxt ctrlSetText format ["LOCK: [%1] %2 | %3 %4m A:%5m", _pAlly, _pName, _pCard, _pDist, _pAlt];
            _mLockTxt ctrlSetTextColor _pCol;
        } else {
            if (mdu_det_powerOn && {!(_jammers isEqualTo [])}) then {
                private _jNear = (_jammers select 0) select 1;
                private _jApprox = ((round (_jNear / 10)) * 10) max 10;
                _mLockBg ctrlSetBackgroundColor [0.24, 0.05, 0.26, 0.95];
                _mLockTxt ctrlSetText format ["EW JAMMER DETECTED! (~%1m) — SCAN WITH LPDA", _jApprox];
                _mLockTxt ctrlSetTextColor [0.98, 0.42, 1.00, 0.98];
            } else {
                _mLockBg ctrlSetBackgroundColor [0.04, 0.08, 0.06, 0.92];
                _mLockTxt ctrlSetText "NO BEARING — USE LPDA / SQUAD / SENSOR BAG";
                _mLockTxt ctrlSetTextColor [0.96, 0.78, 0.34, 0.88];
            };
        };
    };
} else {
    // ========================================================================
    // VIEW B: COMPASS RADAR (TRI-2 45-DEG SECTORS / TRI-3+ / SENSOR DF ARRAY!)
    // ========================================================================
    (_ringLbls select 0) ctrlSetText format ["%1m", (round ((_range * 0.33) / 5)) * 5];
    (_ringLbls select 1) ctrlSetText format ["%1m", (round ((_range * 0.66) / 5)) * 5];
    (_ringLbls select 2) ctrlSetText format ["%1m", round _range];

    if (!isNull _radarModeBanner) then {
        if (mdu_det_powerOn) then {
            _radarModeBanner ctrlShow true;
            switch (_triTier) do {
                case 3: {
                    _radarModeBanner ctrlSetText "DF ARRAY LINKED — PINPOINT RADAR";
                    _radarModeBanner ctrlSetTextColor [0.34, 1.00, 0.66, 0.92];
                };
                case 2: {
                    _radarModeBanner ctrlSetText format ["%1-NODE SQUAD TRIANGULATION — PINPOINT", missionNamespace getVariable ["mdu_det_triCount", 3]];
                    _radarModeBanner ctrlSetTextColor [0.54, 0.96, 0.72, 0.90];
                };
                default {
                    _radarModeBanner ctrlSetText "2-NODE TRIANGULATION — 45 DEG SECTORS";
                    _radarModeBanner ctrlSetTextColor [1.00, 0.78, 0.28, 0.92];
                };
            };
        } else {
            _radarModeBanner ctrlShow false;
        };
    };

    if (mdu_det_powerOn) then {
        _sweepLine ctrlShow true;
        _sweepTrail ctrlShow true;

        private _sweepDeg = 0;
        private _trailDeg = 0;
        if (_isArc) then {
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
                _ctrl ctrlSetTextColor (if (_lbl == "N") then {[1.0, 0.78, 0.24, _baseAlpha]} else {[0.62, 0.92, 0.72, 0.85 * _baseAlpha]});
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
            _ctrl ctrlSetTextColor (if (_lbl == "N") then {[1.0, 0.78, 0.24, _a]} else {[0.62, 0.92, 0.72, 0.85 * _a]});
            _ctrl ctrlCommit 0;
        };
    } forEach _compassCtrls;

    if (_isHeadingUp) then {
        _playerIcon ctrlSetAngle [0, 0.5, 0.5];
    } else {
        _playerIcon ctrlSetAngle [_heading, 0.5, 0.5];
    };

    // Inject active LPDA-tagged targets (yours OR shared by teammates!) even if outside current zoom ring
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

    // Inject active enemy RF Jammers detected via ESM (vivid magenta warning markers on TRI / DF Radar!)
    if (mdu_det_powerOn && {!(_jammers isEqualTo [])}) then {
        {
            _x params ["_jObj", "_jDist", "_jBrg"];
            if (!isNull _jObj && {alive _jObj} && {(_contacts findIf {(_x select 0) isEqualTo _jObj}) < 0}) then {
                _contacts pushBack [_jObj, _jDist, _jBrg, "JAMMER", 450, "JAM", true];
            };
        } forEach _jammers;
    };

    private _total = count _contacts;
    private _maxBlips = count _blipCtrls;
    private _shownIdx = 0;
    private _tagVecDrawn = false;
    private _lastPingObj = _lastPing param [0, objNull];

    for "_i" from 0 to ((_total min _maxBlips) - 1) do {
        (_contacts select _i) params ["_drone", "_dist", "_bearing", "_cat", "_freqMHz", "_bandLabel", "_isHostile"];

        private _dKey = if (isMultiplayer) then {netId _drone} else {str _drone};
        if (_dKey isEqualTo "" || {_dKey isEqualTo "0:0"}) then {_dKey = str _drone;};
        private _pingEntry = _scnPings getOrDefault [_dKey, []];
        private _isPinged = (count _pingEntry >= 4) && {_now < (_pingEntry select 1)};

        (_blipCtrls select _shownIdx) params ["_dot", "_halo"];
        _shownIdx = _shownIdx + 1;

        private _seed = (_freqMHz * 17.3);
        private _noiseBoost = if (_isPinged) then {0} else {_rfNoise};
        private _jitterFactor = if (_isPinged) then {0} else {(((_dist / _range) min 1) * 0.042) + (_noiseBoost * 0.14)};
        private _angJitter = if (_isPinged) then {0} else {((sin ((_now * 55) + _seed)) * (6.5 * ((_dist / _range) min 1))) + ((sin ((_now * 410) + _seed)) * (_noiseBoost * 32))};
        private _radJitter = if (_isPinged) then {0} else {(cos ((_now * 43) + _seed)) * _jitterFactor};

        private _rNorm = (((_dist / _range) + _radJitter) max 0.08) min 0.96;
        private _plotBearing = if (!_isPinged && {_triTier == 1}) then {
            ((round (_bearing / 45)) * 45) + (_angJitter * 0.5)
        } else {
            _bearing + _angJitter
        };
        private _rel = if (_isHeadingUp) then {
            ((_plotBearing - _heading + 540) mod 360) - 180
        } else {
            ((_plotBearing + 540) mod 360) - 180
        };

        private _col = if (_cat == "JAMMER") then {
            [0.98, 0.30, 1.00, 0.72 + (0.28 * _pulseFast)]
        } else {
            if (_isPinged) then {
                _pingEntry select 3
            } else {
                if (_dist < 120) then {
                    [1.0, 0.18, 0.15, _pulseFast]
                } else {
                    if (_dist < (_range * 0.62)) then {
                        [1.0, 0.64, 0.14, if (_triTier == 1) then {0.72} else {0.95}]
                    } else {
                        [0.44, 0.98, 0.46, if (_triTier == 1) then {0.64} else {0.88}]
                    }
                }
            }
        };

        private _icon = if (_cat == "JAMMER") then {
            "\a3\ui_f\data\map\markers\military\warning_ca.paa"
        } else {
            if (_isPinged) then {
                "\a3\ui_f\data\map\markers\military\objective_ca.paa"
            } else {
                if (_cat == "UGV" || {_cat == "STATIC"}) then {
                    "\a3\ui_f\data\map\markers\military\box_ca.paa"
                } else {
                    if (_triTier == 1) then {"\a3\ui_f\data\map\markers\military\circle_ca.paa"} else {"\a3\ui_f\data\map\markers\military\dot_ca.paa"}
                }
            }
        };
        private _sizePx = if (_cat == "JAMMER") then {
            16
        } else {
            if (_isPinged) then {
                15
            } else {
                if (_triTier == 1) then {22} else {if (_dist < 150) then {13} else {11}}
            }
        };

        private _bx = _cx;
        private _by = _cy;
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

        // Draw live bearing lock vector line straight to your actively LPDA-tagged target!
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
};

// ============================================================================
// 4. STATUS BAR TEXT
// ============================================================================
private _totalRaw = count mdu_det_lastContacts;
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
        if (_totalRaw == 0) then {
            _statusLeft ctrlSetText "SCANNING... NO RF CONTACTS";
            _statusLeft ctrlSetTextColor [0.55, 0.85, 0.66, 0.88];
        } else {
            (mdu_det_lastContacts select 0) params ["", "_nearDist", "_nearBearing"];
            private _cardinal = [_nearBearing] call MDU_fnc_getCompassDir;
            private _approxDist = ((round (_nearDist / 10)) * 10) max 10;
            if (_triTier == 0) then {
                private _bandLbl = if (_nearDist < 110) then {"DANGER"} else {if (_nearDist < (_range * 0.65)) then {"MED"} else {"WEAK"}};
                _statusLeft ctrlSetText format ["RF: %1 | %2 ~%3m (NO DIR)", _totalRaw, _bandLbl, _approxDist];
            } else {
                if (_triTier == 1) then {
                    _statusLeft ctrlSetText format ["RF: %1 | ~%2 ~%3m [SECTOR]", _totalRaw, _cardinal, _approxDist];
                } else {
                    _statusLeft ctrlSetText format ["SIG: %1 | NEAR: %2 ~%3m", _totalRaw, _cardinal, _approxDist];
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
        private _idx = mdu_det_lastContacts findIf {(_x select 0) isEqualTo mdu_det_camTarget};
        private _cDrone = mdu_det_camTarget;
        private _cDist = 0;
        private _cFreq = 433.0;
        private _cBand = "2.4 GHz";
        private _refRange = _range max 250;

        if (_idx >= 0) then {
            (mdu_det_lastContacts select _idx) params ["", "_d0", "", "", "_f0", "_b0"];
            _cDist = _d0;
            _cFreq = _f0;
            _cBand = _b0;
        } else {
            _cDist = (getPosASL player) distance (getPosASL _cDrone);
            ([_cDrone] call MDU_fnc_getDroneFrequency) params ["_f0", "_b0"];
            _cFreq = _f0;
            _cBand = _b0;
            _refRange = (missionNamespace getVariable ["mdu_detector_spectrumRange", 1600]) max _refRange;
        };

        private _distLoss = (_cDist / _refRange) min 1;
        private _occluded = missionNamespace getVariable ["mdu_det_camOccluded", false];
        private _sig = (1.0 - (0.58 * _distLoss) - ([0, 0.28] select _occluded) - (_rfNoise * 0.45)) max 0.06;
        private _sigPct = round (_sig * 100);
        private _noiseAlpha = ((1 - _sig) * 0.58) + (_rfNoise * 0.28) + (random 0.04);

        private _chLabel = if (_idx >= 0) then {
            format ["CH %1/%2", _idx + 1, _totalRaw]
        } else {
            format ["LR ~%1m", (round (_cDist / 10)) * 10]
        };
        _camHdr ctrlSetText format ["%1 | %2 MHz [%3]", _chLabel, _cFreq, _cBand];
        _camNoise ctrlSetBackgroundColor [0.70, 0.78, 0.75, _noiseAlpha min 0.72];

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
            format ["RCtrl+Q/E: CH %1/%2 | SIG: %3%%", (_idx max 0) + 1, _totalRaw max 1, _sigPct]
        });
    };
};
