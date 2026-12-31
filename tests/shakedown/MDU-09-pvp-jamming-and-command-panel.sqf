// @check MDU-09 PvP UAV Jamming (Progressive RF Static + Hard Camera Eject), Swarm Command Panel, Target Filter Mask & Scout Cam Hard Strike
// @tags smoke pvp ui terminal mp
// @timeout 120

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [3000, 2000, 0];

["PvP UAV Jamming delivers progressive RF static overlay and forces hard UAV camera eject on p1", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        player unlinkItem "ItemGPS";
        player linkItem "MDU_UavTerminal_B";
        mdu_pvp_jamActive = false;
        mdu_pvp_seenInterference = false;
        mdu_pvp_seenTerminal = false;
        true
    }] call skd_fnc_on;

    // Spawn BLUFOR UAV hovering 90m north and wait until its WEST UAV crew replicates to p1 before linking!
    private _uav = ["B_UAV_01_F", AGLToASL [3000, 2090, 42], west, false] call (_lib get "spawnAirDrone");
    private _jamVeh = createVehicle ["O_MRAP_02_F", [3000, 2110, 0], [], 0, "NONE"];
    [{
        params ["_u", "_v"];
        [[_u]] call ((call skd_lib_mdu) get "cleanupVehicles");
        if (!isNull _v) then {deleteVehicle _v;};
    }, [_uav, _jamVeh]] call skd_fnc_cleanup;

    ["p1", {
        params ["_u"];
        !isNull _u && {!isNull (driver _u)} && {(side group _u) isEqualTo west}
    }, "BLUFOR UAV crew replicated to p1", 8, [_uav]] call skd_fnc_waitUntil;

    ["p1", {
        params ["_u"];
        player connectTerminalToUAV _u;
        true
    }, [_uav]] call skd_fnc_on;

    ["p1", { (getConnectedUAV player) isEqualTo (_this select 0) }, "==", true, "p1 connected to BLUFOR UAV terminal feed", 8, [_uav]] call skd_fnc_expectOn;
    ["server", { ((_this select 0) getVariable ["mdu_linkedUav", objNull]) isEqualTo (_this select 1) }, "==", true, "Server sees p1 transition-synced UAV terminal link", 6, [["p1", { player }] call skd_fnc_on, _uav]] call skd_fnc_expectOn;

    // Activate hostile OPFOR 120m RF Jammer right beneath p1's UAV -> triggers progressive static then hard disconnect!
    [_jamVeh, 120, true, east] call MDU_fnc_registerStaticJammer;

    ["p1", {
        (missionNamespace getVariable ["mdu_pvp_seenInterference", false])
    }, "==", true, "p1 received live progressive PvP RF interference overlay while linked to jammed UAV", 8] call skd_fnc_expectOn;

    ["server", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "Server jammed p1's BLUFOR UAV cleanly", 10, [_uav]] call skd_fnc_expectOn;

    ["p1", { isNull (getConnectedUAV player) && {missionNamespace getVariable ["mdu_pvp_seenTerminal", false]} }, "==", true, "p1 forcibly disconnected from jammed UAV with NO SIGNAL hard eject", 8] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Swarm Command Panel (RCtrl+O), 5 Target-Filter Checkmarks, Hard Strike & Scout Cam Strike", {
    private _scout = ["B_UAV_01_F", AGLToASL [3000, 2060, 55], west, false] call (_lib get "spawnAirDrone");
    private _striker = ["B_UAV_01_F", AGLToASL [3030, 2060, 55], west, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_scout, _striker]]] call skd_fnc_cleanup;

    // Transfer striker to hc1 if HC is present so we verify MP/HC locality for SET_MASK + STRIKE_HARD!
    if (isMultiplayer && {(count (entities "HeadlessClient_F")) > 0}) then {
        private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
        ["server", { !isNull (driver (_this select 0)) }, "striker driver ready", 5, [_striker]] call skd_fnc_waitUntil;
        (group driver _striker) setGroupOwner _hcId;
        ["hc1", { local (_this select 0) }, "==", true, "Striker drone local on hc1", 10, [_striker]] call skd_fnc_expectOn;
    };

    // Wait until Scout UAV crew replicates to p1, connect p1 to Scout UAV, and open Swarm Command Panel!
    ["p1", {
        params ["_sc"];
        !isNull _sc && {!isNull (driver _sc)} && {(side group _sc) isEqualTo west}
    }, "Scout UAV crew replicated to p1", 8, [_scout]] call skd_fnc_waitUntil;

    ["p1", {
        params ["_sc"];
        player connectTerminalToUAV _sc;
        [] call MDU_fnc_openDroneCommand;
        true
    }, [_scout]] call skd_fnc_on;

    ["p1", {
        private _d = findDisplay 94707;
        (!isNull _d) && {!isNull (_d displayCtrl 94830)} && {!isNull (_d displayCtrl 94834)} && {!isNull (_d displayCtrl 94843)}
    }, "==", true, "MDU Swarm Command Panel opened with all 5 target-filter checkmarks & order buttons", 6] call skd_fnc_expectOn;

    // Toggle 5-category Target Filter (Heavy Armor ONLY) and launch Scout Cam Hard Strike (Scout excluded!)
    private _hardPos = AGLToASL [3450, 2450, 0];
    ["p1", {
        params ["_pos"];
        ["SET_MASK", true, [false, false, true, false, false]] call MDU_fnc_orderFriendlyDrones;
        ["STRIKE_CAM", true, _pos] call MDU_fnc_orderFriendlyDrones;
        closeDialog 0;
        true
    }, [_hardPos]] call skd_fnc_on;

    ["server", {
        params ["_str", "_sc"];
        private _m = _str getVariable ["mdu_ai_targetMask", []];
        (_m isEqualTo [false, false, true, false, false]) &&
        {(_str getVariable ["mdu_ai_order", ""]) == "STRIKE_HARD"} &&
        {_str getVariable ["mdu_ai_running", false]} &&
        {!((_sc getVariable ["mdu_ai_order", ""]) == "STRIKE_HARD")}
    }, "==", true, "HC/Server striker received Heavy-Armor-only mask + STRIKE_HARD while piloted Scout UAV stayed overhead!", 10, [_striker, _scout]] call skd_fnc_expectOn;

    // Also verify custom MDU .paa textures & icons + Optical Dazzler & HEL Laser Turret resolve cleanly on client
    ["p1", {
        ((toLower (getText (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "picture"))) find "mdu_cuas_launcher_ca" >= 0) &&
        {(count (getArray (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "hiddenSelectionsTextures"))) == 2} &&
        {(count (getArray (configFile >> "CfgVehicles" >> "MDU_Jammer_Bag_Black" >> "hiddenSelectionsTextures"))) == 1} &&
        {(isClass (configFile >> "CfgWeapons" >> "MDU_Antenna_Dazzler"))} &&
        {(isClass (configFile >> "CfgVehicles" >> "MDU_Module_LaserTurret"))}
    }, "==", true, "Custom MDU .paa textures, Optical Dazzler & HEL Laser Turret present in live MP client config", 5] call skd_fnc_expectOn;
}] call skd_fnc_step;

[{
    if (!isNull (findDisplay 94707)) then {closeDialog 0;};
    player connectTerminalToUAV objNull;
    player unlinkItem "MDU_UavTerminal_B";
}, [], "p1"] call skd_fnc_cleanup;
