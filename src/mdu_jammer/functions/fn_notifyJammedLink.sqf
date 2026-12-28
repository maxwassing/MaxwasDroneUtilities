/*
 * Author: Maxwa
 * Client callback when a player's currently controlled UAV is jammed.
 */

if (!hasInterface) exitWith {};
player connectTerminalToUAV objNull;
hintSilent parseText "<t color='#EE4433' size='1.1'>UAV SIGNAL LOST — RF JAMMED!</t>";
