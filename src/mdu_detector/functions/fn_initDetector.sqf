/*
 * Author: Maxwa
 * Client-side initialization for MDU Drone Detector (RD-1) and Contact Spectrum Device.
 * Runs during PostInit on machines with an interface (skipped on Dedicated/HC).
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_detector_initDone", false]) exitWith {};
mdu_detector_initDone = true;

// ============================================================================
// DETECTOR RUNTIME STATE (Client-local)
// ============================================================================
mdu_det_powerOn         = true;          // Background scanning & audio active when carrying detector
mdu_det_audioLevel      = 2;             // 2 = FULL (100%), 1 = HALF (50%), 0 = OFF (0%)
mdu_det_audioOn         = true;          // Synced helper (mdu_det_audioLevel > 0)
mdu_det_hudOpen         = false;         // Compact corner HUD visible
mdu_det_hudWasOpen      = false;         // Restored when closing clickable dialog
mdu_det_camOpen         = false;         // Live PiP camera intercept panel active
mdu_det_rangeIdx        = 2;             // 0 = Close (35%), 1 = Mid (65%), 2 = Full Tier Range (300m solo / 1000m array)
mdu_det_ranges          = [100, 200, 300];
mdu_det_modeIdx         = 0;             // 0 = ARC (MW2 semicircle HDG-UP), 1 = 360 (HDG-UP), 2 = N-UP
mdu_det_modes           = ["ARC", "360", "N-UP"];
mdu_det_camIndex        = 0;             // Active camera channel index
mdu_det_camTarget       = objNull;       // Currently intercepted drone object
mdu_det_camera          = objNull;       // Active PiP camera object
mdu_det_lastContacts    = [];            // Latest sorted scan results
mdu_det_lastJammers     = [];            // Latest sorted ESM enemy jammer detections
mdu_det_knownDrones     = [];            // Drones already alerted with "new contact" double-beep
mdu_det_nextBeepTime    = 0;             // Next proximity beep diag_tickTime
mdu_det_lastNewAlert    = 0;             // Anti-spam cooldown for simultaneous swarm spawn
mdu_det_spectrumActive  = false;         // Tracks whether we currently control #EM_Values
mdu_det_triTier         = 0;             // 0=SOLO Tsukorok (300m), 1=2-Man Sector (350m), 2=3+ Triangulated (450m), 3=Sensor Array (1000m)
mdu_det_triCount        = 1;             // Friendly RD-1 nodes participating in squad triangulation
mdu_det_effMaxRange     = 300;           // Effective current max RD-1 range
mdu_det_hasSensorBoost  = false;         // Wearing or within 100m of a friendly MDU Sensor/Data-Relay Backpack
mdu_det_rfNoiseLevel    = 0;             // Local RF interference from nearby active Overdrive jammer (0..1)
mdu_det_camOccluded     = false;         // Cached terrain LOS check for PiP CAM signal strength (0 raycasts in UI PFH!)
mdu_det_lastRd1Net      = false;         // Cached network flag to avoid periodic broadcast spam
mdu_det_arRd1Visible    = [];            // Cached LOS close-range RD-1 contacts for AR Visor (updated at 5 Hz, 0 raycasts in Draw3D!)
mdu_det_arSoftRf        = [];            // Cached soft RF probability / jammer wave contacts for Sensor Bag / LPDA + AR Visor!
mdu_det_arScoutPings    = [];            // Ephemeral static last-known ground contact rings from friendly Scout UAVs (9s fade, NO moving wallhack!)
mdu_det_arIconDiamond   = getText (configFile >> "CfgInGameUI" >> "Cursor" >> "lock_target");
if (mdu_det_arIconDiamond == "") then {mdu_det_arIconDiamond = "\a3\ui_f\data\map\markers\military\objective_ca.paa";};
mdu_det_arIconBox       = getText (configFile >> "CfgInGameUI" >> "Cursor" >> "select_target");
if (mdu_det_arIconBox == "") then {mdu_det_arIconBox = "\a3\ui_f\data\map\markers\military\box_ca.paa";};

// Modifier key state (distinguishes Right Ctrl from Left Ctrl stance-adjust)
mdu_det_lctrlDown       = false;
mdu_det_rctrlDown       = false;

// Attach Display 46 key tracker once mission display exists
[
    {!isNull (findDisplay 46)},
    {
        private _disp = findDisplay 46;
        _disp displayAddEventHandler ["KeyDown", {
            params ["", "_dik", "", "_ctrl"];
            if (_dik == 29) exitWith {mdu_det_lctrlDown = true; false};   // DIK_LCONTROL
            if (_dik == 157) exitWith {mdu_det_rctrlDown = true; false};  // DIK_RCONTROL
            if (!_ctrl) then {
                mdu_det_lctrlDown = false;
                mdu_det_rctrlDown = false;
            };
            false
        }];
        _disp displayAddEventHandler ["KeyUp", {
            params ["", "_dik"];
            if (_dik == 29) then {mdu_det_lctrlDown = false;};
            if (_dik == 157) then {mdu_det_rctrlDown = false;};
            false
        }];
    }
] call CBA_fnc_waitUntilAndExecute;

// Setup ACE3 Self-Interaction (or vanilla addAction fallback if ACE3 is not loaded)
[] call MDU_fnc_setupACEActions;

// Note: Contact DLC's campaign EM scripts are intentionally NOT terminated at PostInit.
// fn_updateSpectrumDevice only takes over while holding MDU_EW_Gun (or vanilla hgun_esd_01_F
// when mdu_detector_overrideContactEM is enabled outside CfgContact), leaving Contact intact!

// ============================================================================
// PER-FRAME / PERIODIC HANDLERS
// ============================================================================

// 1) Fast UI refresh loop (20 Hz) — smooth MW2 rotating compass, sweep & blips
[
    {
        if (isNull player || {!alive player}) exitWith {
            if (mdu_det_hudOpen) then {
                ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutText ["", "PLAIN"];
                mdu_det_hudOpen = false;
            };
            if (!isNull mdu_det_camera) then {
                [false] call MDU_fnc_updateCamera;
            };
        };

        // Hide / close if player lost the detector item while requireItem is true
        if !([] call MDU_fnc_hasDetector) exitWith {
            if (mdu_det_hudOpen) then {
                ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutText ["", "PLAIN"];
                mdu_det_hudOpen = false;
            };
            if (!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])) then {
                closeDialog 0;
            };
            if (!isNull mdu_det_camera) then {
                [false] call MDU_fnc_updateCamera;
            };
        };

        // Update active display (Dialog takes priority over HUD while open)
        private _dlg = uiNamespace getVariable ["MDU_Detector_Dialog", displayNull];
        private _hud = uiNamespace getVariable ["MDU_Detector_HUD", displayNull];

        if (!isNull _dlg) then {
            [_dlg, true] call MDU_fnc_updateDisplay;
        } else {
            if (mdu_det_hudOpen) then {
                if (isNull _hud) then {
                    ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutRsc ["MDU_Detector_HUD", "PLAIN", 0, false];
                } else {
                    [_hud, false] call MDU_fnc_updateDisplay;
                };
            };
        };
    },
    0.075
] call CBA_fnc_addPerFrameHandler;

// 2) Core scan & background 3D audio loop (5 Hz) — runs EVEN WHEN HUD IS CLOSED!
[
    {
        if (isNull player || {!alive player}) exitWith {
            mdu_det_lastContacts = [];
            mdu_det_knownDrones = [];
            mdu_det_scnPings = createHashMap;
            mdu_det_lastPing = [];
        };

        // Safety reset if game lost focus / Zeus opened while Ctrl was held
        if (!isNull (findDisplay 49) || {!isNull (findDisplay 312)}) then {
            mdu_det_lctrlDown = false;
            mdu_det_rctrlDown = false;
        };

        private _hasDet = [] call MDU_fnc_hasDetector;
        private _isUnconscious = (lifeState player == "INCAPACITATED") || {player getVariable ["ACE_isUnconscious", false]};
        private _rd1ActiveNow = _hasDet && {mdu_det_powerOn} && {!_isUnconscious};
        if (_rd1ActiveNow isNotEqualTo mdu_det_lastRd1Net) then {
            mdu_det_lastRd1Net = _rd1ActiveNow;
            player setVariable ["mdu_rd1_active", _rd1ActiveNow, true];
        };

        // Check if wearing or within 100m of a friendly MDU Sensor/Data-Relay Backpack (works for Scanner & RD-1!)
        private _pSide = side group player;
        private _sensorBoost = [player] call MDU_fnc_hasSensorBag;
        if (!_sensorBoost) then {
            {
                if (!isNull _x && {alive _x} && {_x != player} && {side group _x == _pSide} && {(player distance _x) <= 100} && {[_x] call MDU_fnc_hasSensorBag}) exitWith {
                    _sensorBoost = true;
                };
            } forEach allPlayers;
        };
        mdu_det_hasSensorBoost = _sensorBoost;

        // Check local RF noise from nearby active Jammer Backpacks & Static/Vehicle Jammers!
        private _noise = 0;
        {
            if (!isNull _x && {alive _x}) then {
                private _st = _x getVariable ["mdu_jammerState", [false, 0, 0]];
                if (_st param [0, false]) then {
                    private _jRad = _st param [1, 100];
                    private _jPwr = _st param [2, 1];
                    private _jDist = player distance _x;
                    if (_jPwr >= 2 && {_jDist <= 45}) then {
                        _noise = _noise max (0.45 + 0.50 * (1 - (_jDist / 45)));
                    } else {
                        if (_jPwr == 1 && {_jDist <= 18}) then {
                            _noise = _noise max (0.20 * (1 - (_jDist / 18)));
                        };
                    };
                    // Also trigger strong RF NOISE when standing inside an enemy static/vehicle jammer bubble!
                    private _jSide = _x getVariable ["mdu_jammerSide", side group _x];
                    if ([_pSide, _jSide] call BIS_fnc_sideIsEnemy && {_jDist <= _jRad}) then {
                        _noise = _noise max (0.38 + 0.55 * (1 - (_jDist / (_jRad max 1))));
                    };
                };
            };
        } forEach (allPlayers + (missionNamespace getVariable ["mdu_jammer_staticSources", []]));
        mdu_det_rfNoiseLevel = _noise;

        if (!_rd1ActiveNow) then {
            mdu_det_lastContacts = [];
            mdu_det_lastJammers = [];
            mdu_det_arRd1Visible = [];
            if (!_hasDet || {!mdu_det_powerOn}) then {
                mdu_det_knownDrones = [];
            };
            if (!isNull mdu_det_camera) then {
                [false] call MDU_fnc_updateCamera;
            };
        } else {
            private _prevTier = mdu_det_triTier;
            private _maxCap  = missionNamespace getVariable ["mdu_detector_maxRange", 1000];
            private _soloCap = (missionNamespace getVariable ["mdu_detector_soloRange", 300]) min _maxCap;
            private _useTri  = missionNamespace getVariable ["mdu_detector_triangulation", true];

            if (_sensorBoost) then {
                mdu_det_triTier = 3; // Full 1000m Sensor Array!
                mdu_det_triCount = 3;
                mdu_det_effMaxRange = _maxCap;
            } else {
                if (!_useTri) then {
                    mdu_det_triTier = 2; // Classic solo pinpoint radar when triangulation disabled in CBA
                    mdu_det_triCount = 3;
                    mdu_det_effMaxRange = _maxCap;
                } else {
                    // Count spaced friendly RD-1 nodes within 180m (at least 12m apart so stacked players can't fake trilateration!)
                    private _nodes = 1;
                    private _pool = if (isMultiplayer) then {allPlayers} else {units group player};
                    {
                        if (!isNull _x && {alive _x} && {_x != player} && {side group _x == _pSide}) then {
                            private _d = player distance _x;
                            if (_d >= 12 && {_d <= 180}) then {
                                private _peerActive = (_x getVariable ["mdu_rd1_active", false]) || {!isPlayer _x && {"MDU_DroneDetector" in (items _x)}};
                                if (_peerActive) then {_nodes = _nodes + 1;};
                            };
                        };
                    } forEach _pool;
                    mdu_det_triCount = _nodes;
                    if (_nodes >= 3) then {
                        mdu_det_triTier = 2; // 3+ spaced RD-1 nodes -> true pinpoint squad triangulation!
                        mdu_det_effMaxRange = ((_soloCap * 1.5) max 450) min _maxCap;
                    } else {
                        if (_nodes == 2) then {
                            mdu_det_triTier = 1; // 2 spaced RD-1 nodes -> rough directional sector!
                            mdu_det_effMaxRange = ((_soloCap * 1.2) max 350) min _maxCap;
                        } else {
                            mdu_det_triTier = 0; // Solo pocket RD-1 -> Tsukorok Signal Meter (300m beep + bar graph + live CAM!)
                            mdu_det_effMaxRange = _soloCap;
                        };
                    };
                };
            };

            if (mdu_det_triTier != _prevTier && {mdu_det_hudOpen}) then {
                playSound "MDU_UI_Click";
            };

            // Scale the 3 selectable range rings smoothly to current effMaxRange (without ever changing HUD size!)
            private _rMax = mdu_det_effMaxRange;
            mdu_det_ranges = [
                ((round ((_rMax * 0.35) / 25)) * 25) max 100,
                ((round ((_rMax * 0.65) / 25)) * 25) max 150,
                round _rMax
            ];
            private _selRange = (mdu_det_ranges select mdu_det_rangeIdx) min _rMax;

            mdu_det_lastContacts = [player, _selRange, false] call MDU_fnc_scanDrones;
            mdu_det_lastJammers  = [player, (_selRange max 500), true] call MDU_fnc_scanJammers;

            // Optional arcade AR Visor close-range LOS cache (<= 300m; DISABLED by default so only LPDA tags appear in AR Visor!)
            if ((missionNamespace getVariable ["mdu_detector_arRd1Link", false]) && {[player] call MDU_fnc_hasArGoggles}) then {
                private _eye = eyePos player;
                private _visList = [];
                {
                    _x params ["_d", "_dist"];
                    if (_dist <= 300 && {alive _d} && {_d isKindOf "Air"}) then {
                        private _tPos = (getPosASL _d) vectorAdd [0, 0, 0.25];
                        if (!terrainIntersectASL [_eye, _tPos] && {!(lineIntersects [_eye, _tPos, player, _d])}) then {
                            _visList pushBack _d;
                        };
                    };
                } forEach mdu_det_lastContacts;
                mdu_det_arRd1Visible = _visList;
            } else {
                mdu_det_arRd1Visible = [];
            };

            // Background 3D audio alerts & proximity beeps (heard by teammates!)
            [] call MDU_fnc_updateAudio;

            // Maintain live PiP camera if enabled + cache terrain occlusion here (0 raycasts in 13 Hz UI loop!)
            if (mdu_det_camOpen && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}) then {
                private _anyUi = mdu_det_hudOpen || {!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])};
                [_anyUi] call MDU_fnc_updateCamera;
                if (!isNull mdu_det_camTarget && {alive mdu_det_camTarget}) then {
                    mdu_det_camOccluded = terrainIntersectASL [eyePos player, (getPosASL mdu_det_camTarget) vectorAdd [0, 0, 0.3]];
                } else {
                    mdu_det_camOccluded = false;
                };
            } else {
                mdu_det_camOccluded = false;
                if (!isNull mdu_det_camera) then {
                    [false] call MDU_fnc_updateCamera;
                };
            };
        };

        // Dynamically refresh live side/color of all active LPDA AR tags (so hijacked drones IMMEDIATELY flip RED [OPFOR] -> BLUE [BLUFOR]!)
        private _now5Hz = diag_tickTime;
        if (!isNil "mdu_det_scnPings" && {count mdu_det_scnPings > 0}) then {
            private _deadPingKeys = [];
            {
                _y params ["_pObj", "_pExp", "_pAlly", "", "", "", ["_pCat", ""]];
                if (isNull _pObj || {!alive _pObj} || {_now5Hz >= _pExp}) then {
                    _deadPingKeys pushBack _x;
                } else {
                    if (_pCat != "JAMMER") then {
                        private _liveSide = side group _pObj;
                        if (_liveSide isEqualTo sideUnknown || {_liveSide isEqualTo civilian}) then {
                            _liveSide = [east, west, independent, civilian] param [getNumber (configOf _pObj >> "side"), sideUnknown];
                        };
                        private _liveMeta = switch (_liveSide) do {
                            case east:        {["OPFOR",  [1.00, 0.34, 0.28, 1]]};
                            case west:        {["BLUFOR", [0.36, 0.78, 1.00, 1]]};
                            case independent: {["INDEP",  [0.36, 0.96, 0.52, 1]]};
                            case civilian:    {["CIVIL",  [0.92, 0.92, 0.88, 1]]};
                            default           {[_pAlly, _y select 3]};
                        };
                        if ((_liveMeta select 0) != _pAlly) then {
                            _y set [2, _liveMeta select 0];
                            _y set [3, _liveMeta select 1];
                            private _lp = missionNamespace getVariable ["mdu_det_lastPing", []];
                            if ((count _lp >= 4) && {(_lp select 0) isEqualTo _pObj}) then {
                                _lp set [2, _liveMeta select 0];
                                _lp set [3, _liveMeta select 1];
                            };
                        };
                    };
                };
            } forEach mdu_det_scnPings;
            {mdu_det_scnPings deleteAt _x;} forEach _deadPingKeys;
        };

        // Prune expired ephemeral Scout ground contact rings (9s fade)
        if !(mdu_det_arScoutPings isEqualTo []) then {
            mdu_det_arScoutPings = mdu_det_arScoutPings select {_now5Hz < (_x select 1)};
        };

        // Soft RF Probability & Jammer Wave cache for MDU AR Visor (Sensor Backpack OR handheld EW Gun LPDA Scanner!)
        // Runs at 5 Hz so Draw3D stays 0-raycast & ultra-fast; Fiber-Optic drones stay 100% invisible!
        private _wantSoftRf = (missionNamespace getVariable ["mdu_detector_arRfOverlay", true]) &&
            {!_isUnconscious} &&
            {[player] call MDU_fnc_hasArGoggles};
        private _lpdaActive = (missionNamespace getVariable ["mdu_esd_activeRole", ""]) == "SCANNER";
        private _sensorArOn = _sensorBoost && {_rd1ActiveNow};
        if (_wantSoftRf && {_sensorArOn || _lpdaActive}) then {
            private _softList = [];
            private _handheldOnly = !_sensorArOn;
            private _rfRange = if (_sensorArOn) then {mdu_det_effMaxRange max 600} else {1200};
            private _drnPool = if (_rd1ActiveNow && {!(mdu_det_lastContacts isEqualTo [])}) then {
                mdu_det_lastContacts
            } else {
                [player, _rfRange, false] call MDU_fnc_scanDrones
            };
            private _jamPool = if (_rd1ActiveNow && {!(mdu_det_lastJammers isEqualTo [])}) then {
                mdu_det_lastJammers
            } else {
                [player, _rfRange, true] call MDU_fnc_scanJammers
            };

            private _dCnt = 0;
            {
                if (_dCnt >= 6) exitWith {};
                _x params ["_dObj", "_dDist", "", "", ["_dFreq", 433]];
                if (!isNull _dObj && {alive _dObj} && {_dDist <= _rfRange}) then {
                    private _seed = (abs ((getNumber (configOf _dObj >> "cost")) + (count (str _dObj) * 37) + (_forEachIndex * 53))) mod 360;
                    _softList pushBack [_dObj, _dDist, _dFreq, false, _handheldOnly, _seed];
                    _dCnt = _dCnt + 1;
                };
            } forEach _drnPool;

            if (missionNamespace getVariable ["mdu_detector_jammerEsm", true]) then {
                private _jCnt = 0;
                {
                    if (_jCnt >= 4) exitWith {};
                    _x params ["_jObj", "_jDist"];
                    if (!isNull _jObj && {alive _jObj} && {_jObj != player}) then {
                        private _seed = (130 + (_forEachIndex * 71)) mod 360;
                        _softList pushBack [_jObj, _jDist, 2400, true, _handheldOnly, _seed];
                        _jCnt = _jCnt + 1;
                    };
                } forEach _jamPool;
            };
            mdu_det_arSoftRf = _softList;
        } else {
            mdu_det_arSoftRf = [];
        };

        // Rebuild HUD live if the user dragged grid_MDU_HUD in Arma's Layout Editor (Esc -> Options -> Layout)
        if ((missionNamespace getVariable ["mdu_detector_hudCorner", "BOTTOM_RIGHT"]) == "LAYOUT_EDITOR" && {mdu_det_hudOpen}) then {
            private _lx = profileNamespace getVariable ["igui_grid_mdu_hud_x", -99];
            private _ly = profileNamespace getVariable ["igui_grid_mdu_hud_y", -99];
            if (
                (abs (_lx - (missionNamespace getVariable ["mdu_det_lastLayoutX", _lx])) > 0.001) ||
                {abs (_ly - (missionNamespace getVariable ["mdu_det_lastLayoutY", _ly])) > 0.001}
            ) then {
                mdu_det_lastLayoutX = _lx;
                mdu_det_lastLayoutY = _ly;
                [] call MDU_fnc_rebuildHudIfOpen;
            };
        };
    },
    0.20
] call CBA_fnc_addPerFrameHandler;

// 2b) Responsive EW Spectrum Gun & 3D Pistol LCD loop (10 Hz; instant 0.002ms exit when not holding EW gun!)
[
    {
        if (isNull player || {!alive player}) exitWith {};
        [] call MDU_fnc_updateSpectrumDevice;
    },
    0.10
] call CBA_fnc_addPerFrameHandler;

// 3) Client-only MDU C-UAS AR Visor 3D Projection (0 server CPU; instant exit when not wearing MDU_Goggles_AR!)
addMissionEventHandler ["Draw3D", {
    if (isNull player || {!alive player} || {visibleMap} || {dialog}) exitWith {};
    if !([player] call MDU_fnc_hasArGoggles) exitWith {};
    // Avoid overlapping with C-UAS Launcher's own optical CLU sight box
    if ((currentWeapon player) == "MDU_Launcher_CUAS" && {cameraView == "GUNNER"}) exitWith {};

    private _now = diag_tickTime;
    private _drawn = [];

    // (A) Actively Scanner-tagged drones (yours OR shared by friendly spotters within 500m — persists while holding shotgun/launcher!)
    private _cuasPreTgt = if ((currentWeapon player) == "MDU_Launcher_CUAS") then {missionNamespace getVariable ["mdu_cuas_target", objNull]} else {objNull};
    private _cuasLocked = missionNamespace getVariable ["mdu_cuas_locked", false];
    private _cuasProg   = round ((missionNamespace getVariable ["mdu_cuas_lockProg", 0]) * 100);
    private _cuasLoaded = if (!isNull _cuasPreTgt) then {player ammo "MDU_Launcher_CUAS"} else {1};

    private _pings = missionNamespace getVariable ["mdu_det_scnPings", nil];
    if (!isNil "_pings" && {count _pings > 0}) then {
        (getCameraViewDirection player) params ["_cvx", "_cvy"];
        private _camHdg = ((_cvx atan2 _cvy) mod 360 + 360) mod 360;
        private _edgeLCount = 0;
        private _edgeRCount = 0;
        {
            _y params ["_d", "_exp", "_ally", "_col", "_name"];
            if (!isNull _d && {alive _d} && {_now < _exp}) then {
                private _rem = _exp - _now;
                private _alpha = if (_rem < 5) then {(_rem / 5) max 0.25} else {0.92};
                private _dist = round (player distance _d);
                private _pos = _d modelToWorldVisual [0, 0, 0.18];

                private _scr = worldToScreen _pos;
                private _onScreen = (count _scr >= 2) && {
                    (_scr select 0) >= (safeZoneX + 0.03) &&
                    {(_scr select 0) <= (safeZoneX + safeZoneW - 0.03)} &&
                    {(_scr select 1) >= (safeZoneY + 0.03)} &&
                    {(_scr select 1) <= (safeZoneY + safeZoneH - 0.03)}
                };

                if (_onScreen) then {
                    if (_d isEqualTo _cuasPreTgt) then {
                        private _pCol = if (_cuasLocked) then {
                            if (_cuasLoaded > 0) then {[0.24, 1.00, 0.46, 0.98]} else {[1.00, 0.30, 0.24, 0.96]}
                        } else {
                            [1.00, 0.78, 0.20, 0.95]
                        };
                        private _pTxt = if (_cuasLocked) then {
                            if (_cuasLoaded > 0) then {format ["PRE-LOCK %1m [FIRE]", _dist]} else {format ["RELOAD (%1m)", _dist]}
                        } else {
                            format ["LINK %1%% | %2m", _cuasProg, _dist]
                        };
                        drawIcon3D [mdu_det_arIconDiamond, _pCol, _pos, 1.12, 1.12, 0, _pTxt, 2, 0.032, "PuristaBold", "center", false];
                    } else {
                        private _c = [_col select 0, _col select 1, _col select 2, _alpha];
                        drawIcon3D [mdu_det_arIconDiamond, _c, _pos, 0.92, 0.92, 0, format ["[%1] %2 | %3m", _ally, _name, _dist], 2, 0.029, "PuristaBold", "center", false];
                    };
                } else {
                    // Off-screen peripheral AR Visor directional chevron (< / >) for LPDA-tagged targets!
                    private _relYaw = (((player getDir _d) - _camHdg + 540) mod 360) - 180;
                    private _isLeft = (_relYaw < 0);
                    private _slot = if (_isLeft) then {_edgeLCount} else {_edgeRCount};
                    if (_slot < 3) then {
                        if (_isLeft) then {_edgeLCount = _edgeLCount + 1;} else {_edgeRCount = _edgeRCount + 1;};
                        private _edgePos = positionCameraToWorld [if (_isLeft) then {-0.54} else {0.54}, 0.08 - (_slot * 0.075), 1.0];
                        private _edgeTxt = if (_isLeft) then {format ["< [%1] %2m", _ally, _dist]} else {format ["[%1] %2m >", _ally, _dist]};
                        private _eCol = [_col select 0, _col select 1, _col select 2, _alpha * 0.88];
                        drawIcon3D ["", _eCol, _edgePos, 0, 0, 0, _edgeTxt, 2, 0.030, "PuristaBold", if (_isLeft) then {"left"} else {"right"}, false];
                    };
                };
                _drawn pushBack _d;
            };
        } forEach _pings;
    };

    // (B) Untagged RF signature currently under Scanner Antenna aim -> amber preview / live 1.5s scan progress!
    private _aimObj = missionNamespace getVariable ["mdu_esd_scnAimObj", objNull];
    if (!isNull _aimObj && {alive _aimObj} && {!(_aimObj in _drawn)}) then {
        private _dist = round (player distance _aimObj);
        private _pos = _aimObj modelToWorldVisual [0, 0, 0.18];
        private _holdProg = round ((missionNamespace getVariable ["mdu_det_scnHoldProg", 0]) * 100);
        private _aTxt = if (_holdProg > 5) then {
            format ["SCAN %1%% | %2m", _holdProg, _dist]
        } else {
            format ["RF? %1m [HOLD LMB]", _dist]
        };
        private _aCol = if (_holdProg > 5) then {[0.42, 0.96, 1.00, 0.94]} else {[1.00, 0.78, 0.22, 0.88]};
        drawIcon3D [mdu_det_arIconBox, _aCol, _pos, 1.00, 1.00, 0, _aTxt, 2, 0.028, "PuristaMedium", "center", false];
        _drawn pushBack _aimObj;
    };

    // (C) Optional RD-1 Detector close-range LOS link (<= 300m, muted amber, NO free IFF — Scanner still required for IFF!)
    if !(mdu_det_arRd1Visible isEqualTo []) then {
        {
            if (!isNull _x && {alive _x} && {!(_x in _drawn)}) then {
                private _dist = round (player distance _x);
                private _pos = _x modelToWorldVisual [0, 0, 0.18];
                drawIcon3D [mdu_det_arIconBox, [0.95, 0.72, 0.24, 0.58], _pos, 0.72, 0.72, 0, format ["RF %1m", _dist], 2, 0.025, "PuristaMedium", "center", false];
                _drawn pushBack _x;
            };
        } forEach mdu_det_arRd1Visible;
    };

    // (D) Realistic Soft RF Probability Halos & Jammer Emission Waves (Sensor Backpack OR EW Gun LPDA + AR Visor!)
    //     Shows neutral frequency/bearing probability lobe with realistic DF angular uncertainty (NO free IFF wallhack!).
    //     Holding LMB with LPDA Scanner decodes & snaps it into an exact alliance-colored hard lock in Section (A)!
    if !(mdu_det_arSoftRf isEqualTo []) then {
        private _camEye = AGLToASL (positionCameraToWorld [0, 0, 0]);
        private _camFwd = vectorNormalized (getCameraViewDirection player);
        private _ringN = 8;
        {
            _x params ["_obj", "_dApprox", "_freqMHz", "_isJam", "_handheld", "_seed"];
            if (!isNull _obj && {alive _obj} && {!(_obj in _drawn)}) then {
                private _trueASL = (getPosASL _obj) vectorAdd [0, 0, if (_isJam) then {1.4} else {0.2}];
                private _toVec = _trueASL vectorDiff _camEye;
                private _trueDist = vectorMagnitude _toVec;
                if (_trueDist > 3) then {
                    private _toDir = _toVec vectorMultiply (1 / _trueDist);
                    private _dotCam = _camFwd vectorDotProduct _toDir;
                    // Handheld LPDA shows forward ~52 deg scan cone; Sensor DF-Array shows full on-screen hemisphere
                    private _minDot = if (_handheld) then {0.61} else {0.28};
                    if (_dotCam > _minDot) then {
                        private _rBasis = _toDir vectorCrossProduct [0, 0, 1];
                        if (vectorMagnitude _rBasis < 0.05) then {_rBasis = [1, 0, 0];} else {_rBasis = vectorNormalized _rBasis;};
                        private _uBasis = vectorNormalized (_rBasis vectorCrossProduct _toDir);

                        // Realistic DF angular uncertainty jitter (tighter +/-2.6 deg with Sensor Bag, looser +/-5.5 deg handheld)
                        private _uncDeg = if (_isJam) then {3.8} else {if (_handheld) then {5.5} else {2.6}};
                        private _jitRad = ((_trueDist * (tan _uncDeg)) max 0.9) min 22;
                        private _phase = (_now * 38) + _seed;
                        private _estASL = _trueASL
                            vectorAdd (_rBasis vectorMultiply (_jitRad * 0.52 * sin _phase))
                            vectorAdd (_uBasis vectorMultiply (_jitRad * 0.42 * cos (_phase * 0.77)));

                        // Pulsing 3D RF probability / interference wave ring scaled softly with distance
                        private _wavePhase = ((_now * (if (_isJam) then {1.35} else {0.75})) + (_seed / 360)) mod 1;
                        private _ringR = ((_trueDist * (if (_isJam) then {0.022} else {0.015})) max 0.65 min 9.5) * (0.65 + (0.65 * _wavePhase));
                        private _ringA = (if (_isJam) then {0.72} else {0.48}) * (1 - (0.65 * _wavePhase));
                        private _rCol = if (_isJam) then {[0.96, 0.30, 0.98, _ringA]} else {[0.32, 0.88, 0.96, _ringA]};

                        private _prevPt = [];
                        private _firstPt = [];
                        for "_k" from 0 to (_ringN - 1) do {
                            private _ang = _k * (360 / _ringN);
                            private _pt = ASLToAGL (
                                _estASL
                                vectorAdd (_rBasis vectorMultiply ((cos _ang) * _ringR))
                                vectorAdd (_uBasis vectorMultiply ((sin _ang) * _ringR))
                            );
                            if (_k == 0) then {
                                _firstPt = _pt;
                            } else {
                                drawLine3D [_prevPt, _pt, _rCol, if (_isJam) then {2.6} else {1.8}];
                            };
                            _prevPt = _pt;
                        };
                        drawLine3D [_prevPt, _firstPt, _rCol, if (_isJam) then {2.6} else {1.8}];

                        // Secondary expanding pulse arc for active RF jammers (unmistakable broadband interference wave!)
                        if (_isJam) then {
                            private _wp2 = (_wavePhase + 0.5) mod 1;
                            private _r2 = ((_trueDist * 0.022) max 0.65 min 9.5) * (0.65 + (0.65 * _wp2));
                            private _c2 = [0.96, 0.30, 0.98, 0.52 * (1 - (0.65 * _wp2))];
                            private _p2Prev = [];
                            private _p2First = [];
                            for "_k" from 0 to (_ringN - 1) do {
                                private _ang = (_k * (360 / _ringN)) + 22.5;
                                private _pt = ASLToAGL (_estASL vectorAdd (_rBasis vectorMultiply ((cos _ang) * _r2)) vectorAdd (_uBasis vectorMultiply ((sin _ang) * _r2)));
                                if (_k == 0) then {_p2First = _pt;} else {drawLine3D [_p2Prev, _pt, _c2, 1.8];};
                                _p2Prev = _pt;
                            };
                            drawLine3D [_p2Prev, _p2First, _c2, 1.8];
                        };

                        // Rounded range band (nearest 25m) + realistic confidence % — ZERO alliance/model wallhack!
                        private _rngStep = if (_handheld) then {50} else {25};
                        private _estDist = ((round (_trueDist / _rngStep)) * _rngStep) max _rngStep;
                        private _estAGL = ASLToAGL _estASL;
                        if (_isJam) then {
                            drawIcon3D ["", [0.98, 0.44, 1.00, 0.86], _estAGL, 0, 0, 0, format ["EW JAM ~2.4GHz | ~%1m", _estDist], 2, 0.026, "PuristaBold", "center", false];
                        } else {
                            private _baseProb = if (_handheld) then {78} else {91};
                            private _prob = round (((_baseProb - ((_trueDist / 38) min 28)) + (3 * sin (_now * 90 + _seed))) max 48 min 96);
                            private _freqLbl = if (_freqMHz >= 1000) then {format ["%1GHz", (round (_freqMHz / 100)) / 10]} else {format ["%1MHz", round _freqMHz]};
                            drawIcon3D ["", [0.44, 0.92, 0.98, 0.76], _estAGL, 0, 0, 0, format ["RF ~%1 | ~%2m (%3%%)", _freqLbl, _estDist, _prob], 2, 0.024, "PuristaMedium", "center", false];
                        };
                    };
                };
            };
        } forEach mdu_det_arSoftRf;
    };

    // (E) Ephemeral Static Last-Known Scout Ground Contact Pings (~9s fade, anchored at last-seen coordinate — NO moving wallhack!)
    if !(mdu_det_arScoutPings isEqualTo []) then {
        private _camEyeS = AGLToASL (positionCameraToWorld [0, 0, 0]);
        private _camFwdS = vectorNormalized (getCameraViewDirection player);
        {
            _x params ["_sPosASL", "_sExp", "_sCat", "_sT0"];
            private _rem = _sExp - _now;
            if (_rem > 0) then {
                private _toS = _sPosASL vectorDiff _camEyeS;
                private _dS = vectorMagnitude _toS;
                if (_dS > 8 && {_dS <= 1500} && {(_camFwdS vectorDotProduct (_toS vectorMultiply (1 / _dS))) > 0.35}) then {
                    private _frac = (_rem / ((_sExp - _sT0) max 1)) max 0 min 1;
                    private _aS = 0.62 * _frac;
                    private _ringR = ((_dS * 0.014) max 1.1 min 7.5) * (0.85 + 0.35 * (1 - _frac));
                    private _colS = if (_sCat == "VEH") then {[1.00, 0.72, 0.24, _aS]} else {[0.95, 0.80, 0.36, _aS]};
                    private _cAGL = ASLToAGL (_sPosASL vectorAdd [0, 0, 1.2]);
                    private _pPrev = [];
                    private _pFirst = [];
                    for "_k" from 0 to 5 do {
                        private _ang = _k * 60;
                        private _pt = _cAGL vectorAdd [(cos _ang) * _ringR, (sin _ang) * _ringR, 0];
                        if (_k == 0) then {_pFirst = _pt;} else {drawLine3D [_pPrev, _pt, _colS, 1.8];};
                        _pPrev = _pt;
                    };
                    drawLine3D [_pPrev, _pFirst, _colS, 1.8];
                    private _dBand = ((round (_dS / 25)) * 25) max 25;
                    drawIcon3D ["", [1.00, 0.84, 0.42, (_aS * 1.15) min 0.78], _cAGL vectorAdd [0, 0, 0.8], 0, 0, 0, format ["SCOUT: %1? ~%2m", _sCat, _dBand], 2, 0.023, "PuristaMedium", "center", false];
                };
            };
        } forEach mdu_det_arScoutPings;
    };
}];
