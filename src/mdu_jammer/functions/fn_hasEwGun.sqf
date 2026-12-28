/*
 * Author: Maxwa
 * Checks if a unit carries an MDU EW Spectrum Gun (or vanilla Contact Spectrum Device).
 *
 * Arguments:
 * 0: Unit <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_unit", player, [objNull]]];

if (isNull _unit) exitWith {false};
((weapons _unit) findIf {[_x] call MDU_fnc_isEwGun}) >= 0
