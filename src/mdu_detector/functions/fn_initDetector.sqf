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
mdu_det_rangeIdx        = 1;             // 0 = 250m, 1 = 500m, 2 = 1000m
mdu_det_ranges          = [250, 500, 1000];
mdu_det_modeIdx         = 0;             // 0 = ARC (MW2 semicircle HDG-UP), 1 = 360 (HDG-UP), 2 = N-UP
mdu_det_modes           = ["ARC", "360", "N-UP"];
mdu_det_hostileOnly     = false;         // FLT toggle: false = ALL RF, true = HOSTILE
mdu_det_camIndex        = 0;             // Active camera channel index
mdu_det_camTarget       = objNull;       // Currently intercepted drone object
mdu_det_camera          = objNull;       // Active PiP camera object
mdu_det_lastContacts    = [];            // Latest sorted scan results
mdu_det_knownDrones     = [];            // Drones already alerted with "new contact" double-beep
mdu_det_nextBeepTime    = 0;             // Next proximity beep diag_tickTime
mdu_det_lastNewAlert    = 0;             // Anti-spam cooldown for simultaneous swarm spawn
mdu_det_spectrumActive  = false;         // Tracks whether we currently control #EM_Values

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
    0.05
] call CBA_fnc_addPerFrameHandler;

// 2) Core scan & background 3D audio loop (4 Hz) — runs EVEN WHEN HUD IS CLOSED!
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

        if (!_hasDet || {!mdu_det_powerOn} || {_isUnconscious}) then {
            mdu_det_lastContacts = [];
            if (!_hasDet || {!mdu_det_powerOn}) then {
                mdu_det_knownDrones = [];
            };
            if (!isNull mdu_det_camera) then {
                [false] call MDU_fnc_updateCamera;
            };
        } else {
            // Respect server/mission CBA cap on max range and hostile filter
            private _maxCap = missionNamespace getVariable ["mdu_detector_maxRange", 1000];
            private _selRange = (mdu_det_ranges select mdu_det_rangeIdx) min _maxCap;
            private _allowHostile = missionNamespace getVariable ["mdu_detector_allowHostileFilter", true];
            if (!_allowHostile && {mdu_det_hostileOnly}) then {
                mdu_det_hostileOnly = false;
            };

            // Scan using maxCap for audio early warning when HUD is closed, or selected range when open
            private _scanRange = if (mdu_det_hudOpen || {!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])}) then {
                _selRange
            } else {
                _selRange
            };

            mdu_det_lastContacts = [player, _scanRange, mdu_det_hostileOnly] call MDU_fnc_scanDrones;

            // Background 3D audio alerts & proximity beeps (heard by teammates!)
            [] call MDU_fnc_updateAudio;

            // Maintain live PiP camera if enabled
            if (mdu_det_camOpen && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}) then {
                private _anyUi = mdu_det_hudOpen || {!isNull (uiNamespace getVariable ["MDU_Detector_Dialog", displayNull])};
                [_anyUi] call MDU_fnc_updateCamera;
            } else {
                if (!isNull mdu_det_camera) then {
                    [false] call MDU_fnc_updateCamera;
                };
            };
        };

        // 3) Live Contact Spectrum Device (hgun_esd_01_F) scanning
        [] call MDU_fnc_updateSpectrumDevice;
    },
    0.10
] call CBA_fnc_addPerFrameHandler;
