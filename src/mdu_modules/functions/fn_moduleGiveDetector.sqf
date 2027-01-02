/*
 * Author: Maxwa
 * Eden & Zeus Module: Give MDU Drone Detector (+ optional Spectrum Device & Jammer Backpack)
 * to synced units, vehicles, or ammo boxes.
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};

private _count = (_logic getVariable ["ItemCount", 4]) max 1;
private _giveESD = _logic getVariable ["GiveSpectrumDevice", false];
private _antenna = _logic getVariable ["SpectrumAntenna", "MDU_Antenna_Jammer"];
private _giveJammer = _logic getVariable ["GiveJammerBag", false];
private _gunClass = if (isClass (configFile >> "CfgWeapons" >> "MDU_EW_Gun")) then {"MDU_EW_Gun"} else {"hgun_esd_01_F"};
private _hasEwGun = isClass (configFile >> "CfgWeapons" >> _gunClass);
private _hasJammer = isClass (configFile >> "CfgVehicles" >> "MDU_Jammer_Bag_Black");

private _targets = +_units;
private _attached = attachedTo _logic;
if (!isNull _attached) then {
    _targets pushBackUnique _attached;
};

if (_targets isEqualTo []) then {
    private _near = (getPosATL _logic) nearEntities [["CAManBase", "ReammoBox_F", "LandVehicle"], 4];
    if (count _near > 0) then {
        _targets pushBack (_near select 0);
    };
};

{
    private _obj = _x;
    if (!isNull _obj && {alive _obj}) then {
        if (_obj isKindOf "CAManBase") then {
            [_obj, _giveESD && {_hasEwGun}, _antenna, _giveJammer && {_hasJammer}] remoteExecCall ["MDU_fnc_applyUnitGear", _obj];
        } else {
            _obj addItemCargoGlobal ["MDU_DroneDetector", round _count];
            if (_giveESD && {_hasEwGun}) then {
                _obj addWeaponCargoGlobal [_gunClass, round _count];
                if (_gunClass == "MDU_EW_Gun") then {
                    {
                        if (isClass (configFile >> "CfgWeapons" >> _x)) then {
                            _obj addItemCargoGlobal [_x, round _count];
                        };
                    } forEach ["MDU_Antenna_Scanner", "MDU_Antenna_Jammer", "MDU_Antenna_Hijack", "MDU_Antenna_Dazzler"];
                } else {
                    if (_antenna != "" && {isClass (configFile >> "CfgWeapons" >> _antenna)}) then {
                        _obj addItemCargoGlobal [_antenna, round _count];
                    };
                };
            };
            if (_giveJammer && {_hasJammer}) then {
                _obj addBackpackCargoGlobal ["MDU_Jammer_Bag_Black", (round (_count * 0.5)) max 1];
                private _batClass = if (isClass (configFile >> "CfgWeapons" >> "ACE_UAVBattery")) then {"ACE_UAVBattery"} else {"MDU_Battery"};
                _obj addItemCargoGlobal [_batClass, (round _count) * 2];
            };
        };
    };
} forEach _targets;
