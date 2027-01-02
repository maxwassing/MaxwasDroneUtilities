/*
 * Author: Maxwa
 * Checks if a drone/UGV is currently active (emitting RF control/telemetry).
 * Flying drones require engine on, airborne altitude, speed, or connected operator.
 * Driving UGVs require engine on, movement, or connected operator.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 *
 * Return Value:
 * <BOOL>
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh || {!alive _veh}) exitWith {false};
// Dormant roadside AMBUSH sleeper drones power down rotors & radios -> 0 RF signature until triggered!
if (_veh getVariable ["mdu_ai_sleeping", false]) exitWith {false};
if (missionNamespace getVariable ["mdu_core_detectGroundDrones", false]) exitWith {true};
if (_veh getVariable ["mdu_forceActive", false]) exitWith {true};

// Active operator connected via UAV terminal
if (!isNull ((UAVControl _veh) param [0, objNull])) exitWith {true};

// Powered engine always emits RF link
if (isEngineOn _veh) exitWith {true};

// Flying drones
if (_veh isKindOf "Air") exitWith {
    ((getPosATL _veh) select 2) > 1.5 || {abs (speed _veh) > 3}
};

// Autonomous static weapons
if (_veh isKindOf "StaticWeapon") exitWith {
    isAutonomous _veh && {({alive _x} count crew _veh) > 0}
};

// Ground UGVs / naval USVs
if (_veh isKindOf "LandVehicle" || {_veh isKindOf "Ship"}) exitWith {
    abs (speed _veh) > 0.4
};

false
