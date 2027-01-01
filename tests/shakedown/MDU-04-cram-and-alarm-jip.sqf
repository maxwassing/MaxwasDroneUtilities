// @check MDU-04 Dedicated MP C-RAM live shootdown, 500m/300m Static FOB Alarm & late-joining JIP client sync
// @tags mp cram alarm jip
// @setups dedicated dedicated-ws lowtac-2p
// @timeout 300

private _lib = call skd_lib_mdu;

["place p1 & p2 near FOB site", {
    ["p1", AGLToASL [2800, 2800, 0], 0] call skd_fnc_place;
    ["p2", AGLToASL [2808, 2800, 0], 0] call skd_fnc_place;
}] call skd_fnc_step;

private _fob = ["spawn Praetorian 1C C-RAM (1000m) and Static FOB Drone Alarm (500m detect / 300m sound)", {
    private _cram = ["B_AAA_System_01_F", AGLToASL [2800, 2835, 0], 0] call skd_fnc_create;
    createVehicleCrew _cram;

    private _pole = ["Land_Loudspeakers_F", AGLToASL [2815, 2820, 0], 0] call skd_fnc_create;
    [_pole, 500, "WEST", "CRAM", -1, true, false] call MDU_fnc_registerDroneAlarm;

    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_cram, _pole]]] call skd_fnc_cleanup;

    private _rad = (_pole getVariable ["mdu_alarm_cfg", []]) param [0, 0];
    private _aud = (_pole getVariable ["mdu_alarm_cfg", []]) param [3, 0];
    [_rad, "==", 500, "Static FOB Alarm defaults to 500m detection radius"] call skd_fnc_expect;
    [_aud, "==", 300, "Static FOB Alarm defaults to 300m audible carry"] call skd_fnc_expect;
    [_cram, _pole]
}] call skd_fnc_step;

_fob params ["_cram", "_pole"];

["spawn airborne OPFOR drone and verify alarm triggers on all clients + C-RAM shoots it down with real ammo", {
    private _cramWpn = ((_cram weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher"]) param [0, ""];
    private _ammo0 = _cram ammo _cramWpn;
    private _tgt = ["O_UAV_01_F", AGLToASL [2800, 3095, 75], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_tgt]]] call skd_fnc_cleanup;

    // 1) Confirm FOB Alarm triggers across every machine before C-RAM destroys the drone
    ["all", { (_this select 0) getVariable ["mdu_alarm_active", false] }, "==", true, "alarm activates on server, p1, p2 & hc1", 10, [_pole]] call skd_fnc_expectEach;

    // 2) Engage MDU C-RAM turret AI and confirm live 20mm shootdown
    [_cram, 1000, 5, true, true, true, "DRONES", false] call MDU_fnc_startCramAI;
    ["all", { !alive (_this select 0) }, "==", true, "C-RAM shoots down airborne drone across all machines", 18, [_tgt]] call skd_fnc_expectEach;
    ["server", { (_this select 0) ammo (_this select 1) }, "<", _ammo0, "C-RAM expended real 20mm ammunition", 5, [_cram, _cramWpn]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["keep alarm active while late JIP client p3 joins, and verify p3 receives alarm state cleanly", {
    // Remove C-RAM so nothing shoots down the hovering threat during the ~24s JIP join
    _cram setVariable ["mdu_cram_stop", true, true];
    {deleteVehicle _x;} forEach (crew _cram + [_cram]);

    private _jipDrone = ["O_UAV_01_F", AGLToASL [2800, 3100, 65], east, false] call (_lib get "spawnAirDrone");
    _jipDrone setVariable ["mdu_ai_alwaysActive", true, true];
    [_jipDrone, "SCOUT", [AGLToASL [2800, 3100, 65], 70, 400, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_jipDrone]]] call skd_fnc_cleanup;

    ["server", { (_this select 0) getVariable ["mdu_alarm_active", false] }, "==", true, "alarm active before p3 JIP join", 10, [_pole]] call skd_fnc_expectOn;

    ["p3"] call skd_fnc_join;
    ["server", { alive (_this select 0) && {(_this select 1) getVariable ["mdu_alarm_active", false]} }, "==", true, "alarm still active on server when p3 joined", 8, [_jipDrone, _pole]] call skd_fnc_expectOn;
    ["p3", { (_this select 0) getVariable ["mdu_alarm_active", false] }, "==", true, "JIP client p3 receives active FOB alarm state", 15, [_pole]] call skd_fnc_expectOn;
    ["p3", { (_this select 0) in (missionNamespace getVariable ["mdu_detector_alarmSources", []]) }, "==", true, "JIP client p3 has alarm source registered for strobe light", 10, [_pole]] call skd_fnc_expectOn;
}] call skd_fnc_step;
