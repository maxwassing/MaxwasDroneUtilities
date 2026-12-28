/*
 * Author: Maxwa
 * Checks if a unit carries any UAV Terminal (assigned or in inventory).
 *
 * Arguments:
 * 0: Unit <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_unit", player, [objNull]]];

if (isNull _unit) exitWith {false};

private _allItems = (assignedItems _unit) + (items _unit);
(_allItems findIf {
    private _l = toLower _x;
    _l find "uavterminal" >= 0 || {getText (configFile >> "CfgWeapons" >> _x >> "simulation") == "ItemGPS" && {_l find "uav" >= 0}}
}) >= 0
