/*
 * Author: Maxwa
 * MP-safe client diagnostic chat helper (replaces raw remoteExec of systemChat).
 */

params [["_msg", "", [""]]];

if (!hasInterface || {_msg == ""}) exitWith {};
systemChat _msg;
