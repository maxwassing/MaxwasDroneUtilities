// @check MDU-10 MP/HC Automated HEL Laser Turret (Anti-Fiber-Optic + Smoke Block), Handheld Optical Dazzler PvP Glare & Skirmish Winchester RTB
// @tags mp hc laser dazzler pvp ai skirmish
// @setups dedicated dedicated-ws lowtac-1p lowtac-2p
// @timeout 150

private _lib = call skd_lib_mdu;
private _basePos = AGLToASL [3400, 2200, 0];

["place p1 near HEL test arena and resolve Headless Client hc1 owner ID", {
    ["p1", _basePos, 0] call skd_fnc_place;
}] call skd_fnc_step;

private _hcOwner = ["resolve hc1 clientOwner", {
    private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hcId, ">", 2, "hc1 has valid remote network owner ID"] call skd_fnc_expect;
    _hcId
}] call skd_fnc_step;

["Automated HEL Anti-Drone Laser Turret migrates cleanly to HC1, replicates beam to clients, respects SmokeShell occlusion, and kills Fiber-Optic drone", {
    private _hel = ["B_Radar_System_01_F", AGLToASL [3400, 2245, 0], 0] call skd_fnc_create;
    createVehicleCrew _hel;
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_hel]]] call skd_fnc_cleanup;

    // Start HEL turret on server FIRST, then live-migrate to HC1 to prove race-free _handedOff/_isHandoff migration!
    ["server", { !isNull (gunner (_this select 0)) && {!isNull (group gunner (_this select 0))} }, "HEL gunner seated", 5, [_hel]] call skd_fnc_waitUntil;
    [_hel, 700, 4, 2.4, "DRONES"] call MDU_fnc_startLaserTurret;
    ["server", { (_this select 0) getVariable ["mdu_hel_running", false] }, "==", true, "HEL Laser AI starts on server", 6, [_hel]] call skd_fnc_expectOn;

    // Migrate active HEL turret live to Headless Client hc1 cleanly via setGroupOwner (no illegal setOwner spam!)
    private _helGrp = group (gunner _hel);
    if (!isNull _helGrp && {(groupOwner _helGrp) != _hcOwner}) then {
        _helGrp setGroupOwner _hcOwner;
    };
    ["hc1", { local (_this select 0) }, "==", true, "HEL turret is local on hc1", 12, [_hel]] call skd_fnc_expectOn;
    ["hc1", { (_this select 0) getVariable ["mdu_hel_running", false] }, "==", true, "HEL Laser AI migrated cleanly and is running on hc1", 10, [_hel]] call skd_fnc_expectOn;

    // NOW spawn the RF-immune Fiber-Optic drone so HC1 freshly acquires, replicates beam to p1, and burns it down!
    private _fo = ["O_UAV_01_F", AGLToASL [3400, 2410, 62], east, true] call (_lib get "spawnAirDrone");
    _fo setVariable ["mdu_ai_alwaysActive", true, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_fo]]] call skd_fnc_cleanup;

    ["p1", { ((_this select 0) getVariable ["mdu_laser_beam", [false]]) param [0, false] }, "==", true, "p1 receives replicated live HEL beam state", 8, [_hel]] call skd_fnc_expectOn;

    // Verify HEL Laser cooks off the RF-immune Fiber-Optic drone cleanly across MP!
    ["all", { !alive (_this select 0) || {(_this select 0) getVariable ["mdu_jammed", false]} }, "==", true, "HEL Laser destroys Fiber-Optic drone across all machines", 14, [_fo]] call skd_fnc_expectEach;

    // Verify realistic optical countermeasure: SmokeShell within 16m blocks HEL beam!
    private _smk = createVehicle ["SmokeShell", [3400, 2248, 0.2], [], 0, "CAN_COLLIDE"];
    private _fo2 = ["O_UAV_01_F", AGLToASL [3400, 2410, 62], east, true] call (_lib get "spawnAirDrone");
    [{
        params ["_s", "_d"];
        if (!isNull _s) then {deleteVehicle _s;};
        [[_d]] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [_smk, _fo2]] call skd_fnc_cleanup;

    ["p1", { !(((_this select 0) getVariable ["mdu_laser_beam", [false]]) param [0, false]) }, "==", true, "SmokeShell within 16m blocks HEL laser acquisition", 8, [_hel]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Handheld Optical Laser Dazzler from p1 blinds remote UAV and triggers PvP emerald glare + Fiber-Optic burnout over MP", {
    private _uav = ["B_UAV_01_F", AGLToASL [3490, 2260, 48], west, true] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_uav]]] call skd_fnc_cleanup;

    // Transfer UAV to HC1 via setGroupOwner to prove cross-locality dazzleDroneLocal routing!
    ["server", { !isNull (driver (_this select 0)) }, "UAV driver seated", 5, [_uav]] call skd_fnc_waitUntil;
    (group driver _uav) setGroupOwner _hcOwner;
    ["hc1", { local (_this select 0) }, "==", true, "Target Fiber-Optic UAV local on hc1", 8, [_uav]] call skd_fnc_expectOn;

    // Wait for WEST UAV crew replication on p1 before terminal link (standard Arma MP rule)
    ["p1", {
        params ["_u"];
        !isNull _u && {!isNull (driver _u)} && {(side group _u) isEqualTo west}
    }, "BLUFOR UAV crew replicated to p1", 8, [_uav]] call skd_fnc_waitUntil;

    ["p1", {
        params ["_u"];
        player unlinkItem "ItemGPS";
        player linkItem "MDU_UavTerminal_B";
        player connectTerminalToUAV _u;
        true
    }, [_uav]] call skd_fnc_on;

    ["p1", { (getConnectedUAV player) isEqualTo (_this select 0) }, "==", true, "p1 connected to BLUFOR UAV", 8, [_uav]] call skd_fnc_expectOn;
    ["server", { ((_this select 0) getVariable ["mdu_linkedUav", objNull]) isEqualTo (_this select 1) }, "==", true, "Server synced p1 terminal link", 6, [["p1", { player }] call skd_fnc_on, _uav]] call skd_fnc_expectOn;

    // 1) Optical blind (non-lethal dazzle): sets mdu_ai_dazzledUntil on HC1 and triggers DAZZLED glare on p1!
    [_uav, objNull, 6.5, false] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _uav];
    ["hc1", { time < ((_this select 0) getVariable ["mdu_ai_dazzledUntil", -999]) }, "==", true, "HC1 UAV optically blinded by laser dazzler", 6, [_uav]] call skd_fnc_expectOn;
    ["p1", { !isNull (uiNamespace getVariable ["MDU_PvpJam_Overlay", displayNull]) }, "==", true, "p1 sees emerald PvP Dazzle glare overlay", 6] call skd_fnc_expectOn;

    // 2) Thermal burnout kill on RF-immune Fiber-Optic UAV -> disables on HC1 and ejects p1!
    [_uav, objNull, 6.5, true] remoteExecCall ["MDU_fnc_dazzleDroneLocal", _uav];
    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "Thermal laser burnout disables Fiber-Optic UAV across all machines", 8, [_uav]] call skd_fnc_expectEach;

    ["p1", {
        player connectTerminalToUAV objNull;
        player unlinkItem "MDU_UavTerminal_B";
        true
    }] call skd_fnc_on;
}] call skd_fnc_step;

["SKIRMISH Gun-Drone on HC1 fires disciplined bursts and disengages to Winchester RTB at 0 ammo", {
    private _cls = if (isClass (configFile >> "CfgVehicles" >> "O_UAV_02_lxWS")) then {"O_UAV_02_lxWS"} else {"B_T_UAV_03_dynamicLoadout_F"};
    private _gun = [_cls, AGLToASL [3560, 2240, 32], east, false] call (_lib get "spawnAirDrone");
    if (_cls == "B_T_UAV_03_dynamicLoadout_F") then {
        _gun setPylonLoadout [1, "PylonWeapon_2000Rnd_65x39_belt", true, [0]];
        _gun setPylonLoadout [2, "", true];
        _gun setPylonLoadout [3, "", true];
        _gun setPylonLoadout [4, "", true];
    };
    _gun setVariable ["mdu_ai_alwaysActive", true, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_gun]]] call skd_fnc_cleanup;

    ["server", { !isNull (driver (_this select 0)) }, "Gun-drone crew seated", 5, [_gun]] call skd_fnc_waitUntil;
    (group driver _gun) setGroupOwner _hcOwner;
    ["hc1", { local (_this select 0) }, "==", true, "Gun-drone local on hc1", 8, [_gun]] call skd_fnc_expectOn;

    [_gun, "SKIRMISH", [AGLToASL [3560, 2200, 32], 140, 420, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    ["hc1", { (_this select 0) getVariable ["mdu_ai_running", false] }, "==", true, "Skirmish AI active on hc1", 8, [_gun]] call skd_fnc_expectOn;

    // Strip ammo cleanly (both turret ammo & dynamicLoadout pylon ammo!) -> verify Winchester RTB triggers and climbs!
    ["server", {
        params ["_u"];
        for "_p" from 1 to (count (getPylonMagazines _u)) do {_u setAmmoOnPylon [_p, 0];};
        _u setVehicleAmmo 0;
        true
    }, [_gun]] call skd_fnc_on;
    ["hc1", {
        params ["_u"];
        for "_p" from 1 to (count (getPylonMagazines _u)) do {_u setAmmoOnPylon [_p, 0];};
        _u setVehicleAmmo 0;
        true
    }, [_gun]] call skd_fnc_on;

    ["all", { (_this select 0) getVariable ["mdu_skirm_winchester", false] }, "==", true, "Skirmish gun-drone detects 0 ammo and enters Winchester RTB across MP", 10, [_gun]] call skd_fnc_expectEach;
    ["hc1", { ((getPosATL (_this select 0)) select 2) > 42 }, "==", true, "Winchester gun-drone climbs away cleanly on hc1", 12, [_gun]] call skd_fnc_expectOn;
}] call skd_fnc_step;

if (isMultiplayer && {(count (allPlayers - (entities "HeadlessClient_F"))) >= 2}) then {
    ["2-Player MP RD-1 Triangulation upgrades p1 from Tier 0 (Solo Meter) to Tier 1 (Sector) when p2 stands 35m away", {
        ["p1", AGLToASL [3400, 2200, 0], 0] call skd_fnc_place;
        ["p2", AGLToASL [3435, 2200, 0], 0] call skd_fnc_place;
        ["p1", {
            removeBackpack player;
            if !("MDU_DroneDetector" in (items player)) then {player addItem "MDU_DroneDetector";};
            mdu_det_powerOn = true;
            true
        }] call skd_fnc_on;
        ["p2", {
            removeBackpack player;
            if !("MDU_DroneDetector" in (items player)) then {player addItem "MDU_DroneDetector";};
            mdu_det_powerOn = true;
            true
        }] call skd_fnc_on;

        ["p1", { (missionNamespace getVariable ["mdu_det_triCount", 0]) >= 2 && {(missionNamespace getVariable ["mdu_det_triTier", 0]) == 1} }, "==", true, "p1 + p2 35m apart unlock Tier 1 MP Triangulation (SECTOR)", 8] call skd_fnc_expectOn;

        ["p1", { player removeItem "MDU_DroneDetector"; true }] call skd_fnc_on;
        ["p2", { player removeItem "MDU_DroneDetector"; true }] call skd_fnc_on;
    }] call skd_fnc_step;
};
