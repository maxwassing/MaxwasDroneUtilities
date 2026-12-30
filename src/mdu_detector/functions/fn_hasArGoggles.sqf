/*
 * Author: Maxwa
 * Returns true if the unit is currently wearing the MDU C-UAS AR Visor (Clear or Tinted).
 *
 * Arguments:
 * 0: Unit <OBJECT> (default: player)
 *
 * Return Value:
 * Wearing AR Visor <BOOL>
 */

params [["_unit", player, [objNull]]];
if (isNull _unit) exitWith {false};

(toLower (goggles _unit)) in ["mdu_goggles_ar", "mdu_goggles_ar_blk"]
