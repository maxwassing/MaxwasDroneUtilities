/*
 * Author: Maxwa
 * Converts a compass bearing (0..360) into an 8-point cardinal string.
 *
 * Arguments:
 * 0: Bearing in degrees <NUMBER>
 *
 * Return Value:
 * <STRING> ("N", "NE", "E", "SE", "S", "SW", "W", "NW")
 */

params [["_bearing", 0, [0]]];

private _norm = _bearing mod 360;
if (_norm < 0) then {_norm = _norm + 360;};

private _idx = (floor ((_norm + 22.5) / 45)) mod 8;
["N", "NE", "E", "SE", "S", "SW", "W", "NW"] select _idx
