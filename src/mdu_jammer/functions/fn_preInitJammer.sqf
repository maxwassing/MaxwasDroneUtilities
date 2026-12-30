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

// Right Ctrl + R -> Reload C-UAS Launcher CLU Battery (when holding launcher) OR Jammer Backpack Battery
[
    _addonName,
    "mdu_jammer_reload_bag",
    ["Jammer Bag / C-UAS CLU: Swap Battery", "Inserts a fresh MDU EW Power Cell or ACE_UAVBattery into your C-UAS Launcher CLU (when holding launcher) or Jammer Backpack."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if ((currentWeapon player) == "MDU_Launcher_CUAS") exitWith {
            ["CLU"] call MDU_fnc_reloadJammer;
            true
        };
        if ([player] call MDU_fnc_hasJammerBag) exitWith {
            ["BAG"] call MDU_fnc_reloadJammer;
            true
        };
        if ((secondaryWeapon player) == "MDU_Launcher_CUAS") exitWith {
            ["CLU"] call MDU_fnc_reloadJammer;
            true
        };
        false
    },
    {},
    [DIK_R, [false, true, false]]
] call CBA_fnc_addKeybind;
