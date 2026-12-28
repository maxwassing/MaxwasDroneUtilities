/*
 * Author: Maxwa
 * Adds optional mod-dependent EW items to MDU_Box_EW on the server:
 *   - ACE_UAVBattery (if ACE3 is loaded)
 *   - DB_fpv_battery (if ArmaFPV / Crocus is loaded)
 */

params [["_box", objNull, [objNull]]];

if (!isServer || {isNull _box}) exitWith {};
if (_box getVariable ["mdu_crateFilled", false]) exitWith {};
_box setVariable ["mdu_crateFilled", true, true];

if (isClass (configFile >> "CfgWeapons" >> "ACE_UAVBattery")) then {
    _box addItemCargoGlobal ["ACE_UAVBattery", 16];
};

if (isClass (configFile >> "CfgMagazines" >> "DB_fpv_battery")) then {
    _box addMagazineCargoGlobal ["DB_fpv_battery", 8];
} else {
    if (isClass (configFile >> "CfgWeapons" >> "DB_fpv_battery")) then {
        _box addItemCargoGlobal ["DB_fpv_battery", 8];
    };
};
