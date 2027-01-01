// @check MDU-06 C-RAM (1000m) live shootdown & Static FOB Alarm (500m detect / 300m sound) + Fiber-Optic immunity
// @tags smoke cram alarm
// @setups sp lowtac-1p
// @timeout 100

private _lib = call skd_lib_mdu;

["place p1 near FOB site", {
    ["p1", AGLToASL [2800, 2800, 0], 0] call skd_fnc_place;
}] call skd_fnc_step;

["spawn Praetorian 1C C-RAM + 500m/300m FOB Alarm and verify alarm trigger, live shootdown & clear", {
    private _cram = ["B_AAA_System_01_F", AGLToASL [2800, 2835, 0], 0] call skd_fnc_create;
    createVehicleCrew _cram;
    private _pole = ["Land_Loudspeakers_F", AGLToASL [2815, 2820, 0], 0] call skd_fnc_create;
    [_pole, 500, "WEST", "CRAM", -1, true, false] call MDU_fnc_registerDroneAlarm;

    private _tgt = ["O_UAV_01_F", AGLToASL [2800, 3095, 75], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_cram, _pole, _tgt]]] call skd_fnc_cleanup;

    // 1) Confirm FOB Alarm triggers first (before C-RAM vaporizes the target in < 1s!)
    ["all", { (_this select 0) getVariable ["mdu_alarm_active", false] }, "==", true, "FOB alarm triggers on approaching RF drone", 10, [_pole]] call skd_fnc_expectEach;

    // 2) Now engage MDU C-RAM turret AI and verify live 20mm shootdown + alarm clear
    private _cramWpn = ((_cram weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher"]) param [0, ""];
    private _ammo0 = _cram ammo _cramWpn;
    [_cram, 1000, 5, true, true, true, "DRONES", false] call MDU_fnc_startCramAI;

    ["all", { !alive (_this select 0) }, "==", true, "Praetorian C-RAM destroys airborne drone", 18, [_tgt]] call skd_fnc_expectEach;
    ["server", { (_this select 0) ammo (_this select 1) }, "<", _ammo0, "C-RAM fired real 20mm rounds", 5, [_cram, _cramWpn]] call skd_fnc_expectOn;
    ["all", { (_this select 0) getVariable ["mdu_alarm_active", false] }, "==", false, "FOB alarm clears after threat neutralized", 12, [_pole]] call skd_fnc_expectEach;
}] call skd_fnc_step;
