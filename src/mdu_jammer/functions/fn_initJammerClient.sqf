/*
 * Author: Maxwa
 * Client-side initialization for MDU Jammer Backpack & MDU EW Spectrum Gun.
 * Wires Left Mouse transmit AND normal R-key battery reload while holding the MDU EW Gun!
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_jammer_clientInitDone", false]) exitWith {};
mdu_jammer_clientInitDone = true;

mdu_jam_active          = false;
mdu_jam_powerIdx        = 1;        // 0 = LOW (50m), 1 = MED (100m), 2 = HIGH / OVERDRIVE (200m)
mdu_jam_effectMode      = missionNamespace getVariable ["mdu_jammer_defaultEffect", "CRASH"];
mdu_jam_lastHumTime     = 0;
mdu_jam_esdFireDown     = false;
mdu_jam_esdFireStart    = 0;
mdu_det_scnPingReq      = false;
mdu_jam_esdCharge       = 100;
mdu_jam_gunPowerIdx     = 1;        // 0 = ECO (55% rng, 0.5x drain), 1 = STD (100%), 2 = BOOST (150% rng, 2.25x drain)
mdu_jam_esdTarget       = objNull;
mdu_jam_esdProgress     = 0;
mdu_jam_lastPulseSound  = 0;
mdu_jam_lastEmptyBuzz   = 0;
mdu_jam_swappingAntenna = false;
mdu_ew_dockHeightPx     = 0;

// Track Left Mouse transmit & normal R-key reload while holding MDU EW Spectrum Gun
[
    {!isNull (findDisplay 46)},
    {
        private _disp = findDisplay 46;
        _disp displayAddEventHandler ["MouseButtonDown", {
            params ["", "_btn"];
            if (_btn == 0 && {!visibleMap} && {!dialog} && {alive player} && {[currentWeapon player] call MDU_fnc_isEwGun}) then {
                mdu_jam_esdFireDown = true;
                mdu_jam_esdFireStart = diag_tickTime;
                if ((missionNamespace getVariable ["mdu_esd_activeRole", "NONE"]) == "SCANNER") then {
                    mdu_det_scnPingReq = true;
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
            if (isNull player || {!alive player}) exitWith {false};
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

// Client PFH (~6.6 Hz): backpack battery drain, 3D hum, EMP Gun transmit, and unified corner HUD
[
    {
        [] call MDU_fnc_updateJammerClient;
        [] call MDU_fnc_updateEmpGun;
        [] call MDU_fnc_updateJammerHud;
    },
    0.15
] call CBA_fnc_addPerFrameHandler;
