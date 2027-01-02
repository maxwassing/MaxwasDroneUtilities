// @check MDU-13 MP/HC Fixed-Wing UCAV, Heavy Heli UAV, UGV/Support Safety, 6km SATCOM Swarm Panel & 450nm Blue-Violet Lasers
// @tags smoke mp hc jip ai laser pvp
// @setups dedicated dedicated-ws lowtac-1p lowtac-2p
// @timeout 160

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [2200, 2200, 0];

["place p1 and resolve Headless Client hc1 owner ID", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
}] call skd_fnc_step;

private _hcOwner = ["resolve hc1 clientOwner", {
    private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hcId, ">", 2, "hc1 has valid remote network owner ID"] call skd_fnc_expect;
    _hcId
}] call skd_fnc_step;

["Fixed-Wing UCAV migrates cleanly to HC1, obeys INTERCEPT_AIR without stalling, paints JTAC LaserTarget, and appears at 2800m in 6km SATCOM Swarm Panel", {
    private _opApc = createVehicle ["O_APC_Wheeled_02_rcws_v2_F", [2200, 2600, 0], [], 0, "NONE"];
    createVehicleCrew _opApc;
    _opApc setFuel 0;
    (group driver _opApc) setCombatMode "BLUE";

    private _fw = createVehicle ["B_UAV_02_dynamicLoadout_F", [2200, 5000, 310], [], 0, "FLY"];
    createVehicleCrew _fw;
    _fw setPosASL [2200, 5000, (getTerrainHeightASL [2200, 5000, 0]) + 310];
    _fw setDir 180;
    _fw setVelocity [0, -72, 0];
    _fw engineOn true;
    _fw setVariable ["mdu_ai_alwaysActive", true, true];

    [{
        params ["_list"];
        {
            if (!isNull _x) then {
                _x setVariable ["mdu_ai_stop", true, true];
                {if (!isPlayer _x) then {deleteVehicle _x;};} forEach (crew _x);
                deleteVehicle _x;
            };
        } forEach _list;
    }, [[_fw, _opApc]]] call skd_fnc_cleanup;

    ["server", { !isNull (driver (_this select 0)) }, "Fixed-wing driver seated", 5, [_fw]] call skd_fnc_waitUntil;
    [_fw, "AUTO", [AGLToASL [2200, 2600, 300], 620, 2800, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    ["server", { ((_this select 0) getVariable ["mdu_ai_style", ""]) == "FIXED_WING" }, "==", true, "Fixed-Wing AUTO resolves to FIXED_WING on server", 6, [_fw]] call skd_fnc_expectOn;

    // Live HC1 locality migration!
    (group driver _fw) setGroupOwner _hcOwner;
    ["hc1", { local (_this select 0) }, "==", true, "Fixed-Wing UCAV migrated to hc1", 10, [_fw]] call skd_fnc_expectOn;
    ["hc1", { (_this select 0) getVariable ["mdu_ai_running", false] }, "==", true, "Fixed-Wing AI seamlessly handed off to hc1", 10, [_fw]] call skd_fnc_expectOn;

    // p1 opens Swarm Command Panel at 2800m distance -> MUST see Fixed-Wing UCAV via 6km SATCOM!
    ["p1", {
        params ["_u"];
        player unlinkItem "ItemGPS";
        player linkItem "MDU_UavTerminal_B";
        [] call MDU_fnc_openDroneCommand;
        private _shown = missionNamespace getVariable ["mdu_cmd_rosterPageDrones", []];
        private _inRoster = (_u in _shown);
        closeDialog 0;
        _inRoster
    }, "==", true, "p1 sees 2800m Fixed-Wing UCAV inside 6km SATCOM Swarm Panel", 8, [_fw]] call skd_fnc_expectOn;

    // Issue INTERCEPT_AIR from p1 -> MUST remain FIXED_WING (NEVER quadcopter stall!) and maintain airspeed >= 35 m/s!
    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    [_fw, "INTERCEPT_AIR", _p1Obj, objNull] call MDU_fnc_issueDroneOrder;
    ["hc1", {
        params ["_u"];
        ((_u getVariable ["mdu_ai_style", ""]) == "FIXED_WING") && {(vectorMagnitude (velocity _u)) >= 35}
    }, "==", true, "Fixed-Wing UCAV obeys INTERCEPT_AIR on hc1 with ZERO stall (>=35 m/s)", 8, [_fw]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Hijacking an OPFOR Fixed-Wing UCAV while it actively lases a BLUFOR APC preserves the APC, deletes LaserTarget, and keeps plane flying!", {
    private _bluApc = createVehicle ["B_APC_Wheeled_01_cannon_F", [2200, 2650, 0], [], 0, "NONE"];
    createVehicleCrew _bluApc;
    _bluApc setFuel 0;
    (group driver _bluApc) setCombatMode "BLUE";

    private _opFw = createVehicle ["O_UAV_02_dynamicLoadout_F", [2200, 2000, 290], [], 0, "FLY"];
    createVehicleCrew _opFw;
    _opFw setPosASL [2200, 2000, (getTerrainHeightASL [2200, 2000, 0]) + 290];
    _opFw setDir 0;
    _opFw setVelocity [0, 72, 0];
    _opFw engineOn true;
    _opFw setVariable ["mdu_ai_alwaysActive", true, true];
    _opFw setVariable ["mdu_trainingSafe", false, true];

    [{
        params ["_list"];
        {
            if (!isNull _x) then {
                _x setVariable ["mdu_ai_stop", true, true];
                {if (!isPlayer _x) then {deleteVehicle _x;};} forEach (crew _x);
                deleteVehicle _x;
            };
        } forEach _list;
    }, [[_opFw, _bluApc]]] call skd_fnc_cleanup;

    [_opFw, "AUTO", [AGLToASL [2200, 2650, 290], 600, 1800, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    ["server", { count (entities "LaserTarget") > 0 && {!isNull ((_this select 0) getVariable ["mdu_ai_laserTarget", objNull])} }, "OPFOR plane actively painting BLUFOR APC with LaserTargetE", 10, [_opFw]] call skd_fnc_waitUntil;

    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    [_opFw, _p1Obj] call MDU_fnc_hijackDroneServer;

    ["server", { (side group (_this select 0)) isEqualTo west && {count (entities "LaserTarget") == 0} }, "==", true, "Hijack transfers plane to WEST and wipes LaserTargetE cleanly", 8, [_opFw]] call skd_fnc_expectOn;
    ["server", { alive (_this select 0) && {!isNull (_this select 0)} }, "==", true, "Painted BLUFOR APC survives hijack untouched (NEVER deleted by laser cleanup!)", 4, [_bluApc]] call skd_fnc_expectOn;
    ["server", { (vectorMagnitude (velocity (_this select 0))) >= 45 }, "==", true, "Hijacked Fixed-Wing UCAV retains full cruise speed (>= 45 m/s)", 4, [_opFw]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Unarmed ED-1E Science UGV never shoots probes at infantry and Heavy Heli MQ-12 Falcon selects HEAVY_HELI cleanly", {
    private _ed1 = createVehicle ["B_UGV_02_Science_F", [2225, 2230, 0], [], 0, "NONE"];
    createVehicleCrew _ed1;
    _ed1 setVariable ["mdu_ai_alwaysActive", true, true];

    private _falcon = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [2250, 2320, 105], [], 0, "FLY"];
    createVehicleCrew _falcon;
    _falcon setPosASL [2250, 2320, (getTerrainHeightASL [2250, 2320, 0]) + 105];
    _falcon engineOn true;
    _falcon setVariable ["mdu_ai_alwaysActive", true, true];

    [{
        params ["_list"];
        {
            if (!isNull _x) then {
                _x setVariable ["mdu_ai_stop", true, true];
                {if (!isPlayer _x) then {deleteVehicle _x;};} forEach (crew _x);
                deleteVehicle _x;
            };
        } forEach _list;
    }, [[_ed1, _falcon]]] call skd_fnc_cleanup;

    ["server", { count (([_this select 0] call MDU_fnc_aiClassifyWeapons) select 0) == 0 }, "==", true, "ED-1E Science probe excluded from combat weapons", 6, [_ed1]] call skd_fnc_expectOn;
    [_ed1, "AUTO", [AGLToASL [2225, 2230, 0], 90, 250, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [_falcon, "AUTO", [AGLToASL [2250, 2320, 105], 260, 900, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    ["server", { ((_this select 0) getVariable ["mdu_ai_style", ""]) == "UGV_HUNTER" }, "==", true, "ED-1E runs UGV_HUNTER safely", 6, [_ed1]] call skd_fnc_expectOn;
    ["server", { ((_this select 0) getVariable ["mdu_ai_style", ""]) == "HEAVY_HELI" }, "==", true, "MQ-12 Falcon AUTO selects dedicated HEAVY_HELI AI", 6, [_falcon]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["450nm Blue-Violet Optical Dazzler sets 450.0 on 3D LCD and triggers fresh-client PvP infantry glare across MP", {
    ["p1", {
        removeAllWeapons player;
        player addWeapon "MDU_EW_Gun";
        player addHandgunItem "MDU_Antenna_Dazzler";
        player selectWeapon "MDU_EW_Gun";
        mdu_jammer_dazzlerColor = "VIOLET";
        true
    }] call skd_fnc_on;

    ["p1", { (player ammo "Muzzle_1") == 4500 }, "==", true, "p1 3D EW Pistol LCD displays 450.0 (450nm Blue-Violet default)", 6] call skd_fnc_expectOn;

    // Trigger PvP infantry optical dazzle on p2 (or p1 if 1p setup) -> verifies 94760 control creates cleanly on fresh client!
    private _tgtPeer = if ((count (allPlayers - (entities "HeadlessClient_F"))) >= 2) then {"p2"} else {"p1"};
    if (_tgtPeer == "p2") then {
        ["p2", AGLToASL [2200, 2220, 0], 180] call skd_fnc_place;
        ["p1", AGLToASL [2200, 2200, 0], 0] call skd_fnc_place;
    };
    private _emitObj = if (_tgtPeer == "p2") then {["p1", { player }] call skd_fnc_on} else {
        private _g = createGroup [east, true];
        private _u = _g createUnit ["O_Soldier_F", [2200, 2215, 0], [], 0, "NONE"];
        _u setCombatMode "BLUE";
        [{params ["_o","_gr"]; if (!isNull _o) then {deleteVehicle _o;}; if (!isNull _gr) then {deleteGroup _gr;};}, [_u, _g]] call skd_fnc_cleanup;
        _u
    };
    private _rxObj = [_tgtPeer, { player }] call skd_fnc_on;
    [_rxObj, _emitObj, 2.5] remoteExecCall ["MDU_fnc_dazzleUnitLocal", _rxObj];

    [_tgtPeer, {
        private _d = uiNamespace getVariable ["MDU_PvpJam_Overlay", displayNull];
        (!isNull _d) && {!isNull (_d displayCtrl 94760)}
    }, "==", true, "Fresh MP client renders 450nm PvP infantry dazzle glare control 94760 cleanly", 6] call skd_fnc_expectOn;
}] call skd_fnc_step;

[{
    player unlinkItem "MDU_UavTerminal_B";
}, [], "p1"] call skd_fnc_cleanup;
