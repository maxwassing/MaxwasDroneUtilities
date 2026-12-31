/*
 * Author: Maxwa
 * Client callback when a player's currently controlled UAV is jammed (100% RF link severed).
 * Forces hard UAV camera eject + full-screen 1.35s NO SIGNAL static overlay!
 *
 * Arguments:
 * 0: Jammed UAV/Drone <OBJECT> (optional)
 */

params [["_drone", objNull, [objNull]]];

if (!hasInterface) exitWith {};
[_drone, 1.0, "SEVERED", "JAM"] call MDU_fnc_onJamInterference;
