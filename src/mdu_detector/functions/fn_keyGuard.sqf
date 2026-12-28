/*
 * Author: Maxwa
 * Guards default Ctrl keybinds so Left Ctrl + W/A/S/D (Arma stance adjust)
 * does NOT trigger MDU Detector actions when mdu_detector_rightCtrlOnly is enabled.
 * If the player holds Right Ctrl, or rebound keys to non-Ctrl, this returns true.
 *
 * Return Value:
 * <BOOL> true = execute action, false = pass through to Arma
 */

if (isNull player || {!alive player}) exitWith {false};
if (!isNull (findDisplay 312)) exitWith {false}; // Ignore while in Zeus interface

// Block only if Right-Ctrl guard is enabled AND Left Ctrl is held without Right Ctrl
if (missionNamespace getVariable ["mdu_detector_rightCtrlOnly", true] && {mdu_det_lctrlDown} && {!mdu_det_rctrlDown}) exitWith {false};

if !([] call MDU_fnc_hasDetector) exitWith {false};

true
