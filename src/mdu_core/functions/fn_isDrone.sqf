/*
 * Author: Maxwa
 * Checks if an object qualifies as a detectable unmanned vehicle (UAV, FPV, UGV, USV, etc.).
 *
 * Arguments:
 * 0: Vehicle <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh || {!alive _veh}) exitWith {false};
if (_veh isKindOf "CAManBase" || {_veh isKindOf "Thing"}) exitWith {false};
if (_veh getVariable ["mdu_ignoreDrone", false]) exitWith {false};

private _typeL = toLower (typeOf _veh);
if (_typeL in (missionNamespace getVariable ["mdu_core_blacklistParsed", []])) exitWith {false};

// Explicit override via script/module or CBA extra classnames
private _isExplicit = (_veh getVariable ["mdu_isDrone", false]) || {_typeL in (missionNamespace getVariable ["mdu_core_extraParsed", []])};

// Standard Arma UAV/UGV detection (covers Crocus, Tura, Darter, Pelican, Greyhawk, Stomper, UGV_02, etc.)
private _isEngineUav = _isExplicit || {unitIsUAV _veh} || {getNumber (configOf _veh >> "isUav") == 1};
if (!_isEngineUav) exitWith {false};

// Static autonomous turrets (e.g. Mk30A, Praetorian SAM)
if (_veh isKindOf "StaticWeapon") exitWith {
    missionNamespace getVariable ["mdu_core_detectStaticTurrets", false]
};

// Unmanned ground vehicles (Stomper, ED-1D/E, etc.) and naval USVs
if (_veh isKindOf "LandVehicle" || {_veh isKindOf "Ship"}) exitWith {
    missionNamespace getVariable ["mdu_core_detectUGV", true]
};

// Flying UAVs / FPVs / Quadcopters / Fixed-wing drones
_veh isKindOf "Air"
