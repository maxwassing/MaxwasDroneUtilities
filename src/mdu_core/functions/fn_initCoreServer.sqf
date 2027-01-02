/*
 * Author: Maxwa
 * Server-side Core maintenance loop:
 * Optionally keeps AI-flown drones (e.g. Crocus FPVs) fueled so they do not
 * all crash simultaneously after ~14 minutes of flight, while respecting jammed
 * drones and leaving player-controlled drones untouched.
 */

if (!isServer) exitWith {};
if (missionNamespace getVariable ["mdu_core_serverInitDone", false]) exitWith {};
mdu_core_serverInitDone = true;

[
    {
        if !(missionNamespace getVariable ["mdu_core_keepAiFueled", true]) exitWith {};

        {
            if (
                !isNull _x &&
                {alive _x} &&
                {!(_x getVariable ["mdu_jammed", false])} &&
                {(_x getVariable ["mdu_ai_running", false]) || {_x getVariable ["mdu_skeet_active", false]} || {!(_x getVariable ["FPV_AI_Drones_disabled", false])}} &&
                {isNull ((UAVControl _x) param [0, objNull])} &&
                {fuel _x < 0.85} &&
                {fuel _x > 0.01}
            ) then {
                [_x, 1] remoteExecCall ["MDU_fnc_refuelDroneLocal", _x];
            };
        } forEach allUnitsUAV;
    },
    25
] call CBA_fnc_addPerFrameHandler;
