/*
 * Author: Maxwa
 * Returns true if the unit carries an MDU Drone Command Terminal (assigned in GPS slot or in inventory).
 */

params [["_unit", player, [objNull]]];

if (isNull _unit) exitWith {false};

private _all = (assignedItems _unit) + (items _unit);
(_all findIf {(toLower _x) in ["mdu_uavterminal_b", "mdu_uavterminal_o", "mdu_uavterminal_i"]}) >= 0
