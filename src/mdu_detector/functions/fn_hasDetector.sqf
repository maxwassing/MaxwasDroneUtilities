/*
 * Author: Maxwa
 * Checks whether the local player is allowed to use the MDU Drone Detector.
 *
 * Return Value:
 * <BOOL>
 */

if (isNull player || {!alive player}) exitWith {false};
if !(missionNamespace getVariable ["mdu_detector_requireItem", true]) exitWith {true};

"MDU_DroneDetector" in (items player)
