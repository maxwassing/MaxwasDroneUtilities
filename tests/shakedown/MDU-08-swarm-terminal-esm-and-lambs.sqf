// @check MDU-08 MDU Drone Command Terminal (MP/HC Swarm Orders), Friendly Scout AR Uplink, Jammer ESM, AI EW Specialist & LAMBS
// @tags smoke ai terminal esm mp
// @timeout 120

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [2800, 2000, 0];

["MDU Drone Command Terminal orders hijacked HC-owned drone (ESCORT -> STRIKE -> HOLD_FIRE -> MANUAL)", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        player linkItem "MDU_UavTerminal_B";
        player addGoggles "MDU_Goggles_AR";
        mdu_det_scnPings = createHashMap;
        true
    }] call skd_fnc_on;

    ["p1", { ([player] call MDU_fnc_hasMduTerminal) && {[player] call MDU_fnc_hasUavTerminal} }, "==", true, "p1 equipped MDU_UavTerminal_B (also recognized as UAV Terminal)", 5] call skd_fnc_expectOn;

    // Spawn OPFOR drone (transfer to hc1 if HC present), hijack to WEST, then order via MDU Drone Command!
    private _d = ["O_UAV_01_F", AGLToASL [2840, 2040, 50], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_d]]] call skd_fnc_cleanup;

    if (isMultiplayer && {(count (entities "HeadlessClient_F")) > 0}) then {
        private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
        ["server", { !isNull (driver (_this select 0)) }, "driver ready", 5, [_d]] call skd_fnc_waitUntil;
        (group driver _d) setGroupOwner _hcId;
        ["hc1", { local (_this select 0) }, "==", true, "OPFOR drone local on hc1 before hijack", 10, [_d]] call skd_fnc_expectOn;
    };

    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    ["server", {
        params ["_uav", "_p"];
        [_uav, _p] call MDU_fnc_hijackDroneServer;
        true
    }, [_d, _p1Obj]] call skd_fnc_on;

    ["server", { (side group (_this select 0)) isEqualTo west }, "==", true, "Hijacked drone switched cleanly to WEST", 8, [_d]] call skd_fnc_expectOn;

    // Issue ESCORT order from p1 across MP!
    ["p1", {
        params ["_uav"];
        [[_uav], "ESCORT", player, objNull] call MDU_fnc_issueDroneOrder;
        true
    }, [_d]] call skd_fnc_on;

    ["server", {
        params ["_uav"];
        (_uav getVariable ["mdu_ai_running", false]) && {(_uav getVariable ["mdu_ai_order", ""]) == "ESCORT"} && {!(_uav getVariable ["mdu_hijacked", true])}
    }, "==", true, "Hijacked drone accepted ESCORT order and started autonomous AI", 8, [_d]] call skd_fnc_expectOn;

    // Issue offensive STRIKE waypoint from p1!
    private _strikePos = AGLToASL [2980, 2180, 0];
    ["p1", {
        params ["_uav", "_pos"];
        [[_uav], "STRIKE", player, _pos] call MDU_fnc_issueDroneOrder;
        true
    }, [_d, _strikePos]] call skd_fnc_on;

    ["server", {
        params ["_uav"];
        (_uav getVariable ["mdu_ai_order", ""]) == "STRIKE"
    }, "==", true, "Drone switched to offensive STRIKE waypoint", 8, [_d]] call skd_fnc_expectOn;

    // Toggle HOLD_FIRE then release back to MANUAL!
    ["p1", {
        params ["_uav"];
        [[_uav], "HOLD_FIRE", player, objNull] call MDU_fnc_issueDroneOrder;
        true
    }, [_d]] call skd_fnc_on;
    ["server", { (_this select 0) getVariable ["mdu_ai_holdFire", false] }, "==", true, "Drone toggled HOLD_FIRE cleanly", 6, [_d]] call skd_fnc_expectOn;

    ["p1", {
        params ["_uav"];
        [[_uav], "MANUAL", player, objNull] call MDU_fnc_issueDroneOrder;
        true
    }, [_d]] call skd_fnc_on;
    ["server", { !((_this select 0) getVariable ["mdu_ai_running", true]) && {((_this select 0) getVariable ["mdu_ai_order", ""]) == "MANUAL"} }, "==", true, "Drone returned cleanly to MANUAL control", 6, [_d]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Friendly Scout Drone pushes ephemeral static last-known ring (no live infantry wallhack!) to p1 MDU AR Visor", {
    private _scout = ["B_UAV_01_F", AGLToASL [2800, 2120, 65], west, false] call (_lib get "spawnAirDrone");
    private _opfGrp = createGroup [east, true];
    private _opfUnit = _opfGrp createUnit ["O_Soldier_F", [2800, 2220, 0], [], 0, "NONE"];
    _opfUnit allowDamage false;

    [{
        params ["_s", "_o"];
        [[_s]] call ((call skd_lib_mdu) get "cleanupVehicles");
        if (!isNull _o) then {deleteVehicle _o;};
    }, [_scout, _opfUnit]] call skd_fnc_cleanup;

    ["p1", { mdu_det_scnPings = createHashMap; mdu_det_arScoutPings = []; true }] call skd_fnc_on;

    ["server", {
        params ["_s", "_p"];
        _s setVariable ["mdu_ai_alwaysActive", true, true];
        [_s, "SCOUT", [getPosASL _p, 80, 450, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        true
    }, [_scout, ["p1", { player }] call skd_fnc_on]] call skd_fnc_on;

    ["p1", {
        private _rings = missionNamespace getVariable ["mdu_det_arScoutPings", []];
        private _live = missionNamespace getVariable ["mdu_det_scnPings", createHashMap];
        (count _rings > 0) && {count _live == 0}
    }, "==", true, "p1 received ephemeral static Scout ring (and ZERO live infantry wallhack diamond!)", 12] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Jammer ESM (client sees OPFOR static jammer at 2.5x) & OPFOR AI EW Specialist fixes p1 Overdrive Jammer (+ LAMBS check)", {
    private _opfTruck = createVehicle ["O_MRAP_02_F", [2800, 2260, 0], [], 0, "NONE"];
    private _ewGrp = createGroup [east, true];
    private _ewSpec = _ewGrp createUnit ["O_Soldier_F", [3300, 2000, 0], [], 0, "NONE"];
    private _sqGrp = createGroup [east, true];
    private _sqUnit = _sqGrp createUnit ["O_Soldier_F", [3380, 2000, 0], [], 0, "NONE"];

    [{
        params ["_t", "_e", "_s"];
        {if (!isNull _x) then {deleteVehicle _x;};} forEach [_t, _e, _s];
    }, [_opfTruck, _ewSpec, _sqUnit]] call skd_fnc_cleanup;

    // 1) Server registers 120m OPFOR static jammer -> p1 at 260m detects it via ESM (<= 300m)!
    [_opfTruck, 120, true, east] call MDU_fnc_registerStaticJammer;
    ["p1", {
        params ["_jamVeh"];
        private _j = [player, 1000, true] call MDU_fnc_scanJammers;
        (_j findIf {(_x select 0) isEqualTo _jamVeh}) >= 0
    }, "==", true, "p1 client detected OPFOR 120m static jammer via ESM at 260m", 8, [_opfTruck]] call skd_fnc_expectOn;

    // 2) p1 equips a REAL Jammer Backpack on HIGH Overdrive (200m) -> OPFOR AI EW Specialist at 500m fixes p1 & alerts OPFOR squad!
    ["p1", {
        removeBackpack player;
        player addBackpack "MDU_Jammer_Bag_Black";
        [2] call MDU_fnc_cycleJammerPower;
        ["ON"] call MDU_fnc_toggleJammerBag;
        true
    }] call skd_fnc_on;
    ["server", { ((_this select 0) getVariable ["mdu_jammerState", [false, 0, 0]]) param [0, false] }, "==", true, "Server sees p1 real Jammer Backpack active on HIGH Overdrive", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;

    private _hasLambs = ["server", { !isNil "lambs_main_fnc_doShareInformation" }] call skd_fnc_on;
    ["lambs_loaded", _hasLambs] call skd_fnc_evidence;

    ["server", {
        params ["_spec"];
        [_spec, 650, 900, false] call MDU_fnc_startEwSpecialist;
        true
    }, [_ewSpec]] call skd_fnc_on;

    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    ["server", {
        params ["_grp", "_tgt"];
        (_grp knowsAbout _tgt) > 0
    }, "==", true, "OPFOR AI EW Specialist fixed p1 Overdrive Jammer at 500m and alerted OPFOR squad", 10, [_sqGrp, _p1Obj]] call skd_fnc_expectOn;

    // Also verify 12GA FRAG-12 compatibility when GM or WS is loaded
    private _f12Res = ["p1", {
        private _hasGm = isClass (configFile >> "CfgWeapons" >> "gm_hk512_ris_wud");
        private _gmOk = (!_hasGm) || {"MDU_7Rnd_12GA_CUAS_FRAG12" in (compatibleMagazines "gm_hk512_ris_wud")};
        private _hasWs = isClass (configFile >> "CfgWeapons" >> "sgun_aa40_lxWS");
        private _wsOk = (!_hasWs) || {"MDU_20Rnd_12GA_CUAS_FRAG12" in (compatibleMagazines "sgun_aa40_lxWS")};
        [_gmOk, _wsOk]
    }] call skd_fnc_on;
    [_f12Res select 0, "==", true, "GM MZF512 accepts 7Rnd 12GA FRAG-12 HEDP slug"] call skd_fnc_expect;
    [_f12Res select 1, "==", true, "WS AA-40 accepts 20Rnd 12GA FRAG-12 HEDP slug"] call skd_fnc_expect;
}] call skd_fnc_step;

[{
    ["OFF"] call MDU_fnc_toggleJammerBag;
    removeBackpack player;
    player unlinkItem "MDU_UavTerminal_B";
    removeGoggles player;
    mdu_det_scnPings = createHashMap;
}, [], "p1"] call skd_fnc_cleanup;
