/*
 * Author: Maxwa
 * Checks if a unit is wearing an MDU RF Jammer Backpack.
 *
 * Arguments:
 * 0: Unit <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_unit", player, [objNull]]];

if (isNull _unit || {!alive _unit}) exitWith {false};
if (_unit getVariable ["mdu_hasCustomJammer", false]) exitWith {true};

private _bp = toLower (backpack _unit);
_bp find "mdu_jammer_bag_" == 0
