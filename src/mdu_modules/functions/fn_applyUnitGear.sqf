/*
 * Author: Maxwa
 * Adds MDU Detector, optional Contact Spectrum Device, and optional Jammer Backpack + Batteries
 * on the machine where the unit is local.
 */

params [
    ["_unit", objNull, [objNull]],
    ["_addESD", false, [false]],
    ["_ant", "", [""]],
    ["_addJammer", false, [false]]
];

if (isNull _unit || {!local _unit}) exitWith {};

if !("MDU_DroneDetector" in (items _unit)) then {
    if (_unit canAdd "MDU_DroneDetector") then {
        _unit addItem "MDU_DroneDetector";
    } else {
        _unit addItemToVest "MDU_DroneDetector";
    };
};

if (_addESD) then {
    private _gunCls = if (isClass (configFile >> "CfgWeapons" >> "MDU_EW_Gun")) then {"MDU_EW_Gun"} else {"hgun_esd_01_F"};
    if (isClass (configFile >> "CfgWeapons" >> _gunCls)) then {
        _unit addWeapon _gunCls;
        if (_ant != "" && {isClass (configFile >> "CfgWeapons" >> _ant)}) then {
            _unit addHandgunItem _ant;
        };
    };
};

if (_addJammer && {isClass (configFile >> "CfgVehicles" >> "MDU_Jammer_Bag_Black")}) then {
    removeBackpack _unit;
    _unit addBackpack "MDU_Jammer_Bag_Black";
    private _batClass = if (isClass (configFile >> "CfgWeapons" >> "ACE_UAVBattery")) then {"ACE_UAVBattery"} else {"MDU_Battery"};
    for "_i" from 1 to 3 do {
        if (_unit canAddItemToBackpack _batClass) then {
            _unit addItemToBackpack _batClass;
        };
    };
};

// If both EW Gun & Backpack/Vest have space, give spare MDU antennas for scroll-wheel swapping
if (_addESD && {isClass (configFile >> "CfgWeapons" >> "MDU_EW_Gun")}) then {
    {
        if (_x != _ant && {isClass (configFile >> "CfgWeapons" >> _x)} && {_unit canAdd _x}) then {
            _unit addItem _x;
        };
    } forEach ["MDU_Antenna_Scanner", "MDU_Antenna_Jammer", "MDU_Antenna_Hijack", "MDU_Antenna_Dazzler"];
};
