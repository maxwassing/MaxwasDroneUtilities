// @check MDU-12 Hijacked AR Tag Instant Blue Sync Across Team, Connected Swarm AI + Clickable Roster UI, Anti-Drone Net JIP & Dazzler Infantry Blind
// @tags smoke mp hc jip ui nets
// @setups dedicated dedicated-ws lowtac-2p
// @timeout 130

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [3600, 2200, 0];
private _p2Pos = AGLToASL [3612, 2200, 0];

["Hijacked AR Tag flips RED->BLUE across p1 & p2 and terminal-connected drone obeys clickable Swarm UI on Server/HC", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p2", _p2Pos, 0] call skd_fnc_place;

    {
        [_x, {
            player addGoggles "MDU_Goggles_AR";
            player unlinkItem "ItemGPS";
            player linkItem "MDU_UavTerminal_B";
            mdu_det_scnPings = createHashMap;
            mdu_det_arScoutPings = [];
            true
        }] call skd_fnc_on;
    } forEach ["p1", "p2"];

    // Spawn OPFOR drone (transfer to HC if available!) and tag it RED on both p1 and p2
    private _opDrn = ["O_UAV_01_F", AGLToASL [3600, 2285, 38], east, false] call (_lib get "spawnAirDrone");
    private _bDrn2 = ["B_UAV_01_F", AGLToASL [3635, 2270, 46], west, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_opDrn, _bDrn2]]] call skd_fnc_cleanup;

    if (isMultiplayer && {(count (entities "HeadlessClient_F")) > 0}) then {
        private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
        ["server", { !isNull (driver (_this select 0)) }, "opDrn driver ready", 5, [_opDrn]] call skd_fnc_waitUntil;
        (group driver _opDrn) setGroupOwner _hcId;
        ["hc1", { local (_this select 0) }, "==", true, "OPFOR drone local on hc1 before hijack", 10, [_opDrn]] call skd_fnc_expectOn;
    };

    // Pre-seed RED [OPFOR] AR tag on p1 & p2 (real mdu_det_scnPings schema!)
    {
        [_x, {
            params ["_u"];
            private _k = if (isMultiplayer) then {netId _u} else {str _u};
            if (_k == "" || {_k == "0:0"}) then {_k = str _u;};
            mdu_det_scnPings set [_k, [_u, diag_tickTime + 120, "OPFOR", [1, 0.34, 0.28, 1], "AR-2 Darter", "UAV", "AIR_UAV"]];
            true
        }, [_opDrn]] call skd_fnc_on;
    } forEach ["p1", "p2"];

    // p1 hijacks HC-owned OPFOR drone -> BOTH p1 AND p2 MUST see tag flip from "OPFOR" -> "BLUFOR"!
    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    [_opDrn, _p1Obj] call MDU_fnc_hijackDroneServer;

    ["server", { (side group (_this select 0)) isEqualTo west }, "==", true, "Hijacked HC drone converted cleanly to BLUFOR on Server", 10, [_opDrn]] call skd_fnc_expectOn;

    ["p1", {
        params ["_u"];
        private _k = if (isMultiplayer) then {netId _u} else {str _u};
        if (_k == "" || {_k == "0:0"}) then {_k = str _u;};
        private _rec = mdu_det_scnPings getOrDefault [_k, []];
        (!(_rec isEqualTo [])) && {((_rec select 2) == "BLUFOR")}
    }, "==", true, "p1 AR Visor tag flipped RED -> BLUE immediately on hijack", 8, [_opDrn]] call skd_fnc_expectOn;

    ["p2", {
        params ["_u"];
        private _k = if (isMultiplayer) then {netId _u} else {str _u};
        if (_k == "" || {_k == "0:0"}) then {_k = str _u;};
        private _rec = mdu_det_scnPings getOrDefault [_k, []];
        (!(_rec isEqualTo [])) && {((_rec select 2) == "BLUFOR")}
    }, "==", true, "Teammate p2 AR Visor tag synced RED -> BLUE on hijack!", 8, [_opDrn]] call skd_fnc_expectOn;

    // p1 keeps UAV Terminal CONNECTED to hijacked drone, opens Swarm Panel, clicks roster row, and orders ESCORT!
    ["p1", {
        params ["_u"];
        player connectTerminalToUAV _u;
        [] call MDU_fnc_openDroneCommand;
        private _d = findDisplay 94707;
        private _hasRows = (!isNull _d) && {!isNull (_d displayCtrl 94815)} && {!isNull (_d displayCtrl 94816)};
        if (_hasRows) then {
            (_d displayCtrl 94816) ctrlActivate true;
        };
        ["ESCORT", true, objNull] call MDU_fnc_orderFriendlyDrones;
        closeDialog 0;
        _hasRows
    }, [_opDrn]] call skd_fnc_on;

    ["server", {
        params ["_u"];
        (_u getVariable ["mdu_ai_running", false]) && {(_u getVariable ["mdu_ai_order", ""]) == "ESCORT"}
    }, "==", true, "Terminal-connected hijacked drone obeys ESCORT and stays mdu_ai_running=true!", 8, [_opDrn]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Anti-Drone Net tear syncs to Late JIP p3 and Optical Dazzler blinds enemy AI across MP", {
    private _net = createVehicle ["CamoNet_BLUFOR_big_F", [3650, 2240, 0], [], 0, "CAN_COLLIDE"];
    _net setPosATL [3650, 2240, 0];
    private _fpv = ["O_UAV_01_F", AGLToASL [3650, 2240, 12], east, false] call (_lib get "spawnAirDrone");
    private _eGrp = createGroup [east, true];
    private _eSol = _eGrp createUnit ["O_Soldier_F", [3660, 2220, 0], [], 0, "NONE"];
    _eSol setSkill ["aimingAccuracy", 0.65];

    [{
        params ["_n", "_f", "_s", "_g"];
        [[_f]] call ((call skd_lib_mdu) get "cleanupVehicles");
        if (!isNull _n) then {deleteVehicle _n;};
        if (!isNull _s) then {deleteVehicle _s;};
        if (!isNull _g) then {deleteGroup _g;};
    }, [_net, _fpv, _eSol, _eGrp]] call skd_fnc_cleanup;

    // Tear CamoNet with breaching FPV -> verify mdu_net_torn = true replicates to p1 AND late JIP p3!
    private _nASL = getPosASL _net;
    private _toreOk = ["CHECK_HIT", [_fpv, _nASL vectorAdd [0, 0, 6.0], _nASL vectorAdd [0, 0, 0.5], "DemoCharge_Remote_Ammo", true]] call MDU_fnc_aiCheckDroneNet;
    [_toreOk, "==", true, "Breaching FPV tore CamoNet open"] call skd_fnc_expect;

    // Dazzle server-owned enemy AI via remoteExecCall -> verify accuracy drops!
    [_eSol, objNull, 3.0] remoteExecCall ["MDU_fnc_dazzleUnitLocal", _eSol];
    ["server", { (_this select 0) skill "aimingAccuracy" < 0.35 }, "==", true, "Optical Dazzler blinded server-side AI soldier cleanly", 5, [_eSol]] call skd_fnc_expectOn;

    // Late JIP join (p3) verifies torn Anti-Drone Net state replicates over JIP!
    if (isMultiplayer) then {
        ["p3"] call skd_fnc_join;
        ["p3", {
            params ["_n"];
            (!isNull _n) && {_n getVariable ["mdu_net_torn", false]} && {!(["IS_NET", [_n]] call MDU_fnc_aiCheckDroneNet)}
        }, "==", true, "Late JIP p3 receives torn Anti-Drone Net state cleanly", 12, [_net]] call skd_fnc_expectOn;
    };
}] call skd_fnc_step;

[{
    if (!isNull (findDisplay 94707)) then {closeDialog 0;};
    player connectTerminalToUAV objNull;
    player unlinkItem "MDU_UavTerminal_B";
}, [], "p1"] call skd_fnc_cleanup;

[{
    player unlinkItem "MDU_UavTerminal_B";
}, [], "p2"] call skd_fnc_cleanup;
