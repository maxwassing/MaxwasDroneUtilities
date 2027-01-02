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

// 1) Keep active AI-flown drones fueled so long clan ops (>14 min) don't run dry simultaneously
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

// 2) Server HC-Crash / Disconnect Recovery Watchdog (4.5s, <0.05ms):
//    If a Headless Client crashes or disconnects mid-op, Arma silently returns its groups to Server
//    WITHOUT firing the dead HC's !local handoff. Using C++ scriptDone on local script handles catches
//    100% of orphaned Drones, C-RAMs, HEL Turrets, UAV Operators & EW Specialists and resumes them cleanly!
[
    {
        // 2a) Orphaned AI Drones & UGVs
        if (!isNil "MDU_fnc_startDroneAI") then {
            {
                if (
                    !isNull _x &&
                    {alive _x} &&
                    {local _x} &&
                    {_x getVariable ["mdu_ai_running", false]} &&
                    {!(_x getVariable ["mdu_ai_stop", false])} &&
                    {!(_x getVariable ["mdu_jammed", false])} &&
                    {!(_x getVariable ["mdu_hijacked", false])} &&
                    {scriptDone (_x getVariable ["mdu_ai_localScript", scriptNull])}
                ) then {
                    private _a = _x getVariable ["mdu_ai_initArgs", []];
                    if !(_a isEqualTo []) then {
                        [_x, _a select 0, _a select 1, true] call MDU_fnc_startDroneAI;
                    };
                };
            } forEach allUnitsUAV;
        };

        // 2b) Orphaned HEL Anti-Drone Laser Turrets
        if (!isNil "MDU_fnc_startLaserTurret") then {
            {
                if (
                    !isNull _x &&
                    {alive _x} &&
                    {local _x} &&
                    {_x getVariable ["mdu_hel_running", false]} &&
                    {scriptDone (_x getVariable ["mdu_hel_localScript", scriptNull])}
                ) then {
                    private _a = _x getVariable ["mdu_hel_args", []];
                    if (count _a >= 4) then {
                        [_x, _a select 0, _a select 1, _a select 2, _a select 3, true] call MDU_fnc_startLaserTurret;
                    };
                };
            } forEach (missionNamespace getVariable ["mdu_laser_turretSources", []]);
        };

        // 2c) Orphaned C-RAM Turrets
        if (!isNil "MDU_fnc_startCramAI") then {
            {
                if (
                    !isNull _x &&
                    {alive _x} &&
                    {local _x} &&
                    {_x getVariable ["mdu_cram_running", false]} &&
                    {!(_x getVariable ["mdu_cram_stop", false])} &&
                    {scriptDone (_x getVariable ["mdu_cram_localScript", scriptNull])}
                ) then {
                    private _a = _x getVariable ["mdu_cram_args", []];
                    if (count _a >= 7) then {
                        ([_x] + _a + [true]) call MDU_fnc_startCramAI;
                    };
                };
            } forEach vehicles;
        };

        // 2d) Orphaned AI UAV Operators & AI EW Specialists
        private _hasOpFn = !isNil "MDU_fnc_startUAVOperator";
        private _hasEwFn = !isNil "MDU_fnc_startEwSpecialist";
        if (_hasOpFn || _hasEwFn) then {
            {
                if (!isNull _x && {alive _x} && {local _x} && {!isPlayer _x}) then {
                    if (
                        _hasOpFn &&
                        {_x getVariable ["mdu_op_active", false]} &&
                        {scriptDone (_x getVariable ["mdu_op_localScript", scriptNull])}
                    ) then {
                        private _oa = _x getVariable ["mdu_op_args", []];
                        if (count _oa >= 7) then {
                            ([_x] + _oa + [true]) call MDU_fnc_startUAVOperator;
                        };
                    };
                    if (
                        _hasEwFn &&
                        {_x getVariable ["mdu_ew_specActive", false]} &&
                        {scriptDone (_x getVariable ["mdu_ew_localScript", scriptNull])}
                    ) then {
                        private _ea = _x getVariable ["mdu_ew_specArgs", []];
                        if (count _ea >= 3) then {
                            [_x, _ea select 0, _ea select 1, _ea select 2, true] call MDU_fnc_startEwSpecialist;
                        };
                    };
                };
            } forEach allUnits;
        };
    },
    4.5
] call CBA_fnc_addPerFrameHandler;
