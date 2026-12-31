/*
 * Author: Maxwa
 * Adds optional mod-dependent EW & C-UAS items to MDU_Box_EW on the server:
 *   - ACE_UAVBattery (if ACE3 is loaded)
 *   - DB_fpv_battery (if ArmaFPV / Crocus is loaded)
 *   - GM HK 512 12G shotgun + 100x MDU 7Rnd Tungsten Tracer Buckshot & Airburst Flak Slugs (if GM is loaded)
 *   - Western Sahara AA-40 12G auto-shotgun + 100x MDU 20Rnd Tungsten Tracer Buckshot & Airburst Flak Slugs (if WS is loaded)
 */

params [["_box", objNull, [objNull]]];

if (!isServer || {isNull _box}) exitWith {};
if (_box getVariable ["mdu_crateFilled", false]) exitWith {};
_box setVariable ["mdu_crateFilled", true, true];

if (isClass (configFile >> "CfgWeapons" >> "ACE_UAVBattery")) then {
    _box addItemCargoGlobal ["ACE_UAVBattery", 1000];
};

if (isClass (configFile >> "CfgMagazines" >> "DB_fpv_battery")) then {
    _box addMagazineCargoGlobal ["DB_fpv_battery", 200];
} else {
    if (isClass (configFile >> "CfgWeapons" >> "DB_fpv_battery")) then {
        _box addItemCargoGlobal ["DB_fpv_battery", 200];
    };
};

if (isClass (configFile >> "CfgWeapons" >> "gm_hk512_ris_wud")) then {
    _box addWeaponCargoGlobal ["gm_hk512_ris_wud", 50];
    if (isClass (configFile >> "CfgWeapons" >> "gm_hk512_wud")) then {
        _box addWeaponCargoGlobal ["gm_hk512_wud", 50];
    };
    _box addMagazineCargoGlobal ["MDU_7Rnd_12GA_CUAS_Tungsten", 500];
    _box addMagazineCargoGlobal ["MDU_7Rnd_12GA_CUAS_Flak", 500];
    _box addMagazineCargoGlobal ["MDU_7Rnd_12GA_CUAS_FlakLR", 500];
    _box addMagazineCargoGlobal ["MDU_7Rnd_12GA_CUAS_Slug", 500];
    _box addMagazineCargoGlobal ["MDU_7Rnd_12GA_CUAS_FRAG12", 250];
};

if (isClass (configFile >> "CfgWeapons" >> "sgun_aa40_lxWS")) then {
    _box addWeaponCargoGlobal ["sgun_aa40_lxWS", 50];
    _box addMagazineCargoGlobal ["MDU_20Rnd_12GA_CUAS_Tungsten", 500];
    _box addMagazineCargoGlobal ["MDU_20Rnd_12GA_CUAS_Flak", 500];
    _box addMagazineCargoGlobal ["MDU_20Rnd_12GA_CUAS_FlakLR", 500];
    _box addMagazineCargoGlobal ["MDU_20Rnd_12GA_CUAS_Slug", 500];
    _box addMagazineCargoGlobal ["MDU_20Rnd_12GA_CUAS_FRAG12", 250];
};
