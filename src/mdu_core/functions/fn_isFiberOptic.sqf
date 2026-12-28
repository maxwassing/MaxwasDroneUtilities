/*
 * Author: Maxwa
 * Determines if a drone is fiber-optic guided (emits no RF signal).
 *
 * Arguments:
 * 0: Drone <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh) exitWith {false};
if !(missionNamespace getVariable ["mdu_core_fiberOpticImmune", true]) exitWith {false};
if (_veh getVariable ["mdu_isFiberOptic", false]) exitWith {true};

private _typeL = toLower (typeOf _veh);
private _patterns = ["_kvn_", "kvn_", "fiber", "fibre", "foptic", "wire_fpv"];

(_patterns findIf {_typeL find _x >= 0}) >= 0
