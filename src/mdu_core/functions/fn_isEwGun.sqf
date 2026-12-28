/*
 * Author: Maxwa
 * Checks if a weapon classname is the MDU EW Spectrum Gun (or optionally vanilla Contact hgun_esd_01_F).
 *
 * Arguments:
 * 0: Weapon Classname <STRING> (default: currentWeapon player)
 *
 * Return Value:
 * <BOOL>
 */

params [["_wpn", currentWeapon player, [""]]];

private _wL = toLower _wpn;
if (_wL == "mdu_ew_gun") exitWith {true};

// Vanilla Contact Spectrum Device is also supported when overrideContactEM is enabled
// and we are not inside an official Contact campaign mission (CfgContact)
(_wL == "hgun_esd_01_f") &&
    {missionNamespace getVariable ["mdu_detector_overrideContactEM", true]} &&
    {!(isClass (missionConfigFile >> "CfgContact"))}
