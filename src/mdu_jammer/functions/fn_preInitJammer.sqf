/*
 * Author: Maxwa
 * Registers CBA Keybinds for MDU Jammer Backpack:
 *   - Right Ctrl + J -> Jammer Backpack ON/OFF
 *   - Right Ctrl + U -> Cycle Jammer Power (LOW / MED / HIGH)
 *   - Right Ctrl + R -> Reload Jammer Backpack Battery (< 50%)
 * (Note: MDU EW Spectrum Gun reloads directly with the normal R key while held!)
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_jammer_preInitDone", false]) exitWith {};
mdu_jammer_preInitDone = true;

#include "\a3\ui_f\hpp\defineDIKCodes.inc"

private _addonName = "Maxwa's Drone Utilities";

// Right Ctrl + J -> Toggle Jammer Backpack ON/OFF
[
    _addonName,
    "mdu_jammer_toggle",
    ["Jammer Backpack: Power ON/OFF", "Turns your equipped MDU RF Jammer Backpack on or off."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if !([player] call MDU_fnc_hasJammerBag) exitWith {false};
        [] call MDU_fnc_toggleJammerBag;
        true
    },
    {},
    [DIK_J, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + U -> Cycle Jammer Backpack Power (LOW / MED / HIGH)
[
    _addonName,
    "mdu_jammer_power",
    ["Jammer Backpack: Cycle Power (LOW/MED/HIGH)", "Increases jamming radius (50m / 100m / 175m) at the cost of faster UAV battery drain."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if !([player] call MDU_fnc_hasJammerBag) exitWith {false};
        [] call MDU_fnc_cycleJammerPower;
        true
    },
    {},
    [DIK_U, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + R -> Reload Jammer Backpack Battery (< 50%)
[
    _addonName,
    "mdu_jammer_reload_bag",
    ["Jammer Backpack: Swap UAV Battery", "Inserts a fresh ACE_UAVBattery or MDU EW Power Cell into your Jammer Backpack (below reload threshold, default 50%)."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if !([player] call MDU_fnc_hasJammerBag) exitWith {false};
        ["BAG"] call MDU_fnc_reloadJammer;
        true
    },
    {},
    [DIK_R, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + T -> Load / Swap C-UAS Launcher CLU Battery
[
    _addonName,
    "mdu_jammer_reload_clu",
    ["C-UAS Launcher CLU: Load Battery", "Inserts an MDU EW Power Cell or ACE_UAVBattery into your MDU C-UAS Interceptor Launcher optical CLU."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if ((secondaryWeapon player) != "MDU_Launcher_CUAS") exitWith {false};
        ["CLU"] call MDU_fnc_reloadJammer;
        true
    },
    {},
    [DIK_T, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + O -> MDU Drone Command Terminal: Open Clickable Swarm Command Panel
[
    _addonName,
    "mdu_cmd_swarm_status",
    ["MDU Drone Terminal: Open Swarm Command Panel", "Opens the clickable MDU Swarm Command Panel (5 target-filter checkmarks, Hard Strike, Scout Camera Strike, Escort, Air-Defense CAP)."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if !([player] call MDU_fnc_hasMduTerminal) exitWith {false};
        [] call MDU_fnc_openDroneCommand;
        true
    },
    {},
    [DIK_O, [false, true, false]]
] call CBA_fnc_addKeybind;
