/*
 * Author: Maxwa
 * Registers CBA Keybind (Right Ctrl + N) for Drone Hijacking / Spectrum Mode Override.
 * Uses N to avoid Arma 3 & ACE3 conflicts (H = ACE Medical, T = Thermal, R = Reload).
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_hijack_preInitDone", false]) exitWith {};
mdu_hijack_preInitDone = true;

#include "\a3\ui_f\hpp\defineDIKCodes.inc"

[
    "Maxwa's Drone Utilities",
    "mdu_hijack_action",
    ["Hijack Drone / Override ESD Role", "Without Spectrum Device: hijacks the nearest visible hostile RF drone/UGV. While holding Spectrum Device: manually cycles EMP_GUN / HIJACKER / SCANNER role."],
    {
        if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {missionNamespace getVariable ["mdu_det_lctrlDown", false]} && {!(missionNamespace getVariable ["mdu_det_rctrlDown", false])}) exitWith {false};
        if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {false};
        if ([currentWeapon player] call MDU_fnc_isEwGun) then {
            [] call MDU_fnc_toggleEsdHijackMode;
        } else {
            [] call MDU_fnc_startTerminalHijack;
        };
        true
    },
    {},
    [DIK_N, [false, true, false]]
] call CBA_fnc_addKeybind;
