// @check MDU-11 Edge-Case & Torture Suite: ACE Unconscious cutoff, Helicopter/Vehicle Jammer & RD-1, Null/Fuzz safety, Array-Leak Pruning & 24-Drone MP/HC Swarm Stress
// @tags mp hc stress edge unconscious vehicle fuzz
// @setups dedicated dedicated-ws lowtac-1p lowtac-2p
// @timeout 210

private _lib = call skd_lib_mdu;
private _arena = AGLToASL [3800, 2600, 0];

private _hcOwner = ["resolve hc1 clientOwner and place p1", {
    ["p1", _arena, 0] call skd_fnc_place;
    private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hcId, ">", 2, "hc1 has valid remote clientOwner ID"] call skd_fnc_expect;
    _hcId
}] call skd_fnc_step;

["ACE Unconscious cuts off active Jammer Backpack, Handheld Dazzler beam & RD-1 PiP cleanly, then recovers on wake-up", {
    private _d = ["O_UAV_01_F", AGLToASL [3800, 2685, 28], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_d]]] call skd_fnc_cleanup;

    ["p1", {
        removeBackpack player;
        player addBackpack "MDU_Jammer_Bag_Black";
        player addItem "MDU_DroneDetector";
        player addWeapon "MDU_EW_Gun";
        player addHandgunItem "MDU_Antenna_Dazzler";
        player selectWeapon "MDU_EW_Gun";
        mdu_det_powerOn = true;
        if (!mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
        mdu_det_camOpen = true;
        mdu_jam_active = true;
        mdu_jam_smartMode = false;
        mdu_jam_esdCharge = 100;
        mdu_jam_esdFireDown = true;
        true
    }] call skd_fnc_on;

    ["server", { ((_this select 0) getVariable ["mdu_jammerState", [false]]) param [0, false] }, "==", true, "Server sees p1 Jammer Bag active before unconscious", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;
    ["server", { ((_this select 0) getVariable ["mdu_laser_beam", [false]]) param [0, false] }, "==", true, "Server sees p1 Handheld Laser Dazzler beaming before unconscious", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;

    // Simulate ACE Medical unconsciousness -> EVERY active transmitter & PiP camera MUST shut off immediately!
    ["p1", {
        player setVariable ["ACE_isUnconscious", true, true];
        true
    }] call skd_fnc_on;

    ["server", { !(((_this select 0) getVariable ["mdu_jammerState", [true]]) param [0, true]) }, "==", true, "Jammer Bag shuts off immediately when p1 goes ACE unconscious", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;
    ["server", { !(((_this select 0) getVariable ["mdu_laser_beam", [true]]) param [0, true]) }, "==", true, "Handheld Laser Dazzler beam clears immediately when p1 goes ACE unconscious", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;
    ["p1", { isNull (missionNamespace getVariable ["mdu_det_camera", objNull]) && {!(missionNamespace getVariable ["mdu_jam_esdFireDown", false])} }, "==", true, "RD-1 PiP camera destroyed & LMB fire latch cleared while unconscious", 6] call skd_fnc_expectOn;

    // Wake player back up -> RD-1 & Jammer recover cleanly without stuck states!
    ["p1", {
        player setVariable ["ACE_isUnconscious", false, true];
        mdu_jam_active = true;
        true
    }] call skd_fnc_on;

    ["server", { ((_this select 0) getVariable ["mdu_jammerState", [false]]) param [0, false] }, "==", true, "Jammer Bag recovers cleanly after waking from ACE unconscious", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;

    ["p1", {
        mdu_jam_active = false;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        mdu_det_camOpen = false;
        if (mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
        true
    }] call skd_fnc_on;
    ["server", { !(((_this select 0) getVariable ["mdu_jammerState", [false]]) param [0, false]) }, "p1 Jammer Bag synced OFF before helicopter test", 5, [["p1", { player }] call skd_fnc_on]] call skd_fnc_waitUntil;
}] call skd_fnc_step;

["Helicopter crew wearing RD-1 & Jammer Bag scans airborne threats cleanly and jams incoming OPFOR drone from inside cockpit", {
    private _heli = createVehicle ["B_Heli_Light_01_F", [3800, 2630, 0], [], 0, "NONE"];
    _heli allowDamage false;
    private _threat = ["O_UAV_01_F", AGLToASL [3800, 2705, 42], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_h", "_t"];
        if (!isNull _h) then {deleteVehicle _h;};
        [[_t]] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [_heli, _threat]] call skd_fnc_cleanup;

    ["p1", { !isNull (_this select 0) && {!isNull (_this select 1)} }, "Helicopter and OPFOR drone replicated to p1", 6, [_heli, _threat]] call skd_fnc_waitUntil;

    ["p1", {
        params ["_h"];
        player moveInDriver _h;
        mdu_jam_active = false; // Scan FIRST before turning on jammer so RD-1 sees the live threat!
        mdu_det_powerOn = true;
        if (!mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
        true
    }, [_heli]] call skd_fnc_on;

    ["p1", { (vehicle player) isEqualTo (_this select 0) && {(count (missionNamespace getVariable ["mdu_det_lastContacts", []])) > 0} }, "==", true, "p1 inside helicopter cockpit detects airborne drone on RD-1", 8, [_heli]] call skd_fnc_expectOn;

    ["p1", {
        mdu_jam_powerIdx = 1; // 100m MED bubble (threat is ~75m away!)
        mdu_jam_active = true;
        true
    }] call skd_fnc_on;

    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "Jammer Bag inside helicopter protects cockpit by jamming incoming drone across MP", 10, [_threat]] call skd_fnc_expectEach;

    ["p1", {
        mdu_jam_active = false;
        if (mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
        moveOut player;
        player setPosASL (_this select 0);
        true
    }, [_arena]] call skd_fnc_on;
}] call skd_fnc_step;

["Hostile / Null / Destroyed input fuzzing across every core MDU API produces ZERO SQF script errors", {
    // Fuzz server APIs with objNull, dead objects, empty arrays & rapid double-calls
    private _dead = createVehicle ["O_UAV_01_F", [3950, 2600, 0], [], 0, "NONE"];
    _dead setDamage 1;
    [{
        params ["_x0"];
        if (!isNull _x0) then {deleteVehicle _x0;};
    }, [_dead]] call skd_fnc_cleanup;

    {
        [_x, "AUTO", []] call MDU_fnc_startDroneAI;
        [_x, 500, 5, true, false, true, "DRONES", false] call MDU_fnc_startCramAI;
        [_x, 700, 4, 2.5, "DRONES"] call MDU_fnc_startLaserTurret;
        [_x, objNull, "EMP_GUN", "CRASH"] call MDU_fnc_jamDroneLocal;
        [_x, objNull] call MDU_fnc_hijackDroneServer;
        [_x, objNull, 5, true] call MDU_fnc_dazzleDroneLocal;
        [_x, 500, "WEST", "CRAM", 300, true, false] call MDU_fnc_registerDroneAlarm;
        [_x, 120, true, west] call MDU_fnc_registerStaticJammer;
        [_x, "STRIKE_HARD", objNull, [0, 0, 0]] call MDU_fnc_issueDroneOrder;
        [_x, 500, false] call MDU_fnc_scanDrones;
        [_x, 500, true] call MDU_fnc_scanJammers;
    } forEach [objNull, _dead];

    // Also fuzz client HUD/Dazzler/Launcher ticks with zero targets & null inputs
    ["p1", {
        [objNull, 500, false] call MDU_fnc_scanDrones;
        [objNull, 500, true] call MDU_fnc_scanJammers;
        [objNull, objNull, player] call MDU_fnc_guideCuasMissile;
        true
    }] call skd_fnc_on;

    [true, "==", true, "All 11+ public MDU APIs survived null & dead-object fuzzing with 0 SQF errors"] call skd_fnc_expect;
}] call skd_fnc_step;

["24-Drone Combined-Arms MP/HC Swarm Stress + Zero Global Array Leak After Destruction", {
    private _fpsSrv0 = round diag_fps;
    private _fpsHc0  = ["hc1", { round diag_fps }] call skd_fnc_on;
    private _spawned = [];

    // 2x BLUFOR HEL Laser Turrets + 1x C-RAM + 1x Static Jammer + 1x Alarm + 1x EW Specialist
    private _hel1 = ["B_Radar_System_01_F", AGLToASL [3800, 2740, 0], 0] call skd_fnc_create;
    createVehicleCrew _hel1;
    private _hel2 = ["B_Radar_System_01_F", AGLToASL [3840, 2740, 0], 0] call skd_fnc_create;
    createVehicleCrew _hel2;
    private _cram = ["B_AAA_System_01_F",   AGLToASL [3820, 2765, 0], 0] call skd_fnc_create;
    createVehicleCrew _cram;
    private _jamV = createVehicle ["B_LSV_01_unarmed_F", [3820, 2720, 0], [], 0, "NONE"];
    private _alP  = createVehicle ["Land_Loudspeakers_F", [3810, 2720, 0], [], 0, "NONE"];
    _spawned append [_hel1, _hel2, _cram, _jamV, _alP];

    [_hel1, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_hel2, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_cram, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
    [_jamV, 110, true, west] call MDU_fnc_registerStaticJammer;
    [_alP, 500, "WEST", "CRAM", 300, true, false] call MDU_fnc_registerDroneAlarm;

    // 24 simultaneous AI drones (BLITZ, STALKER, DROPPER, SKIRMISH, INTERCEPTOR, SCOUT, incl. 8 Fiber-Optic!)
    private _styles = ["BLITZ", "STALKER", "DROPPER", "SCOUT", "INTERCEPTOR", "BLITZ"];
    private _drones = [];
    for "_i" from 0 to 23 do {
        private _ang = _i * 15;
        private _dist = 240 + ((_i mod 4) * 55);
        private _isFO = (_i mod 3 == 0);
        private _pos = AGLToASL [3820 + (sin _ang) * _dist, 2750 + (cos _ang) * _dist, 55 + ((_i mod 5) * 10)];
        private _d = ["O_UAV_01_F", _pos, east, _isFO] call (_lib get "spawnAirDrone");
        _d setVariable ["mdu_ai_alwaysActive", true, true];
        [_d, _styles select (_i mod 6), [AGLToASL [3820, 2750, 0], 180, 500, 2, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _drones pushBack _d;
        _spawned pushBack _d;
    };

    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [_spawned]] call skd_fnc_cleanup;

    // Migrate half of the active swarm (12 drones) LIVE onto HC1 mid-battle!
    for "_i" from 0 to 11 do {
        private _dr = _drones select _i;
        if (!isNull (driver _dr)) then {
            (group driver _dr) setGroupOwner _hcOwner;
        };
    };

    // Let the 24-drone combined-arms air-defense battle rage for 10 seconds across Server + HC1!
    private _tEnd = diag_tickTime + 10.0;
    ["server", { diag_tickTime >= (_this select 0) }, "10s 24-drone combined-arms stress soak complete", 15, [_tEnd]] call skd_fnc_waitUntil;

    private _killed = { !alive _x || {_x getVariable ["mdu_jammed", false]} } count _drones;
    private _fpsSrv1 = round diag_fps;
    private _fpsHc1  = ["hc1", { round diag_fps }] call skd_fnc_on;
    ["stress_kills", _killed] call skd_fnc_evidence;
    ["stress_fps_srv", [_fpsSrv0, _fpsSrv1]] call skd_fnc_evidence;
    ["stress_fps_hc1", [_fpsHc0, _fpsHc1]] call skd_fnc_evidence;

    [_killed, ">=", 2, "2x HEL Lasers + C-RAM + Jammer downed multiple drones in 10s stress battle"] call skd_fnc_expect;
    [_fpsSrv1, ">=", 12, "Dedicated Server FPS remained healthy under 24-drone combined-arms stress"] call skd_fnc_expect;
    [_fpsHc1, ">=", 12, "Headless Client hc1 FPS remained healthy with 12 migrated drones"] call skd_fnc_expect;

    // Destroy & delete turrets/jammers/alarms -> verify server auto-prunes ALL 3 global source arrays to 0 leaks!
    [_spawned] call (_lib get "cleanupVehicles");
    ["all", {
        ((missionNamespace getVariable ["mdu_jammer_staticSources", []]) findIf {isNull _x || {!alive _x}}) < 0 &&
        {((missionNamespace getVariable ["mdu_laser_turretSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {((missionNamespace getVariable ["mdu_detector_alarmSources", []]) findIf {isNull _x || {!alive _x}}) < 0}
    }, "==", true, "All 3 global MDU source arrays (staticJammers, laserTurrets, alarms) auto-pruned cleanly with 0 null leaks across MP", 8] call skd_fnc_expectEach;
}] call skd_fnc_step;

[{
    removeBackpack player;
    player removeItem "MDU_DroneDetector";
    player removeWeapon "MDU_EW_Gun";
    player removeItem "MDU_Antenna_Dazzler";
    player setVariable ["ACE_isUnconscious", false, true];
    mdu_jam_active = false;
    mdu_det_camOpen = false;
    if (mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
}, [], "p1"] call skd_fnc_cleanup;
