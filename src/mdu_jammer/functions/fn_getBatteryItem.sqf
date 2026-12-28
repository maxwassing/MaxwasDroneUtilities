/*
 * Author: Maxwa
 * Returns the first available compatible UAV/EW battery classname in the unit's inventory
 * (ACE_UAVBattery or MDU_Battery), or "" if none is carried.
 *
 * Arguments:
 * 0: Unit <OBJECT>
 *
 * Return Value:
 * <STRING>
 */

params [["_unit", player, [objNull]]];

if (isNull _unit) exitWith {""};

private _inv = (items _unit) + (magazines _unit);
if ("ACE_UAVBattery" in _inv) exitWith {"ACE_UAVBattery"};
if ("MDU_Battery" in _inv) exitWith {"MDU_Battery"};
""
