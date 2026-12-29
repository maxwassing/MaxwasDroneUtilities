// @check MDU-05 Western Sahara & Crocus FPV integration: Crocus jam disarm, Tura real bomb drop & AP-5 rifle skirmish
// @tags ws crocus ai
// @setups dedicated-ws lowtac-1p lowtac-2p
// @timeout 120

private _lib = call skd_lib_mdu;

["verify Crocus FPV and Western Sahara AP-5/Tura classes are loaded", {
    [isClass (configFile >> "CfgVehicles" >> "O_Crocus_AP"), "==", true, "O_Crocus_AP loaded"] call skd_fnc_expect;
    [isClass (configFile >> "CfgVehicles" >> "O_Tura_UAV_02_IED_lxWS"), "==", true, "O_Tura_UAV_02_IED_lxWS loaded"] call skd_fnc_expect;
    [isClass (configFile >> "CfgVehicles" >> "O_UAV_02_lxWS"), "==", true, "O_UAV_02_lxWS (Roshanak AP-5) loaded"] call skd_fnc_expect;
    [isClass (configFile >> "CfgVehicles" >> "B_UAV_02_lxWS"), "==", true, "B_UAV_02_lxWS (AP-5 Bustard) loaded"] call skd_fnc_expect;
}] call skd_fnc_step;

["test real Crocus AP detection & FALL jam warhead disarm", {
    ["p1", AGLToASL [2600, 2000, 0], 0] call skd_fnc_place;
    private _croc = ["O_Crocus_AP", AGLToASL [2600, 2210, 45], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_croc]]] call skd_fnc_cleanup;

    ["p1", {
        params ["_c"];
        private _scan = [player, 1000, false] call MDU_fnc_scanDrones;
        (_scan findIf {(_x select 0) isEqualTo _c}) >= 0
    }, "==", true, "p1 detects real O_Crocus_AP", 10, [_croc]] call skd_fnc_expectOn;

    ["p1", {
        params ["_c"];
        [_c, player, "EMP_GUN", "CRASH"] remoteExecCall ["MDU_fnc_jamDroneLocal", _c];
        true
    }, [_croc]] call skd_fnc_on;

    ["all", {
        params ["_c"];
        (_c getVariable ["mdu_jammed", false]) &&
        {(_c getVariable ["FPV_AI_Drones_disabled", false])} &&
        {(_c getVariable ["DB_fpv_isDetonating", false])}
    }, "==", true, "Crocus AP jammed and warhead disarmed across all machines", 10, [_croc]] call skd_fnc_expectEach;
}] call skd_fnc_step;

["test Western Sahara Tura IED UAV real onboard 40mm bomb drop (4 -> <4)", {
    private _tgt = ["B_Soldier_F", AGLToASL [3100, 2000, 0], 0] call skd_fnc_create;
    _tgt allowDamage false;
    private _tura = ["O_Tura_UAV_02_IED_lxWS", AGLToASL [3100, 2012, 42], east, false] call (_lib get "spawnAirDrone");
    _tura setVariable ["mdu_ai_alwaysActive", true, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_tura, _tgt]]] call skd_fnc_cleanup;

    ["server", { count (magazinesAllTurrets (_this select 0) select {(_x select 2) > 0}) }, "==", 4, "Tura starts with 4 real onboard pylon bombs", 8, [_tura]] call skd_fnc_expectOn;

    [_tura, "DROPPER", [AGLToASL [3100, 2000, 42], 120, 400, 4, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    ["server", {
        count (magazinesAllTurrets (_this select 0) select {(_x select 2) > 0})
    }, "<", 4, "Tura physically dropped onboard pylon bomb", 20, [_tura]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["test small rifle/LMG quadcopters (Roshanak AP-5 & Bustard AP-5) live SKIRMISH bursts", {
    private _tgt = ["B_Soldier_F", AGLToASL [3400, 2000, 0], 0] call skd_fnc_create;
    _tgt allowDamage false;
    private _rosh = ["O_UAV_02_lxWS", AGLToASL [3400, 2060, 22], east, false] call (_lib get "spawnAirDrone");
    private _bust = ["B_UAV_02_lxWS", AGLToASL [3460, 2000, 24], east, false] call (_lib get "spawnAirDrone");
    _rosh setVariable ["mdu_ai_alwaysActive", true, true];
    _bust setVariable ["mdu_ai_alwaysActive", true, true];
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_rosh, _bust, _tgt]]] call skd_fnc_cleanup;

    ["server", { "LMG_Zafir_F" in (_this select 0 weaponsTurret [0]) }, "==", true, "Roshanak AP-5 mounted LMG_Zafir_F", 6, [_rosh]] call skd_fnc_expectOn;
    ["server", { "arifle_MX_SW_F" in (_this select 0 weaponsTurret [0]) }, "==", true, "Bustard AP-5 mounted arifle_MX_SW_F", 6, [_bust]] call skd_fnc_expectOn;

    [_rosh, "SKIRMISH", [AGLToASL [3400, 2000, 22], 140, 400, 4, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [_bust, "SKIRMISH", [AGLToASL [3400, 2000, 24], 140, 400, 4, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    ["server", { (_this select 0) ammo "LMG_Zafir_F" }, "<", 150, "Roshanak AP-5 fired real 7.62mm bursts", 15, [_rosh]] call skd_fnc_expectOn;
    ["server", { (_this select 0) ammo "arifle_MX_SW_F" }, "<", 100, "Bustard AP-5 fired real 6.5mm rifle bursts", 15, [_bust]] call skd_fnc_expectOn;
}] call skd_fnc_step;
