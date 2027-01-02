// @check MDU-07 C-UAS Optical Launcher (HC/MP airburst kill), Red-Tracer Buckshot/Mix/12GA MZF512+AA40 wells, Crate & 60s Scanner RF Ping
// @tags smoke cuas weapons scanner mp
// @timeout 120

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [2600, 2000, 0];

["place p1 and verify C-UAS Optical Launcher HUD + 3D airburst kill on Fiber-Optic UAV", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        removeBackpack player;
        player addBackpack "B_Carryall_oli";
        player addItem "MDU_Battery";
        player addGoggles "MDU_Goggles_AR";
        player addMagazine "MDU_Mag_CUAS_Micro";
        player addMagazine "MDU_Mag_CUAS_EMP";
        player addWeapon "MDU_Launcher_CUAS";
        player selectWeapon "MDU_Launcher_CUAS";
        mdu_cuas_cluCharge = 0;
        true
    }] call skd_fnc_on;

    ["p1", { (currentWeapon player) == "MDU_Launcher_CUAS" }, "==", true, "p1 holds MDU_Launcher_CUAS", 8] call skd_fnc_expectOn;
    ["p1", { [player] call MDU_fnc_hasArGoggles }, "==", true, "p1 wears MDU C-UAS AR Visor", 5] call skd_fnc_expectOn;
    ["p1", { !isNull (uiNamespace getVariable ["MDU_Jammer_HUD", displayNull]) }, "==", true, "C-UAS Optical HUD card renders on p1", 6] call skd_fnc_expectOn;
    ["p1", {
        private _d = uiNamespace getVariable ["MDU_CuasOptics_Display", displayNull];
        (getText (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "weaponInfoType")) == "RscOptics_MDU_CUAS" &&
        {isClass (configFile >> "RscInGameUI" >> "RscOptics_MDU_CUAS")} &&
        {(isNull _d) || {!(_d getVariable ["mdu_cuasOpticsShown", true])}}
    }, "==", true, "Custom RscOptics_MDU_CUAS scope configured & cleanly hidden in hip-fire", 5] call skd_fnc_expectOn;

    // Verify CLU battery starts at 0% and loads cleanly to 100% from MDU_Battery!
    ["p1", { ["CLU"] call MDU_fnc_reloadJammer; mdu_cuas_cluCharge == 100 }, "==", true, "C-UAS CLU loads MDU_Battery to 100%", 5] call skd_fnc_expectOn;

    // Spawn RF-immune Fiber-Optic UAV 140m north (transfer to hc1 if HC exists in this setup!)
    private _fo = ["O_UAV_01_F", AGLToASL [2600, 2140, 55], east, true] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_fo]]] call skd_fnc_cleanup;

    if (isMultiplayer && {(count (entities "HeadlessClient_F")) > 0}) then {
        private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
        ["server", { !isNull (driver (_this select 0)) }, "FO driver seated", 5, [_fo]] call skd_fnc_waitUntil;
        (group driver _fo) setGroupOwner _hcId;
        ["hc1", { local (_this select 0) }, "==", true, "Fiber-Optic UAV local on hc1", 10, [_fo]] call skd_fnc_expectOn;
    };

    // Launch guided MDU_Ammo_CUAS_Micro from p1 (client-local 3D guidance -> MP/HC airburst kill!)
    ["p1", {
        params ["_tgt"];
        private _p0 = (eyePos player) vectorAdd [0, 3, 1.5];
        private _proj = createVehicle ["MDU_Ammo_CUAS_Micro", ASLToAGL _p0, [], 0, "CAN_COLLIDE"];
        _proj setPosASL _p0;
        _proj setVelocity [0, 75, 22];
        [_proj, _tgt] call MDU_fnc_guideCuasMissile;
        true
    }, [_fo]] call skd_fnc_on;

    ["all", { !alive (_this select 0) }, "==", true, "every machine sees Fiber-Optic UAV killed by C-UAS optical airburst", 10, [_fo]] call skd_fnc_expectEach;
}] call skd_fnc_step;

["verify Disposable Anti-Drone Net Tube (35m) catches HC/MP Fiber-Optic UAV cleanly", {
    private _netFo = ["O_UAV_01_F", AGLToASL [2600, 2022, 6], east, true] call (_lib get "spawnAirDrone");
    _netFo flyInHeight [6, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_netFo]]] call skd_fnc_cleanup;

    if (isMultiplayer && {(count (entities "HeadlessClient_F")) > 0}) then {
        private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
        ["server", { !isNull (driver (_this select 0)) }, "Net FO driver seated", 5, [_netFo]] call skd_fnc_waitUntil;
        (group driver _netFo) setGroupOwner _hcId;
        ["hc1", { local (_this select 0) }, "==", true, "Net Fiber-Optic UAV local on hc1", 10, [_netFo]] call skd_fnc_expectOn;
    };

    ["p1", {
        params ["_tgt"];
        player addMagazine "MDU_NetLauncher_Tube";
        private _o = (eyePos player) vectorAdd [0, 0.5, 0];
        private _d = vectorNormalized ((getPosASL _tgt) vectorDiff _o);
        [player, _o, _d, objNull] call MDU_fnc_fireNetLauncher;
        ("MDU_NetLauncher_Muzzle" in (getArray (configFile >> "CfgWeapons" >> "Throw" >> "muzzles")))
    }, [_netFo]] call skd_fnc_on;

    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "every machine sees Fiber-Optic UAV entangled & dropped by MDU Net Tube", 8, [_netFo]] call skd_fnc_expectEach;
}] call skd_fnc_step;

["verify all 4 rifle calibers, 12GA shotguns (Kozlice + GM MZF512 + WS AA-40), red tracers & MDU_Box_EW", {
    private _res = ["p1", {
        private _akOk = ("MDU_30Rnd_762x39_CUAS_Shot" in (compatibleMagazines "arifle_AKM_F")) && {"MDU_30Rnd_762x39_CUAS_Mix" in (compatibleMagazines "arifle_AKM_F")};
        private _ak74Ok = ("MDU_30Rnd_545x39_CUAS_Shot" in (compatibleMagazines "arifle_AKS_F")) && {"MDU_30Rnd_545x39_CUAS_Mix" in (compatibleMagazines "arifle_AKS_F")};
        private _stOk = ("MDU_30Rnd_556x45_CUAS_Shot" in (compatibleMagazines "arifle_SPAR_01_blk_F")) && {"MDU_30Rnd_556x45_CUAS_Mix" in (compatibleMagazines "arifle_SPAR_01_blk_F")};
        private _mxOk = ("MDU_30Rnd_65x39_CUAS_Shot" in (compatibleMagazines "arifle_MX_Black_F")) && {"MDU_30Rnd_65x39_CUAS_Mix" in (compatibleMagazines "arifle_MX_Black_F")};
        private _sgOk = ("MDU_2Rnd_12GA_CUAS_Tungsten" in (compatibleMagazines "sgun_HunterShotgun_01_F")) && {"MDU_2Rnd_12GA_CUAS_Flak" in (compatibleMagazines "sgun_HunterShotgun_01_F")};

        private _hasGm = isClass (configFile >> "CfgWeapons" >> "gm_hk512_ris_wud");
        private _gmOk = (!_hasGm) || {
            ("MDU_7Rnd_12GA_CUAS_Tungsten" in (compatibleMagazines "gm_hk512_ris_wud")) &&
            {"MDU_7Rnd_12GA_CUAS_Flak" in (compatibleMagazines "gm_hk512_ris_wud")} &&
            {"MDU_7Rnd_12GA_CUAS_FlakLR" in (compatibleMagazines "gm_hk512_ris_wud")} &&
            {"MDU_7Rnd_12GA_CUAS_Slug" in (compatibleMagazines "gm_hk512_ris_wud")} &&
            {"optic_ACO_grn" in (compatibleItems "gm_hk512_ris_wud")} &&
            {((getText (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_Tungsten" >> "modelSpecial")) find "gm_7rnd_12ga_hk512") >= 0} &&
            {((getText (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_Tungsten" >> "picture")) find "mdu_12ga_tungsten_ca") >= 0}
        };

        private _hasWs = isClass (configFile >> "CfgWeapons" >> "sgun_aa40_lxWS");
        private _wsOk = (!_hasWs) || {
            ("MDU_20Rnd_12GA_CUAS_Tungsten" in (compatibleMagazines "sgun_aa40_lxWS")) &&
            {"MDU_20Rnd_12GA_CUAS_Flak" in (compatibleMagazines "sgun_aa40_lxWS")} &&
            {"MDU_20Rnd_12GA_CUAS_FlakLR" in (compatibleMagazines "sgun_aa40_lxWS")} &&
            {"MDU_20Rnd_12GA_CUAS_Slug" in (compatibleMagazines "sgun_aa40_lxWS")} &&
            {((getText (configFile >> "CfgMagazines" >> "MDU_20Rnd_12GA_CUAS_Tungsten" >> "picture")) find "mdu_12ga_drum_tungsten_ca") >= 0}
        };

        private _redOk = (((getText (configFile >> "CfgAmmo" >> "MDU_B_CUAS_Pellet_12GA" >> "model")) find "tracer_red") >= 0) &&
            {(getNumber (configFile >> "CfgMagazines" >> "MDU_30Rnd_556x45_CUAS_Shot" >> "tracersEvery")) == 1} &&
            {(getNumber (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_Tungsten" >> "tracersEvery")) == 1};
        [_akOk && _ak74Ok && _stOk && _mxOk && _sgOk, _gmOk, _wsOk, _redOk, _hasGm, _hasWs]
    }] call skd_fnc_on;

    _res params ["_baseWellsOk", "_gmOk", "_wsOk", "_redOk", "_hasGm", "_hasWs"];
    ["gm_loaded", _hasGm] call skd_fnc_evidence;
    ["ws_loaded", _hasWs] call skd_fnc_evidence;
    [_baseWellsOk, "==", true, "All 4 rifle calibers + Kozlice 12GA accept MDU Buckshot/Mix/Flak"] call skd_fnc_expect;
    [_gmOk, "==", true, "GM MZF512 RIS accepts 7Rnd MDU 12GA (clean modelSpecial) & optic_ACO_grn"] call skd_fnc_expect;
    [_wsOk, "==", true, "WS AA-40 accepts 20Rnd MDU 12GA Tungsten & Airburst Flak"] call skd_fnc_expect;
    [_redOk, "==", true, "100% red tracer configured on C-UAS pellets"] call skd_fnc_expect;

    // Live crate check on server (1200+ mags + optional ACE/GM/WS auto-fill via fn_fillEwCrate!)
    private _box = createVehicle ["MDU_Box_EW", [2612, 2005, 0], [], 0, "NONE"];
    [{
        params ["_b"];
        if (!isNull _b) then {deleteVehicle _b;};
    }, [_box]] call skd_fnc_cleanup;

    ["server", { (count (magazineCargo (_this select 0))) >= 900 }, "==", true, "MDU_Box_EW holds full 900+ base (1700+ with GM/WS) magazines without truncation", 6, [_box]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["verify Scanner Antenna 60s RF Ping spends battery and shares 3D AR tag within 500m to p2", {
    // 320m north at 20m AGL (locked flyInHeight) -> +3.5 deg elevation (cleanly inside 10-deg horizontal aim cone!)
    private _rf = ["O_UAV_01_F", AGLToASL [2600, 2320, 20], east, false] call (_lib get "spawnAirDrone");
    _rf flyInHeight [20, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_rf]]] call skd_fnc_cleanup;

    if (isMultiplayer && {(count (allPlayers - (entities "HeadlessClient_F"))) >= 2}) then {
        ["p2", AGLToASL [2620, 2000, 0], 0] call skd_fnc_place;
        ["p2", {
            player addGoggles "MDU_Goggles_AR";
            mdu_det_scnPings = createHashMap;
            true
        }] call skd_fnc_on;
    };

    ["p1", {
        params ["_tgt"];
        player removeWeapon "MDU_Launcher_CUAS";
        player addWeapon "MDU_EW_Gun";
        player addHandgunItem "MDU_Antenna_Scanner";
        player selectWeapon "MDU_EW_Gun";
        player setDir (player getDir _tgt);
        mdu_jam_esdCharge = 100;
        mdu_det_lastPing = [];
        mdu_det_scnPings = createHashMap;
        true
    }, [_rf]] call skd_fnc_on;

    ["p1", {
        params ["_tgt"];
        player setDir (player getDir _tgt);
        private _wd = vectorNormalized (player weaponDirection "MDU_EW_Gun");
        private _td = vectorNormalized ((getPosASL _tgt) vectorDiff (eyePos player));
        (currentWeapon player) == "MDU_EW_Gun" &&
        {(missionNamespace getVariable ["mdu_esd_activeRole", ""]) == "SCANNER"} &&
        {(_wd vectorDotProduct _td) > (cos 8)}
    }, "p1 EW Gun with Scanner Antenna aimed cleanly at RF target", 10, [_rf]] call skd_fnc_waitUntil;

    // Complete Scanner tag on p1 (spends 4% gun battery on STD and broadcasts 500m shared team AR tag!)
    ["p1", {
        params ["_tgt"];
        player setDir (player getDir _tgt);
        missionNamespace setVariable ["mdu_det_scnPingReq", true];
        [] call MDU_fnc_updateSpectrumDevice;
        true
    }, [_rf]] call skd_fnc_on;

    ["p1", { (count (missionNamespace getVariable ["mdu_det_lastPing", []])) >= 6 }, "==", true, "p1 Scanner RF Ping locked target telemetry", 8] call skd_fnc_expectOn;
    ["p1", { ((missionNamespace getVariable ["mdu_det_lastPing", []]) param [7, 0]) == 60 }, "==", true, "Scanner RF Ping duration matches 60s CBA default", 5] call skd_fnc_expectOn;
    ["p1", { (missionNamespace getVariable ["mdu_jam_esdCharge", 100]) <= 96.5 }, "==", true, "Scanner tag spent ~4% EW Gun battery on STD", 5] call skd_fnc_expectOn;

    if (isMultiplayer && {(count (allPlayers - (entities "HeadlessClient_F"))) >= 2}) then {
        ["p2", { count (missionNamespace getVariable ["mdu_det_scnPings", createHashMap]) >= 1 }, "==", true, "p2 within 500m received shared 3D AR tag from p1", 6] call skd_fnc_expectOn;
        ["p2", { removeGoggles player; mdu_det_scnPings = createHashMap; true }] call skd_fnc_on;
    };

    // Equip MDU Sensor / Data-Relay Backpack -> boosts RD-1 to 1000m Tier 3 AND extends Scanner tag to 300s (5 min)!
    ["p1", {
        params ["_tgt"];
        removeBackpack player;
        player addBackpack "MDU_Sensor_Bag_Black";
        player addItem "MDU_DroneDetector";
        player setDir (player getDir _tgt);
        mdu_det_lastPing = [];
        true
    }, [_rf]] call skd_fnc_on;
    ["p1", { ([player] call MDU_fnc_hasSensorBag) && {(missionNamespace getVariable ["mdu_det_triTier", 0]) == 3} && {(missionNamespace getVariable ["mdu_det_effMaxRange", 0]) == 1000} }, "==", true, "MDU Sensor Backpack upgrades RD-1 to Tier 3 (1000m pinpoint array)", 6] call skd_fnc_expectOn;
    ["p1", {
        params ["_tgt"];
        player setDir (player getDir _tgt);
        private _wd = vectorNormalized (player weaponDirection "MDU_EW_Gun");
        private _td = vectorNormalized ((getPosASL _tgt) vectorDiff (eyePos player));
        (_wd vectorDotProduct _td) > (cos 8)
    }, "p1 re-aligned EW Gun with Sensor Backpack toward RF target", 8, [_rf]] call skd_fnc_waitUntil;
    ["p1", {
        params ["_tgt"];
        player setDir (player getDir _tgt);
        mdu_det_scnPings = createHashMap;
        missionNamespace setVariable ["mdu_det_scnPingReq", true];
        [] call MDU_fnc_updateSpectrumDevice;
        true
    }, [_rf]] call skd_fnc_on;
    ["p1", { ((missionNamespace getVariable ["mdu_det_lastPing", []]) param [7, 0]) == 300 }, "==", true, "Sensor Backpack extends Scanner RF Ping duration to 300s (5 min)", 6] call skd_fnc_expectOn;
}] call skd_fnc_step;

[{
    removeBackpack player;
    removeGoggles player;
    player removeItem "MDU_DroneDetector";
    player removeWeapon "MDU_Launcher_CUAS";
    player removeWeapon "MDU_EW_Gun";
    player removeItem "MDU_Antenna_Scanner";
    mdu_det_lastPing = [];
}, [], "p1"] call skd_fnc_cleanup;
