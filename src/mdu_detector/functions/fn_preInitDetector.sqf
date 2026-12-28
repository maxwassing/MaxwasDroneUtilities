/*
 * Author: Maxwa
 * Registers CBA Keybinds during PreInit so they appear immediately in
 * Controls -> Addon Options -> Maxwa's Drone Utilities.
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_detector_preInitDone", false]) exitWith {};
mdu_detector_preInitDone = true;

#include "\a3\ui_f\hpp\defineDIKCodes.inc"

private _addonName = "Maxwa's Drone Utilities";

// Right Ctrl + D -> Toggle compact MW2-style Radar HUD
[
    _addonName,
    "mdu_toggle_hud",
    ["Toggle Drone Radar HUD", "Shows or hides the compact drone radar in the corner while moving and shooting. Background 3D beeps continue when powered on."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [] call MDU_fnc_toggleHUD;
        true
    },
    {},
    [DIK_D, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + S -> Open clickable Interactive Settings / Mode
[
    _addonName,
    "mdu_toggle_interactive",
    ["Open Detector Menu (Clickable)", "Opens the clickable MDU Detector interface to adjust range, mode, filter, audio, and live camera channels."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [] call MDU_fnc_toggleInteractive;
        true
    },
    {},
    [DIK_S, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + B -> Toggle Detector Power / Audio Beeping
[
    _addonName,
    "mdu_toggle_audio",
    ["Toggle Detector 3D Beeps", "Mutes or unmutes the 3D audible drone alert & proximity beeps (works even when the radar HUD is closed)."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [] call MDU_fnc_toggleAudio;
        true
    },
    {},
    [DIK_B, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + A -> Toggle Live PiP Video Intercept (CAM)
[
    _addonName,
    "mdu_toggle_cam",
    ["Toggle Live Camera Intercept", "Turns live analog PiP drone camera intercept on or off."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [] call MDU_fnc_toggleCam;
        true
    },
    {},
    [DIK_A, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + Q -> Previous Camera Channel (or Decrease Range when CAM is off)
[
    _addonName,
    "mdu_prev_channel",
    ["Previous Camera Channel / Zoom In", "Switches to the previous detected drone camera channel when CAM is open, or steps radar range down."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [-1] call MDU_fnc_cycleChannel;
        true
    },
    {},
    [DIK_Q, [false, true, false]]
] call CBA_fnc_addKeybind;

// Right Ctrl + E -> Next Camera Channel (or Increase Range when CAM is off)
[
    _addonName,
    "mdu_next_channel",
    ["Next Camera Channel / Zoom Out", "Switches to the next detected drone camera channel when CAM is open, or steps radar range up."],
    {
        if !([] call MDU_fnc_keyGuard) exitWith {false};
        [1] call MDU_fnc_cycleChannel;
        true
    },
    {},
    [DIK_E, [false, true, false]]
] call CBA_fnc_addKeybind;
