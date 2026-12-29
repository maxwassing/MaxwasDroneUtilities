/*
 * Author: Maxwa
 * Adds optional mod-dependent EW & C-UAS items to MDU_Box_EW on the server:
 *   - ACE_UAVBattery (if ACE3 is loaded)
 *   - DB_fpv_battery (if ArmaFPV / Crocus is loaded)
 *   - Western Sahara AA-40 12G auto-shotgun + 100x buckshot drums (if WS is loaded)
 */

params [["_box", objNull, [objNull]]];

if (!isServer || {isNull _box}) exitWith {};
if (_box getVariable ["mdu_crateFilled", false]) exitWith {};
_box setVariable ["mdu_crateFilled", true, true];

if (isClass (configFile >> "CfgWeapons" >> "ACE_UAVBattery")) then {
    _box addItemCargoGlobal ["ACE_UAVBattery", 100];
};

if (isClass (configFile >> "CfgMagazines" >> "DB_fpv_battery")) then {
    _box addMagazineCargoGlobal ["DB_fpv_battery", 40];
} else {
    if (isClass (configFile >> "CfgWeapons" >> "DB_fpv_battery")) then {
        _box addItemCargoGlobal ["DB_fpv_battery", 40];
    };
};

if (isClass (configFile >> "CfgWeapons" >> "sgun_aa40_lxWS")) then {
    _box addWeaponCargoGlobal ["sgun_aa40_lxWS", 2];
    if (isClass (configFile >> "CfgMagazines" >> "20Rnd_12Gauge_AA40_Pellets_lxWS")) then {
        _box addMagazineCargoGlobal ["20Rnd_12Gauge_AA40_Pellets_lxWS", 100];
    };
};
