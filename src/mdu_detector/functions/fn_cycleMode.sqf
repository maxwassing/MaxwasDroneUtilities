/*
 * Author: Maxwa
 * Cycles radar geometry/orientation mode:
 *   0 = ARC  (MW2 Heartbeat-Sensor style upper semicircle, Heading-Up - default!)
 *   1 = 360  (Full circle, Heading-Up)
 *   2 = N-UP (Full circle, North-Up)
 */

if !([] call MDU_fnc_hasDetector) exitWith {};

mdu_det_modeIdx = (mdu_det_modeIdx + 1) mod (count mdu_det_modes);
playSound "MDU_UI_Click";
[] call MDU_fnc_rebuildHudIfOpen;
