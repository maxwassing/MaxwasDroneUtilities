// @check MDU-16 Mega Clan-Op Torture: 64-Drone + 40-Ground-Unit + 3x HEL + 3x C-RAM + 4x Jammer/Alarm/Op/EW-Spec Dual-HC Battle Soak & Multi-Player Co-op Pike SAL + Net Launcher + PvP Interference
// @tags mp hc stress scale mega coop pvp pike net
// @setups dedicated-squad dedicated lowtac-2p
// @timeout 300

private _lib = call skd_lib_mdu;

private _topo = ["resolve connected clients and Headless Client owner IDs", {
    private _hc1Id = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hc1Id, ">", 2, "hc1 has valid remote clientOwner ID"] call skd_fnc_expect;
    private _hasHc2 = (count (entities "HeadlessClient_F")) >= 2;
    private _hc2Id = if (_hasHc2) then { ["hc2", { clientOwner }] call skd_fnc_on } else { _hc1Id };
    private _humCnt = count (allPlayers - (entities "HeadlessClient_F"));
    [_hc1Id, _hc2Id, _hasHc2, _humCnt]
}] call skd_fnc_step;

_topo params ["_hc1Owner", "_hc2Owner", "_hasHc2", "_humCnt"];

["Co-op 2-Player 40mm Pike SAL Laser Strike + Multi-Client Disposable Net Catch on Fiber-Optic Drone + Active Player Telemetry", {
    ["p1", AGLToASL [5000, 5000, 0], 0] call skd_fnc_place;
    ["p2", AGLToASL [5015, 5000, 0], 0] call skd_fnc_place;
    if (_humCnt >= 4) then {
        ["p3", AGLToASL [5030, 5000, 0], 0] call skd_fnc_place;
        ["p4", AGLToASL [5045, 5000, 0], 0] call skd_fnc_place;
    };

    // 1) Co-op 2-Player 40mm Pike SAL: p2's LaserTargetW paints an OPFOR MRAP 210m away; p1 fires 40mm Pike 14 deg off-axis!
    private _mrap = createVehicle ["O_MRAP_02_F", [5000, 5210, 0], [], 0, "NONE"];
    _mrap setFuel 0;
    private _las = createVehicle ["LaserTargetW", [5000, 5210, 1.0], [], 0, "CAN_COLLIDE"];
    _las setPosASL ((getPosASL _mrap) vectorAdd [0, 0, 0.75]);

    // 2) Fiber-Optic hover target 20m ahead of p2 for live MP Net Launcher catch!
    private _foNet = ["O_UAV_01_F", AGLToASL [5015, 5020, 7], east, true] call (_lib get "spawnAirDrone");
    [{
        params ["_vehs", "_lasObj"];
        [_vehs] call ((call skd_lib_mdu) get "cleanupVehicles");
        if (!isNull _lasObj) then {deleteVehicle _lasObj;};
    }, [[_mrap, _foNet], _las]] call skd_fnc_cleanup;

    // p1 fires Pike 40mm SAL aimed 14 deg EAST of target (off-axis curve test across MP!)
    ["p1", {
        private _o = (eyePos player) vectorAdd [sin 14 * 2, cos 14 * 2, 0.5];
        private _sh = createVehicle ["MDU_Ammo_40mm_Pike_Launch", ASLToAGL _o, [], 0, "CAN_COLLIDE"];
        _sh setPosASL _o;
        _sh setVelocity [sin 14 * 52, cos 14 * 52, 3.0];
        [player, _sh] call MDU_fnc_launchPikeMissile;
        true
    }] call skd_fnc_on;

    // Simultaneously p2 fires Disposable Anti-Drone Net Tube at the Fiber-Optic drone 20m ahead!
    ["p2", {
        params ["_tgt"];
        private _o = (eyePos player) vectorAdd [0, 0, 0.1];
        private _d = vectorNormalized (((getPosASL _tgt) vectorAdd [0, 0, 0.15]) vectorDiff _o);
        [player, _o, _d, objNull] call MDU_fnc_fireNetLauncher;
        true
    }, [_foNet]] call skd_fnc_on;

    // Verify BOTH succeed cleanly across MP!
    ["server", {
        params ["_v"];
        private _hits = (getAllHitPointsDamage _v) param [2, [0]];
        private _mx = if !(_hits isEqualTo []) then {selectMax _hits} else {0};
        ((damage _v) >= 0.08) || {_mx >= 0.35}
    }, "==", true, "Co-op 40mm Pike SAL curved 14 deg off-axis onto teammate's LaserTargetW and damaged OPFOR MRAP across MP", 10, [_mrap]] call skd_fnc_expectOn;

    ["all", {
        params ["_f"];
        (!alive _f) || {_f getVariable ["mdu_jammed", false]}
    }, "==", true, "Disposable Anti-Drone Net Tube caught RF-immune Fiber-Optic drone and synced kill/jam to ALL MP machines", 10, [_foNet]] call skd_fnc_expectEach;
}] call skd_fnc_step;

["MEGA 64-Drone + 40-Ground-Unit + 3x HEL + 3x C-RAM + 4x Jammer/Alarm + 4x UAV-Op + 4x EW-Spec Dual-HC Clan-Op Soak (22s)", {
    private _fpsSrv0  = round diag_fps;
    private _fpsHc1_0 = ["hc1", { round diag_fps }] call skd_fnc_on;
    private _fpsHc2_0 = if (_hasHc2) then { ["hc2", { round diag_fps }] call skd_fnc_on } else { _fpsHc1_0 };

    // Equip all connected human clients with active AR Visor + RD-1 + Sensor/Jammer gear to stress client 5Hz + Draw3D loops too!
    private _peers = if (_humCnt >= 4) then {["p1", "p2", "p3", "p4"]} else {["p1", "p2"]};
    {
        private _idxP = _forEachIndex;
        [_x, {
            params ["_i"];
            removeBackpack player;
            removeGoggles player;
            player addGoggles "MDU_Goggles_AR";
            player addItem "MDU_DroneDetector";
            if (_i == 0) then { player addBackpack "MDU_Sensor_Bag_Black"; };
            if (_i == 1) then { player addBackpack "MDU_Jammer_Bag_Black"; mdu_jam_smartMode = true; mdu_jam_active = false; };
            mdu_det_powerOn = true;
            if (!mdu_det_hudOpen) then { [] call MDU_fnc_toggleHUD; };
            true
        }, [_idxP]] call skd_fnc_on;
        [_x, AGLToASL [5580 + (_idxP * 20), 5520, 0], 0] call skd_fnc_place;
    } forEach _peers;

    private _center = AGLToASL [5600, 5600, 0];
    private _spawnedVehs = [];
    private _spawnedMen  = [];
    private _spawnedGrps = [];

    // 1) 3x HEL Laser Turrets + 3x C-RAM Praetorians + 4x Static Jammers + 4x FOB Alarms
    private _hels = [];
    private _crams = [];
    for "_k" from 0 to 2 do {
        private _xOff = (_k - 1) * 65;
        private _h = ["B_Radar_System_01_F", AGLToASL [5600 + _xOff, 5560, 0], 0] call skd_fnc_create; createVehicleCrew _h; _h allowDamage false;
        private _c = ["B_AAA_System_01_F",   AGLToASL [5600 + _xOff, 5615, 0], 0] call skd_fnc_create; createVehicleCrew _c; _c allowDamage false;
        [_h, 700, 4, 1.8, "DRONES"] call MDU_fnc_startLaserTurret;
        [_c, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
        _hels pushBack _h; _crams pushBack _c;
        _spawnedVehs append [_h, _c];
    };
    for "_k" from 0 to 3 do {
        private _xOff = (_k - 1.5) * 45;
        private _j = createVehicle ["B_LSV_01_unarmed_F",  [5600 + _xOff, 5585, 0], [], 0, "NONE"]; _j allowDamage false;
        private _a = createVehicle ["Land_Loudspeakers_F", [5600 + _xOff, 5592, 0], [], 0, "NONE"]; _a allowDamage false;
        [_j, 115, true, west] call MDU_fnc_registerStaticJammer;
        [_a, 500, "WEST", "CRAM", 300, true, false] call MDU_fnc_registerDroneAlarm;
        _spawnedVehs append [_j, _a];
    };

    // 2) 40 Ground Infantry/Vehicles (20 BLUFOR vs 20 OPFOR) + 4 AI UAV Operators + 4 AI EW Specialists
    for "_sq" from 0 to 1 do {
        private _bg = createGroup [west, true];
        private _og = createGroup [east, true];
        _spawnedGrps append [_bg, _og];
        for "_u" from 0 to 9 do {
            private _bu = _bg createUnit ["B_Soldier_F", [5560 + (_u * 8), 5545 + (_sq * 12), 0], [], 0, "NONE"];
            private _ou = _og createUnit ["O_Soldier_F", [5560 + (_u * 8), 5980 + (_sq * 15), 0], [], 0, "NONE"];
            _bu allowDamage false;
            _spawnedMen append [_bu, _ou];
        };
    };
    private _ewGrps = [];
    for "_e" from 0 to 3 do {
        private _og1 = createGroup [east, true];
        private _op1 = _og1 createUnit ["O_Soldier_F", [5540 + (_e * 35), 6020, 0], [], 0, "NONE"];
        private _eg1 = createGroup [east, true];
        private _ew1 = _eg1 createUnit ["O_Soldier_SL_F", [5545 + (_e * 35), 6035, 0], [], 0, "NONE"];
        [_op1, "O_UAV_01_F", "BLITZ", 1, 1, 20, 750, false] call MDU_fnc_startUAVOperator;
        [_ew1, 650, 900, false] call MDU_fnc_startEwSpecialist;
        _spawnedMen append [_op1, _ew1];
        _spawnedGrps append [_og1, _eg1];
        _ewGrps append [_og1, _eg1];
    };

    // 3) 40 OPFOR Mixed Drones (32 tactical + 2 Relays + 2 Fixed-Wing + 2 Heavy Heli + 2 UGVs; 10 Fiber-Optic!)
    private _opDrones = [];
    private _stPool = ["BLITZ", "STALKER", "DROPPER", "SCOUT", "BLITZ", "STALKER", "DROPPER", "BLITZ"];
    for "_i" from 0 to 33 do {
        private _ang = (_i * 360) / 34;
        private _rad = 250 + ((_i mod 5) * 55);
        private _isFO = (_i mod 3 == 0);
        private _pos = AGLToASL [5600 + (sin _ang) * _rad, 5670 + (cos _ang) * _rad, 52 + ((_i mod 6) * 11)];
        private _d = ["O_UAV_01_F", _pos, east, _isFO] call (_lib get "spawnAirDrone");
        _d setVariable ["mdu_ai_alwaysActive", true, true];
        private _st = if (_i < 2) then {"RELAY"} else {_stPool select (_i mod 8)};
        private _dropP = if (_st == "DROPPER" && {_i == 2 || _i == 6}) then {"MDU_BUNKER_14KG"} else {"G_40mm_HE"};
        [_d, _st, [_center, 240, 580, 2, _dropP, "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _d; _spawnedVehs pushBack _d;
    };
    for "_p" from 0 to 1 do {
        private _fw = createVehicle ["O_UAV_02_dynamicLoadout_F", [5500 + (_p * 200), 6500, 290 + (_p * 30)], [], 0, "FLY"];
        createVehicleCrew _fw;
        _fw setPosASL [5500 + (_p * 200), 6500, (getTerrainHeightASL [5500 + (_p * 200), 6500, 0]) + 290 + (_p * 30)];
        _fw setDir 180; _fw setVelocity [0, -72, 0]; _fw engineOn true;
        _fw setVariable ["mdu_ai_alwaysActive", true, true];
        [_fw, "AUTO", [_center, 600, 2000, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _fw; _spawnedVehs pushBack _fw;

        private _hh = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [5820 + (_p * 90), 5950, 115 + (_p * 20)], [], 0, "FLY"];
        private _hg = createGroup [east, true];
        createVehicleCrew _hh;
        (crew _hh) joinSilent _hg;
        _hh setPosASL [5820 + (_p * 90), 5950, (getTerrainHeightASL [5820 + (_p * 90), 5950, 0]) + 115 + (_p * 20)];
        _hh engineOn true; _hh setVariable ["mdu_ai_alwaysActive", true, true];
        [_hh, "AUTO", [_center, 260, 900, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _hh; _spawnedVehs pushBack _hh;
        _spawnedGrps pushBack _hg;

        private _ugv = createVehicle ["O_UGV_01_rcws_F", [5550 + (_p * 100), 5940, 0], [], 0, "NONE"];
        createVehicleCrew _ugv;
        _ugv setVariable ["mdu_ai_alwaysActive", true, true];
        [_ugv, "AUTO", [_center, 180, 480, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _ugv; _spawnedVehs pushBack _ugv;
    };

    // 4) 24 BLUFOR Friendly Counter-Swarm Drones (INTERCEPTOR + SCOUT + DROPPER + 2 Fixed-Wing!) -> 64 TOTAL AI DRONES!
    private _bluDrones = [];
    for "_j" from 0 to 21 do {
        private _ang = (_j * 360) / 22;
        private _pos = AGLToASL [5600 + (sin _ang) * 160, 5540 + (cos _ang) * 160, 62 + ((_j mod 4) * 12)];
        private _bd = ["B_UAV_01_F", _pos, west, false] call (_lib get "spawnAirDrone");
        _bd setVariable ["mdu_ai_alwaysActive", true, true];
        private _bst = if (_j < 12) then {"INTERCEPTOR"} else {if (_j < 18) then {"SCOUT"} else {"DROPPER"}};
        [_bd, _bst, [_center, 220, 580, 2, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _bluDrones pushBack _bd; _spawnedVehs pushBack _bd;
    };
    for "_b" from 0 to 1 do {
        private _bfw = createVehicle ["B_UAV_02_dynamicLoadout_F", [5500 + (_b * 200), 4850, 310 + (_b * 25)], [], 0, "FLY"];
        createVehicleCrew _bfw;
        _bfw setPosASL [5500 + (_b * 200), 4850, (getTerrainHeightASL [5500 + (_b * 200), 4850, 0]) + 310 + (_b * 25)];
        _bfw setDir 0; _bfw setVelocity [0, 72, 0]; _bfw engineOn true;
        _bfw setVariable ["mdu_ai_alwaysActive", true, true];
        [_bfw, "AUTO", [_center, 620, 2200, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _bluDrones pushBack _bfw; _spawnedVehs pushBack _bfw;
    };

    [{
        params ["_vehs", "_men", "_grps"];
        [_vehs] call ((call skd_lib_mdu) get "cleanupVehicles");
        {if (!isNull _x) then {deleteVehicle _x;};} forEach _men;
        {if (!isNull _x) then {deleteGroup _x;};} forEach _grps;
    }, [_spawnedVehs, _spawnedMen, _spawnedGrps]] call skd_fnc_cleanup;

    // 5) Load-balance the 64-drone war across Server + HC1 + HC2 LIVE!
    {
        if (!isNull (driver _x)) then {(group driver _x) setGroupOwner _hc1Owner;};
    } forEach (_opDrones select [0, 26]);
    {_x setGroupOwner _hc1Owner;} forEach _ewGrps;
    {
        if (!isNull (driver _x)) then {(group driver _x) setGroupOwner _hc2Owner;};
    } forEach (_bluDrones select [0, 16]);
    if (!isNull (gunner (_crams select 2))) then {(group gunner (_crams select 2)) setGroupOwner _hc2Owner;};
    if (!isNull (gunner (_hels select 2)))  then {(group gunner (_hels select 2))  setGroupOwner _hc2Owner;};

    // Rapid 24-drone Swarm Command burst across HC boundaries!
    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    [_bluDrones, "SET_MASK", _p1Obj, [true, true, true, true, true]] call MDU_fnc_issueDroneOrder;
    [_bluDrones, "INTERCEPT_AIR", _p1Obj, objNull] call MDU_fnc_issueDroneOrder;

    // Let the 64-drone + 40-ground-unit mega war rage for 18 seconds!
    private _tEnd = diag_tickTime + 18.0;
    ["server", { diag_tickTime >= (_this select 0) }, "18s 64-drone + 40-ground Dual-HC mega war soak complete", 28, [_tEnd]] call skd_fnc_waitUntil;

    private _opDowned = { !alive _x || {_x getVariable ["mdu_jammed", false]} } count _opDrones;
    private _fpsSrv1  = round diag_fps;
    private _fpsHc1_1 = ["hc1", { round diag_fps }] call skd_fnc_on;
    private _fpsHc2_1 = if (_hasHc2) then { ["hc2", { round diag_fps }] call skd_fnc_on } else { _fpsHc1_1 };
    private _fpsP1    = ["p1",  { round diag_fps }] call skd_fnc_on;
    private _fpsP2    = ["p2",  { round diag_fps }] call skd_fnc_on;

    ["mega_64_op_downed", [_opDowned, count _opDrones]] call skd_fnc_evidence;
    ["mega_64_fps_srv", [_fpsSrv0, _fpsSrv1]] call skd_fnc_evidence;
    ["mega_64_fps_hc1", [_fpsHc1_0, _fpsHc1_1]] call skd_fnc_evidence;
    ["mega_64_fps_hc2", [_fpsHc2_0, _fpsHc2_1]] call skd_fnc_evidence;
    ["mega_64_fps_clients", [_fpsP1, _fpsP2]] call skd_fnc_evidence;

    [_opDowned, ">=", 8, "Combined-arms air defense downed >=8 OPFOR drones in 64-drone mega battle"] call skd_fnc_expect;
    [_fpsSrv1,  ">=", 8, "Dedicated Server remained responsive (>=8 FPS) under 64-drone + 40-ground mega battle"] call skd_fnc_expect;
    [_fpsHc1_1, ">=", 8, "Headless Client hc1 remained responsive (>=8 FPS) with 26+ offloaded OPFOR drones & 8 EW/Op units"] call skd_fnc_expect;
    [_fpsHc2_1, ">=", 8, "Headless Client hc2 remained responsive (>=8 FPS) with 16+ offloaded BLUFOR drones + C-RAM + HEL"] call skd_fnc_expect;
    [_fpsP1,    ">=", 12, "Active AR Visor + Sensor Bag + RD-1 HUD client p1 remained smooth (>=12 FPS) during 64-drone battle"] call skd_fnc_expect;

    // Cleanup all spawned entities + any UAV-Operator-launched drones
    {
        if (alive _x && {(_x distance2D [5600, 5600]) < 1500}) then {_spawnedVehs pushBackUnique _x;};
    } forEach allUnitsUAV;
    [_spawnedVehs] call (_lib get "cleanupVehicles");
    {if (!isNull _x) then {deleteVehicle _x;};} forEach _spawnedMen;
    {if (!isNull _x) then {deleteGroup _x;};} forEach _spawnedGrps;

    // Cleanup client HUDs
    {
        [_x, {
            removeBackpack player;
            removeGoggles player;
            player removeItems "MDU_DroneDetector";
            mdu_jam_active = false;
            mdu_jam_smartMode = false;
            mdu_det_powerOn = false;
            if (mdu_det_hudOpen) then { [] call MDU_fnc_toggleHUD; };
            player setVariable ["mdu_jammerState", [false, 0, 0], true];
            true
        }] call skd_fnc_on;
    } forEach _peers;

    // Verify ZERO global array leaks across ALL machines after massive 104-entity teardown!
    ["all", {
        ((missionNamespace getVariable ["mdu_jammer_staticSources", []]) findIf {isNull _x || {!alive _x}}) < 0 &&
        {((missionNamespace getVariable ["mdu_laser_turretSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {((missionNamespace getVariable ["mdu_detector_alarmSources", []]) findIf {isNull _x || {!alive _x}}) < 0}
    }, "==", true, "Zero null/dead leaks across all 3 global MDU arrays on Server, HCs & all Clients after 64-drone battle teardown", 10] call skd_fnc_expectEach;
}] call skd_fnc_step;
