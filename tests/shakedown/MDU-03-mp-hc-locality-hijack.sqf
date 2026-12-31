// @check MDU-03 Multiplayer & Headless Client locality: AI migration to HC1, remote hijack & remote jam
// @tags mp locality hc hijack jammer
// @setups dedicated dedicated-ws lowtac-1p lowtac-2p
// @timeout 120

private _lib = call skd_lib_mdu;
private _p1 = ["p1"] call skd_fnc_player;
private _p1Pos = AGLToASL [2300, 2000, 0];

["place p1 and locate Headless Client hc1 owner ID", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
}] call skd_fnc_step;

private _hcOwner = ["resolve hc1 network owner id", {
    private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
    ["hc1_clientOwner", _hcId] call skd_fnc_evidence;
    [_hcId, ">", 2, "hc1 has a valid remote clientOwner ID"] call skd_fnc_expect;
    _hcId
}] call skd_fnc_step;

private _dHij = ["spawn OPFOR UAV, start BLITZ AI, and transfer ownership to hc1", {
    private _d = ["O_UAV_01_F", AGLToASL [2300, 2180, 55], east, false] call (_lib get "spawnAirDrone");
    _d setVariable ["mdu_ai_alwaysActive", true, true];
    [_d, "BLITZ", [AGLToASL [2300, 2000, 55], 160, 420, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    ["server", { (_this select 0) getVariable ["mdu_ai_running", false] }, "==", true, "AI starts on server", 6, [_d]] call skd_fnc_expectOn;

    // Transfer group & UAV ownership to Headless Client hc1 (simulating HC offloading!)
    (group driver _d) setGroupOwner _hcOwner;
    _d setOwner _hcOwner;

    ["hc1", { local (_this select 0) }, "==", true, "UAV is now local on hc1", 10, [_d]] call skd_fnc_expectOn;
    ["hc1", { (_this select 0) getVariable ["mdu_ai_running", false] }, "==", true, "MDU Drone AI migrated and is running on hc1", 10, [_d]] call skd_fnc_expectOn;

    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_d]]] call skd_fnc_cleanup;
    _d
}] call skd_fnc_step;

["remote client p1 hijacks hc1-owned UAV via CfgRemoteExec and every machine agrees on WEST ownership", {
    ["p1", {
        params ["_uav"];
        [_uav, player] remoteExecCall ["MDU_fnc_hijackDroneServer", 2];
        true
    }, [_dHij]] call skd_fnc_on;

    ["all", { (_this select 0) getVariable ["mdu_hijacked", false] }, "==", true, "all machines see drone hijacked", 10, [_dHij]] call skd_fnc_expectEach;
    ["all", { side group (_this select 0) == west }, "==", true, "all machines agree drone switched to WEST", 10, [_dHij]] call skd_fnc_expectEach;
    ["server", { alive (_this select 0) && {(fuel (_this select 0)) >= 0.85} }, "==", true, "hijacked drone survived with fuel restored", 6, [_dHij]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["remote client p1 jams an hc1-owned UAV in CRASH (Safe Disarm) and FPV IMPACT modes with full MP agreement", {
    private _dFall = ["O_UAV_01_F", AGLToASL [2420, 2180, 60], east, false] call (_lib get "spawnAirDrone");
    private _dImp  = ["O_UAV_01_F", AGLToASL [2520, 2180, 18], east, false] call (_lib get "spawnAirDrone");
    _dImp setVariable ["mdu_category", "FPV", true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_dFall, _dImp]]] call skd_fnc_cleanup;

    ["server", { !isNull (driver (_this select 0)) && {!isNull (driver (_this select 1))} }, "drivers seated before HC transfer", 5, [_dFall, _dImp]] call skd_fnc_waitUntil;
    (group driver _dFall) setGroupOwner _hcOwner;
    (group driver _dImp) setGroupOwner _hcOwner;
    ["hc1", { local (_this select 0) && {local (_this select 1)} }, "==", true, "both target UAVs local on hc1", 10, [_dFall, _dImp]] call skd_fnc_expectOn;

    ["p1", {
        params ["_f", "_i"];
        [_f, player, "EMP_GUN", "CRASH"] remoteExecCall ["MDU_fnc_jamDroneLocal", _f];
        [_i, player, "EMP_GUN", "IMPACT"] remoteExecCall ["MDU_fnc_jamDroneLocal", _i];
        true
    }, [_dFall, _dImp]] call skd_fnc_on;

    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "all machines see FALL drone jammed", 10, [_dFall]] call skd_fnc_expectEach;
    ["hc1", { fuel (_this select 0) }, "==", 0, "hc1 zeroed FALL drone fuel", 8, [_dFall]] call skd_fnc_expectOn;
    ["all", { !alive (_this select 0) && {(_this select 0) getVariable ["mdu_impactDetonated", false]} }, "==", true, "all machines see FPV drone fall and detonate on ground impact", 12, [_dImp]] call skd_fnc_expectEach;
}] call skd_fnc_step;
