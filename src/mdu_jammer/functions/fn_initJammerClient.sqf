/*
 * Author: Maxwa
 * Client-side initialization for MDU Jammer Backpack & MDU EW Spectrum Gun.
 * Wires Left Mouse transmit AND normal R-key battery reload while holding the MDU EW Gun!
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_jammer_clientInitDone", false]) exitWith {};
mdu_jammer_clientInitDone = true;

mdu_jam_active          = false;
mdu_jam_smartMode       = false;    // SMART / Auto-Reactive mode (pairs with RD-1: 0.10x standby drain, auto-TX on threat!)
mdu_jam_smartTxUntil    = 0;        // diag_tickTime until current reactive jam burst ends
mdu_jam_powerIdx        = 1;        // 0 = LOW (50m), 1 = MED (100m), 2 = HIGH / OVERDRIVE (200m)
mdu_tre_bagJamId        = "";       // Optional @LT_TRE active jammer ID for backpack
mdu_tre_bagWatts        = 0;
mdu_tre_gunJamId        = "";       // Optional @LT_TRE active jammer ID for EW gun EMP
mdu_tre_gunWatts        = 0;
mdu_jam_lastHumTime     = 0;
mdu_jam_esdFireDown     = false;
mdu_jam_esdFireStart    = 0;
mdu_det_scnPingReq      = false;
mdu_jam_esdCharge       = 100;
mdu_jam_gunPowerIdx     = 1;        // 0 = ECO (50% rng, 0.5x drain), 1 = STD (100%), 2 = BOOST (150% rng, 1.5x drain)
mdu_jam_esdTarget       = objNull;
mdu_jam_esdProgress     = 0;
mdu_jam_lastPulseSound  = 0;
mdu_jam_lastEmptyBuzz   = 0;
mdu_jam_swappingAntenna = false;
mdu_ew_dockHeightPx     = 0;
mdu_cuas_target         = objNull;
mdu_cuas_lockProg       = 0;
mdu_cuas_locked         = false;
mdu_cuas_acquiring      = false;    // True while seeker is actively mid-locking (1-99%): blocks accidental premature fire!
mdu_cuas_arPreLocked    = false;
mdu_cuas_dist           = 0;
mdu_cuas_lastTone       = 0;
mdu_cuas_lockDenyUntil  = 0;
mdu_cuas_midLockDenyUntil = 0;
mdu_cuas_cluCharge      = 0;        // Starts unpowered (0%): load an MDU_Battery / ACE_UAVBattery via RCtrl+T or Scroll!

// Resolve native Arma 3 optical targeting cursor textures once (100% vanilla, 0 missing-texture risk!)
mdu_cuas_iconTrack = getText (configFile >> "CfgInGameUI" >> "Cursor" >> "select_target");
if (mdu_cuas_iconTrack == "") then {mdu_cuas_iconTrack = "\a3\ui_f\data\map\markers\military\box_ca.paa";};
mdu_cuas_iconLock = getText (configFile >> "CfgInGameUI" >> "Cursor" >> "lock_target");
if (mdu_cuas_iconLock == "") then {mdu_cuas_iconLock = "\a3\ui_f\data\map\markers\military\objective_ca.paa";};

// Track Left Mouse transmit & normal R-key reload while holding MDU EW Spectrum Gun
[
    {!isNull (findDisplay 46)},
    {
        private _disp = findDisplay 46;
        _disp displayAddEventHandler ["MouseButtonDown", {
            params ["", "_btn"];
            if (_btn == 0 && {!visibleMap} && {!dialog} && {alive player} && {lifeState player != "INCAPACITATED"} && {!(player getVariable ["ACE_isUnconscious", false])}) then {
                private _cw = currentWeapon player;
                if ([_cw] call MDU_fnc_isEwGun) exitWith {
                    mdu_jam_esdFireDown = true;
                    mdu_jam_esdFireStart = diag_tickTime;
                    false
                };
                // C-UAS Launcher fire-safety gate:
                // 1) If CBA Require Optical Lock is enabled: block LMB until 100% LOCK.
                // 2) Even with dumbfire enabled (default): NEVER allow premature firing while mid-lock (1-99%)!
                //    Player can fire ONLY on pure dumbfire (no target acquiring) OR at 100% LOCK!
                if (_cw == "MDU_Launcher_CUAS" && {!(missionNamespace getVariable ["mdu_cuas_locked", false])}) then {
                    if (missionNamespace getVariable ["mdu_jammer_cuasRequireLock", false]) exitWith {
                        mdu_cuas_lockDenyUntil = diag_tickTime + 1.4;
                        playSound "MDU_UI_Click";
                        true
                    };
                    if (missionNamespace getVariable ["mdu_cuas_acquiring", false]) exitWith {
                        mdu_cuas_midLockDenyUntil = diag_tickTime + 0.9;
                        playSound "MDU_UI_Click";
                        true
                    };
                };
            };
            false
        }];
        _disp displayAddEventHandler ["MouseButtonUp", {
            params ["", "_btn"];
            if (_btn == 0) then {
                mdu_jam_esdFireDown = false;
            };
            false
        }];
        // Normal Reload key (R) reloads the MDU EW Spectrum Gun battery (<50%),
        // and standard Zeroing Up/Down (Page Up / Page Down) adjusts Gun range & power level!
        _disp displayAddEventHandler ["KeyDown", {
            params ["", "_dik", "_shift", "_ctrl", "_alt"];
            if (_shift || {_ctrl} || {_alt} || {visibleMap} || {dialog}) exitWith {false};
            if (isNull player || {!alive player} || {lifeState player == "INCAPACITATED"} || {player getVariable ["ACE_isUnconscious", false]}) exitWith {false};
            if !([currentWeapon player] call MDU_fnc_isEwGun) exitWith {false};
            if (_dik in (actionKeys "reloadMagazine")) exitWith {
                ["GUN"] call MDU_fnc_reloadJammer;
                true
            };
            if (_dik in (actionKeys "zeroingUp")) exitWith {
                [1] call MDU_fnc_cycleGunPower;
                true
            };
            if (_dik in (actionKeys "zeroingDown")) exitWith {
                [-1] call MDU_fnc_cycleGunPower;
                true
            };
            false
        }];
    }
] call CBA_fnc_waitUntilAndExecute;

[] call MDU_fnc_setupJammerActions;

// Respawn-safe FiredMan hook for MDU C-UAS Optical Micro-Interceptor Launcher (guides locked shots + soft-launch on all shots!)
["unit", {
    params ["_newUnit", "_oldUnit"];
    ["BAG", false] call MDU_fnc_syncTreJammer;
    ["GUN", false] call MDU_fnc_syncTreJammer;
    // Clear any active laser beam, jammer bubble, or EMP TX beacon cleanly on death / respawn / unit switch!
    mdu_jam_esdFireDown = false;
    mdu_laser_localOn = false;
    mdu_ew_txSyncedEmp = [false, 0];
    if (!isNull _oldUnit) then {
        _oldUnit setVariable ["mdu_laser_beam", [false], true];
        _oldUnit setVariable ["mdu_jammerState", [false, 0, 0], true];
        _oldUnit setVariable ["mdu_ew_txActive", [false, 0, 0], true];
    };
    if (!isNull _oldUnit && {!alive _oldUnit}) then {
        mdu_jam_active = false;
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        mdu_cuas_cluCharge = 0;
    };
    if (isNull _newUnit || {_newUnit getVariable ["mdu_cuas_firedEhAdded", false]}) exitWith {};
    _newUnit setVariable ["mdu_cuas_firedEhAdded", true];
    _newUnit addEventHandler ["FiredMan", {
        params ["_unit", "_weapon", "", "", "_ammo", "_magazine", "_projectile"];
        if (_weapon == "Throw" && {_ammo == "MDU_Ammo_NetLauncher" || {_magazine == "MDU_NetLauncher_Tube"}}) exitWith {
            [_unit, [], [], _projectile] call MDU_fnc_fireNetLauncher;
        };
        if (_ammo in ["MDU_Ammo_40mm_Drone40_Recon", "MDU_Ammo_40mm_Drone40_HE", "MDU_Ammo_40mm_Drone40_Jammer"]) exitWith {
            private _d40Var = switch (_ammo) do {
                case "MDU_Ammo_40mm_Drone40_HE":     {"HE"};
                case "MDU_Ammo_40mm_Drone40_Jammer": {"JAMMER"};
                default                              {"RECON"};
            };
            [_unit, _projectile, _d40Var] call MDU_fnc_launchDrone40;
        };
        if (_ammo == "MDU_Ammo_40mm_Pike_Launch") exitWith {
            [_unit, _projectile] call MDU_fnc_launchPikeMissile;
        };
        if (_weapon == "MDU_Launcher_CUAS" && {!isNull _projectile}) then {
            private _tgt = missionNamespace getVariable ["mdu_cuas_target", objNull];
            private _unlimClu = missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false];
            private _hasCluPwr = _unlimClu || {(missionNamespace getVariable ["mdu_cuas_cluCharge", 0]) > 0.1};
            private _locked = _hasCluPwr && {(missionNamespace getVariable ["mdu_cuas_locked", false])} && {!isNull _tgt} && {alive _tgt};
            [_projectile, if (_locked) then {_tgt} else {objNull}, _unit] call MDU_fnc_guideCuasMissile;
            if (_locked) then {
                if (!_unlimClu) then {
                    private _shots = (missionNamespace getVariable ["mdu_jammer_cuasShotsPerBattery", 5]) max 1;
                    mdu_cuas_cluCharge = ((mdu_cuas_cluCharge - (100 / _shots)) max 0);
                    if (mdu_cuas_cluCharge <= 0.1) then {
                        mdu_cuas_cluCharge = 0;
                        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.15], 1.2, 1.0, 12];
                    };
                };
                mdu_cuas_lockProg = 0;
                mdu_cuas_locked = false;
            };
        };
    }];

    // Preserve real Jammer Backpack battery charge across Ground/Crate/Vehicle drop & teammate pickup in MP.
    // Arma 3 backpack sub-containers have NO netId (variables on them don't replicate!), so we store the charge
    // stack on the networked parent container (GroundWeaponHolder / Crate / Vehicle) on Put AND pop it on Take!
    _newUnit addEventHandler ["Put", {
        params ["_unit", "_container", "_item"];
        private _clsL = toLower _item;
        if (_clsL find "mdu_jammer_bag_" == 0 && {!isNull _container}) then {
            private _chg = missionNamespace getVariable ["mdu_jam_lastCharge", 100];
            private _q = +(_container getVariable ["mdu_jammerBagCharges", []]);
            _q pushBack [_clsL, _chg];
            _container setVariable ["mdu_jammerBagCharges", _q, true];
            mdu_jam_lastBagPutAt = diag_tickTime;
        };
    }];

    _newUnit addEventHandler ["Take", {
        params ["_unit", "_container", "_item"];
        private _clsL = toLower _item;
        if (_clsL find "mdu_jammer_bag_" == 0 && {!isNull _container}) then {
            private _q = +(_container getVariable ["mdu_jammerBagCharges", []]);
            private _idx = -1;
            for "_i" from ((count _q) - 1) to 0 step -1 do {
                if (((_q select _i) param [0, ""]) == _clsL) exitWith {_idx = _i;};
            };
            if (_idx >= 0) then {
                private _val = (_q select _idx) param [1, 100];
                _q deleteAt _idx;
                _container setVariable ["mdu_jammerBagCharges", _q, true];
                mdu_jam_lastCharge = _val;
                mdu_jam_lastBagTakeAt = diag_tickTime;
                private _bc = backpackContainer _unit;
                if (!isNull _bc) then {
                    _bc setVariable ["mdu_jammerCharge", _val, false];
                };
            };
        };
    }];
}, true] call CBA_fnc_addPlayerEventHandler;

// ACE Advanced Throwing (Shift + G) hook for MDU Disposable Anti-Drone Net Tube (zero double-trigger via projectile guard!)
["ace_firedPlayer", {
    params ["_unit", "_weapon", "", "", "_ammo", "_magazine", "_projectile"];
    if (_unit == player && {_weapon == "Throw"} && {_ammo == "MDU_Ammo_NetLauncher" || {_magazine == "MDU_NetLauncher_Tube"}}) then {
        [_unit, [], [], _projectile] call MDU_fnc_fireNetLauncher;
    };
}] call CBA_fnc_addEventHandler;

// Client-side Draw3D: renders live MDU 3D Infrared/Visible C-UAS Laser beams, 3D Kevlar Nets & C-UAS Launcher CLU optics!
addMissionEventHandler ["Draw3D", {
    [] call MDU_fnc_drawLasers3D;
    [] call MDU_fnc_drawNets3D;
    if (!isNull (uiNamespace getVariable ["MDU_CuasOptics_Display", displayNull])) then {
        [] call MDU_fnc_updateCuasOptics;
    };
    if (isNull player || {!alive player} || {visibleMap} || {dialog}) exitWith {};
    if ((currentWeapon player) != "MDU_Launcher_CUAS") exitWith {};
    if (cameraView != "GUNNER") exitWith {};
    if (!(missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false]) && {(missionNamespace getVariable ["mdu_cuas_cluCharge", 0]) <= 0.1}) exitWith {};
    private _tgt = missionNamespace getVariable ["mdu_cuas_target", objNull];
    if (isNull _tgt || {!alive _tgt}) exitWith {};

    private _pos = _tgt modelToWorldVisual [0, 0, 0.15];
    private _locked = missionNamespace getVariable ["mdu_cuas_locked", false];
    private _prog = round ((missionNamespace getVariable ["mdu_cuas_lockProg", 0]) * 100);
    private _dist = round (missionNamespace getVariable ["mdu_cuas_dist", player distance _tgt]);
    private _loaded = player ammo "MDU_Launcher_CUAS";

    private _col = if (_locked) then {
        if (_loaded > 0) then {[0.24, 1.00, 0.46, 0.96]} else {[1.00, 0.30, 0.24, 0.95]}
    } else {
        [1.00, 0.74, 0.18, 0.90]
    };
    private _icon = if (_locked) then {mdu_cuas_iconLock} else {mdu_cuas_iconTrack};
    private _sz = if (_locked) then {1.15} else {0.95 + (0.25 * (1 - (_prog / 100)))};
    private _txt = if (_locked) then {
        if (_loaded > 0) then {format ["LOCK %1m", _dist]} else {format ["RELOAD (%1m)", _dist]}
    } else {
        if (diag_tickTime < (missionNamespace getVariable ["mdu_cuas_midLockDenyUntil", 0])) then {
            format ["HOLD FIRE! %1%%", _prog]
        } else {
            format ["TRK %1%% | %2m", _prog, _dist]
        }
    };

    drawIcon3D [_icon, _col, _pos, _sz, _sz, 0, _txt, 2, 0.032, "PuristaBold", "center", false];
}];

// Client PFH (~6.6 Hz): backpack battery drain, 3D hum, EMP Gun, C-UAS optical seeker, UAV link sync, and unified corner HUD
[
    {
        if (!isNull player) then {
            private _cu = getConnectedUAV player;
            if (_cu isNotEqualTo (missionNamespace getVariable ["mdu_lastSyncedUav", objNull])) then {
                mdu_lastSyncedUav = _cu;
                player setVariable ["mdu_linkedUav", _cu, true];
            };

            // Inject 1-click [MDU SWARM COMMAND PANEL] button directly inside Arma's UAV Terminal (RscDisplayAVTerminal, IDD 160)!
            private _avDisp = findDisplay 160;
            if (!isNull _avDisp && {[player] call MDU_fnc_hasMduTerminal}) then {
                private _btnSwarm = _avDisp displayCtrl 94890;
                if (isNull _btnSwarm) then {
                    private _b1 = _avDisp ctrlCreate ["MDU_RscButton", 94890];
                    _b1 ctrlSetPosition [safeZoneX + safeZoneW * 0.34, safeZoneY + safeZoneH * 0.008, safeZoneW * 0.21, safeZoneH * 0.036];
                    _b1 ctrlSetBackgroundColor [0.09, 0.34, 0.22, 0.96];
                    _b1 ctrlSetTextColor [0.86, 1.00, 0.92, 1];
                    _b1 ctrlSetFontHeight (0.022 * safeZoneH);
                    _b1 ctrlSetText "MDU SWARM COMMAND (RCtrl+O)";
                    _b1 ctrlSetTooltip "Open the clickable MDU Drone Swarm Command Panel (select individual drones, 5 Target Filters, Escort, Hard Strike, Scout Cam Strike)";
                    _b1 ctrlAddEventHandler ["ButtonClick", {
                        private _d160 = findDisplay 160;
                        if (!isNull _d160) then {_d160 closeDisplay 2;};
                        [] spawn {
                            uiSleep 0.05;
                            [] call MDU_fnc_openDroneCommand;
                        };
                    }];
                    _b1 ctrlCommit 0;

                    private _b2 = _avDisp ctrlCreate ["MDU_RscButton", 94891];
                    _b2 ctrlSetPosition [safeZoneX + safeZoneW * 0.556, safeZoneY + safeZoneH * 0.008, safeZoneW * 0.145, safeZoneH * 0.036];
                    _b2 ctrlSetFontHeight (0.019 * safeZoneH);
                    _b2 ctrlSetTooltip "Arm/Disarm 2-Man Launch-Tube Camera for next friendly 40mm Drone40 fired within 35m";
                    _b2 ctrlAddEventHandler ["ButtonClick", {
                        [] call MDU_fnc_toggleDrone40CamLink;
                    }];
                    _b2 ctrlCommit 0;
                };
                private _b2Upd = _avDisp displayCtrl 94891;
                if (!isNull _b2Upd) then {
                    private _armed = player getVariable ["mdu_gl_watchNextDrone40", false];
                    _b2Upd ctrlSetText (if (_armed) then {"DRONE40 CAM: ARMED"} else {"DRONE40 CAM: OFF"});
                    _b2Upd ctrlSetBackgroundColor (if (_armed) then {[0.08, 0.34, 0.42, 0.96]} else {[0.10, 0.14, 0.16, 0.90]});
                    _b2Upd ctrlCommit 0;
                };
            };
        };
        [] call MDU_fnc_updateJammerClient;
        [] call MDU_fnc_updateEmpGun;
        [] call MDU_fnc_updateLaserDazzler;
        [] call MDU_fnc_updateCuasLauncher;
        [] call MDU_fnc_updateJammerHud;
    },
    0.15
] call CBA_fnc_addPerFrameHandler;
