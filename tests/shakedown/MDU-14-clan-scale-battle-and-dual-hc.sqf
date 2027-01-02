// @check MDU-14 Clan-Scale Multiplayer Battle: 4-Player Squad Triangulation & Datalink, 36-Drone + 16-Ground Combined-Arms Dual-HC Soak, Concurrent Player EW/Launcher/Command Actions & Mid-Battle Late JIP
// @tags mp hc jip stress scale clan squad dual-hc
// @setups dedicated-squad dedicated lowtac-2p
// @timeout 260

private _lib = call skd_lib_mdu;
private _base = AGLToASL [4200, 4200, 0];

private _topo = ["resolve connected clients and Headless Client owner IDs", {
    private _hc1Id = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hc1Id, ">", 2, "hc1 has valid remote clientOwner ID"] call skd_fnc_expect;

    private _hasHc2 = (count (entities "HeadlessClient_F")) >= 2;
    private _hc2Id = if (_hasHc2) then { ["hc2", { clientOwner }] call skd_fnc_on } else { _hc1Id };
    private _humCnt = count (allPlayers - (entities "HeadlessClient_F"));
    private _hasSquad4 = (_humCnt >= 4);

    ["topology", [_humCnt, _hasHc2, _hc1Id, _hc2Id]] call skd_fnc_evidence;
    [_hc1Id, _hc2Id, _hasHc2, _hasSquad4]
}] call skd_fnc_step;

_topo params ["_hc1Owner", "_hc2Owner", "_hasHc2", "_hasSquad4"];

["4-Player Squad Synergy: 3-Node RD-1 Triangulation (Tier 2), Sensor Bag Standalone AR Pulses + Tier 3 Aura, Cross-Player LPDA Tagging & RF Noise", {
    // Space p1, p2, p3 at 28m triangle (must be >= 12m apart for genuine squad trilateration!)
    ["p1", AGLToASL [4200, 4200, 0], 0] call skd_fnc_place;
    ["p2", AGLToASL [4228, 4200, 0], 0] call skd_fnc_place;
    if (_hasSquad4) then {
        ["p3", AGLToASL [4214, 4226, 0], 0] call skd_fnc_place;
        ["p4", AGLToASL [4214, 4176, 0], 0] call skd_fnc_place;
    };

    private _opDrn = ["O_UAV_01_F", AGLToASL [4214, 4390, 45], east, false] call (_lib get "spawnAirDrone");
    private _foDrn = ["O_UAV_01_F", AGLToASL [4240, 4360, 42], east, true]  call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_opDrn, _foDrn]]] call skd_fnc_cleanup;

    // Give p1, p2, (and p3 if 4p) pocket RD-1 + AR Visor (NO Sensor Bag yet!)
    private _rdPeers = if (_hasSquad4) then {["p1", "p2", "p3"]} else {["p1", "p2"]};
    {
        [_x, {
            removeBackpack player;
            removeGoggles player;
            player addGoggles "MDU_Goggles_AR";
            player addItem "MDU_DroneDetector";
            mdu_det_powerOn = true;
            mdu_det_scnPings = createHashMap;
            true
        }] call skd_fnc_on;
    } forEach _rdPeers;

    // With 3 spaced human RD-1 nodes (p1+p2+p3) -> MUST reach Tier 2 Pinpoint Triangulation! (2 nodes -> Tier 1!)
    private _wantTier = if (_hasSquad4) then {2} else {1};
    ["p1", { (missionNamespace getVariable ["mdu_det_triTier", 0]) >= (_this select 0) }, "==", true, format ["p1 reached Squad Triangulation Tier %1 with spaced teammates", _wantTier], 10, [_wantTier]] call skd_fnc_expectOn;
    ["p2", { (missionNamespace getVariable ["mdu_det_triTier", 0]) >= (_this select 0) }, "==", true, format ["p2 reached Squad Triangulation Tier %1 with spaced teammates", _wantTier], 10, [_wantTier]] call skd_fnc_expectOn;
    if (_hasSquad4) then {
        ["p3", { (missionNamespace getVariable ["mdu_det_triTier", 0]) >= 2 }, "==", true, "p3 reached Squad Triangulation Tier 2 with 3 spaced RD-1 nodes", 10] call skd_fnc_expectOn;

        // Now equip p4 with Sensor Backpack + AR Visor ONLY (NO pocket RD-1!) ->
        // 1) p4 gets standalone AR Soft RF Pulses (without pocket RD-1, and Fiber-Optic hidden!)
        // 2) p1/p2/p3 within 100m auto-upgrade to Tier 3 Sensor Array!
        ["p4", {
            removeBackpack player;
            removeGoggles player;
            player removeItems "MDU_DroneDetector";
            player addBackpack "MDU_Sensor_Bag_Black";
            player addGoggles "MDU_Goggles_AR";
            mdu_det_scnPings = createHashMap;
            true
        }] call skd_fnc_on;

        ["p4", {
            params ["_rf", "_fo"];
            private _arr = missionNamespace getVariable ["mdu_det_arSoftRf", []];
            ((_arr findIf {(_x select 0) isEqualTo _rf}) >= 0) && {(_arr findIf {(_x select 0) isEqualTo _fo}) < 0}
        }, "==", true, "p4 wearing Sensor Bag + AR Visor alone sees soft RF pulse for RF drone while Fiber-Optic stays invisible", 10, [_opDrn, _foDrn]] call skd_fnc_expectOn;

        ["p1", { (missionNamespace getVariable ["mdu_det_triTier", 0]) == 3 }, "==", true, "p1 auto-upgraded to Tier 3 from p4 Sensor Backpack within 100m", 10] call skd_fnc_expectOn;
        ["p3", { (missionNamespace getVariable ["mdu_det_triTier", 0]) == 3 }, "==", true, "p3 auto-upgraded to Tier 3 from p4 Sensor Backpack within 100m", 10] call skd_fnc_expectOn;
    };

    // p1 completes LPDA Scanner tag -> shared across ALL teammates' AR Visors within 500m!
    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    [_opDrn, _p1Obj, "OPFOR", [1, 0.34, 0.28, 1], "AR-2 Darter", "UAV", "AIR_UAV", 90] remoteExecCall ["MDU_fnc_receiveSharedArTag", west];

    ["p2", {
        params ["_u"];
        private _k = netId _u;
        !((mdu_det_scnPings getOrDefault [_k, []]) isEqualTo [])
    }, "==", true, "p2 received p1 shared LPDA AR Visor tag over MP", 8, [_opDrn]] call skd_fnc_expectOn;

    if (_hasSquad4) then {
        ["p3", {
            params ["_u"];
            private _k = netId _u;
            !((mdu_det_scnPings getOrDefault [_k, []]) isEqualTo [])
        }, "==", true, "p3 received p1 shared LPDA AR Visor tag over MP", 8, [_opDrn]] call skd_fnc_expectOn;
        ["p4", {
            params ["_u"];
            private _k = netId _u;
            !((mdu_det_scnPings getOrDefault [_k, []]) isEqualTo [])
        }, "==", true, "p4 received p1 shared LPDA AR Visor tag over MP", 8, [_opDrn]] call skd_fnc_expectOn;
    };

    // p2 activates HIGH Overdrive Jammer Backpack -> p1's RD-1 registers RF noise interference!
    ["p2", {
        removeBackpack player;
        player addBackpack "MDU_Jammer_Bag_Black";
        mdu_jam_powerIdx = 2; // HIGH Overdrive (45m noise radius, p1 is 28m away!)
        mdu_jam_smartMode = false;
        mdu_jam_active = true;
        true
    }] call skd_fnc_on;

    ["p1", { (missionNamespace getVariable ["mdu_det_rfNoiseLevel", 0]) > 0.25 }, "==", true, "p1 RD-1 detects RF wideband noise from p2 Overdrive Jammer 28m away", 8] call skd_fnc_expectOn;

    ["p2", {
        mdu_jam_active = false;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        true
    }] call skd_fnc_on;
}] call skd_fnc_step;

["36-Drone + 16-Ground-Unit + Full Combined-Arms Dual-HC Battle Soak (22s) with Concurrent Player Swarm/Launcher/Drone40 Actions & Mid-Battle Late JIP", {
    private _fpsSrv0 = round diag_fps;
    private _fpsHc1_0 = ["hc1", { round diag_fps }] call skd_fnc_on;
    private _fpsHc2_0 = if (_hasHc2) then { ["hc2", { round diag_fps }] call skd_fnc_on } else { _fpsHc1_0 };

    private _center = AGLToASL [4600, 4600, 0];
    private _spawnedVehs = [];
    private _spawnedMen = [];
    private _spawnedGrps = [];

    // 1) BLUFOR Air-Defense FOB: 2x HEL Laser Turrets + 2x C-RAM Praetorians + 2x Static Jammers + 2x FOB Alarms
    private _hel1 = ["B_Radar_System_01_F", AGLToASL [4560, 4560, 0], 0] call skd_fnc_create; createVehicleCrew _hel1; _hel1 allowDamage false;
    private _hel2 = ["B_Radar_System_01_F", AGLToASL [4640, 4560, 0], 0] call skd_fnc_create; createVehicleCrew _hel2; _hel2 allowDamage false;
    private _cram1 = ["B_AAA_System_01_F",  AGLToASL [4580, 4610, 0], 0] call skd_fnc_create; createVehicleCrew _cram1; _cram1 allowDamage false;
    private _cram2 = ["B_AAA_System_01_F",  AGLToASL [4620, 4610, 0], 0] call skd_fnc_create; createVehicleCrew _cram2; _cram2 allowDamage false;
    private _jam1 = createVehicle ["B_LSV_01_unarmed_F",  [4570, 4585, 0], [], 0, "NONE"]; _jam1 allowDamage false;
    private _jam2 = createVehicle ["B_LSV_01_unarmed_F",  [4630, 4585, 0], [], 0, "NONE"]; _jam2 allowDamage false;
    private _al1  = createVehicle ["Land_Loudspeakers_F", [4585, 4585, 0], [], 0, "NONE"]; _al1 allowDamage false;
    private _al2  = createVehicle ["Land_Loudspeakers_F", [4615, 4585, 0], [], 0, "NONE"]; _al2 allowDamage false;
    private _net1 = createVehicle ["CamoNet_BLUFOR_big_F", [4600, 4570, 0], [], 0, "CAN_COLLIDE"];
    _net1 setVariable ["mdu_isDroneNet", true, true];
    _spawnedVehs append [_hel1, _hel2, _cram1, _cram2, _jam1, _jam2, _al1, _al2, _net1];

    [_hel1, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_hel2, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_cram1, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
    [_cram2, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
    [_jam1, 110, true, west] call MDU_fnc_registerStaticJammer;
    [_jam2, 110, true, west] call MDU_fnc_registerStaticJammer;
    [_al1, 500, "WEST", "CRAM", 300, true, false] call MDU_fnc_registerDroneAlarm;
    [_al2, 500, "WEST", "CRAM", 300, true, false] call MDU_fnc_registerDroneAlarm;

    // 2) 16 AI Ground Infantry + 2 AI EW Specialists + 2 AI UAV Operators (8 BLUFOR vs 8 OPFOR)
    private _bluG = createGroup [west, true];
    private _opG  = createGroup [east, true];
    _spawnedGrps append [_bluG, _opG];
    for "_m" from 0 to 7 do {
        private _bu = _bluG createUnit ["B_Soldier_F", [4580 + (_m * 6), 4565, 0], [], 0, "NONE"];
        private _ou = _opG  createUnit ["O_Soldier_F", [4580 + (_m * 6), 4940, 0], [], 0, "NONE"];
        _bu allowDamage false;
        _spawnedMen append [_bu, _ou];
    };
    private _opEwG = createGroup [east, true];
    private _opEw = _opEwG createUnit ["O_Soldier_SL_F", [4600, 4960, 0], [], 0, "NONE"];
    private _opUavG = createGroup [east, true];
    private _opUav = _opUavG createUnit ["O_Soldier_F", [4615, 4960, 0], [], 0, "NONE"];
    _spawnedMen append [_opEw, _opUav];
    _spawnedGrps append [_opEwG, _opUavG];
    [_opEw, 650, 900, false] call MDU_fnc_startEwSpecialist;
    [_opUav, "O_UAV_01_F", "BLITZ", 2, 1, 15, 700, false] call MDU_fnc_startUAVOperator;

    // 3) 24 OPFOR Mixed Swarm (BLITZ, STALKER, DROPPER, SCOUT, RELAY, AMBUSH + 1 Fixed-Wing + 1 Heavy Heli + 2 UGVs; 6 Fiber-Optic!)
    private _opDrones = [];
    private _opStyles = ["BLITZ", "STALKER", "DROPPER", "SCOUT", "BLITZ", "STALKER"];
    for "_i" from 0 to 19 do {
        private _ang = _i * 18;
        private _rad = 260 + ((_i mod 4) * 55);
        private _isFO = (_i mod 3 == 0);
        private _pos = AGLToASL [4600 + (sin _ang) * _rad, 4660 + (cos _ang) * _rad, 55 + ((_i mod 5) * 12)];
        private _d = ["O_UAV_01_F", _pos, east, _isFO] call (_lib get "spawnAirDrone");
        _d setVariable ["mdu_ai_alwaysActive", true, true];
        private _st = if (_i == 0) then {"RELAY"} else {_opStyles select (_i mod 6)};
        [_d, _st, [_center, 220, 550, 2, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _d;
        _spawnedVehs pushBack _d;
    };
    // +1 OPFOR Fixed-Wing UCAV, +1 OPFOR Heavy Heli, +2 OPFOR Ground UGVs
    private _opFw = createVehicle ["O_UAV_02_dynamicLoadout_F", [4600, 5400, 280], [], 0, "FLY"];
    createVehicleCrew _opFw;
    _opFw setPosASL [4600, 5400, (getTerrainHeightASL [4600, 5400, 0]) + 280];
    _opFw setDir 180; _opFw setVelocity [0, -70, 0]; _opFw engineOn true;
    _opFw setVariable ["mdu_ai_alwaysActive", true, true];
    [_opFw, "AUTO", [_center, 550, 1800, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    _opDrones pushBack _opFw; _spawnedVehs pushBack _opFw;

    private _opHh = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [4850, 4950, 115], [], 0, "FLY"];
    private _hhG = createGroup [east, true];
    createVehicleCrew _opHh;
    (crew _opHh) joinSilent _hhG;
    _opHh setPosASL [4850, 4950, (getTerrainHeightASL [4850, 4950, 0]) + 115];
    _opHh engineOn true; _opHh setVariable ["mdu_ai_alwaysActive", true, true];
    [_opHh, "AUTO", [_center, 260, 900, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    _opDrones pushBack _opHh; _spawnedVehs pushBack _opHh;

    for "_u" from 0 to 1 do {
        private _ugv = createVehicle ["O_UGV_01_rcws_F", [4560 + (_u * 80), 4890, 0], [], 0, "NONE"];
        createVehicleCrew _ugv;
        _ugv setVariable ["mdu_ai_alwaysActive", true, true];
        [_ugv, "AUTO", [_center, 180, 450, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _opDrones pushBack _ugv; _spawnedVehs pushBack _ugv;
    };

    // 4) 12 BLUFOR Friendly Counter-Swarm (INTERCEPTOR, SCOUT, DROPPER, Fixed-Wing) commanded by player!
    private _bluDrones = [];
    for "_j" from 0 to 10 do {
        private _ang = _j * 32;
        private _pos = AGLToASL [4600 + (sin _ang) * 140, 4540 + (cos _ang) * 140, 62 + ((_j mod 3) * 14)];
        private _bd = ["B_UAV_01_F", _pos, west, false] call (_lib get "spawnAirDrone");
        _bd setVariable ["mdu_ai_alwaysActive", true, true];
        private _bst = if (_j < 6) then {"INTERCEPTOR"} else {if (_j < 9) then {"SCOUT"} else {"DROPPER"}};
        [_bd, _bst, [_center, 200, 550, 2, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _bluDrones pushBack _bd; _spawnedVehs pushBack _bd;
    };
    private _bluFw = createVehicle ["B_UAV_02_dynamicLoadout_F", [4600, 3900, 310], [], 0, "FLY"];
    createVehicleCrew _bluFw;
    _bluFw setPosASL [4600, 3900, (getTerrainHeightASL [4600, 3900, 0]) + 310];
    _bluFw setDir 0; _bluFw setVelocity [0, 72, 0]; _bluFw engineOn true;
    _bluFw setVariable ["mdu_ai_alwaysActive", true, true];
    [_bluFw, "AUTO", [_center, 600, 2200, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    _bluDrones pushBack _bluFw; _spawnedVehs pushBack _bluFw;

    [{
        params ["_vehs", "_men", "_grps"];
        [_vehs] call ((call skd_lib_mdu) get "cleanupVehicles");
        {if (!isNull _x) then {deleteVehicle _x;};} forEach _men;
        {if (!isNull _x) then {deleteGroup _x;};} forEach _grps;
    }, [_spawnedVehs, _spawnedMen, _spawnedGrps]] call skd_fnc_cleanup;

    // 5) DUAL-HC SPLIT MID-BATTLE: Move OPFOR swarm + EW Spec to hc1, BLUFOR swarm + C-RAM2 + HEL2 to hc2!
    {
        if (!isNull (driver _x)) then {(group driver _x) setGroupOwner _hc1Owner;};
    } forEach (_opDrones select [0, 14]);
    _opEwG setGroupOwner _hc1Owner;
    {
        if (!isNull (driver _x)) then {(group driver _x) setGroupOwner _hc2Owner;};
    } forEach (_bluDrones select [0, 8]);
    if (!isNull (gunner _cram2)) then {(group gunner _cram2) setGroupOwner _hc2Owner;};
    if (!isNull (gunner _hel2))  then {(group gunner _hel2)  setGroupOwner _hc2Owner;};

    // 6) Concurrent multi-player actions DURING the raging 36-drone Dual-HC battle!
    private _cmdPeer = if (_hasSquad4) then {"p4"} else {"p1"};
    private _cmdObj = [_cmdPeer, { player }] call skd_fnc_on;

    // Rapid swarm command sequence across 12 BLUFOR drones spanning Server + HC2!
    [_bluDrones, "SET_MASK", _cmdObj, [true, true, true, true, true]] call MDU_fnc_issueDroneOrder;
    [_bluDrones, "STRIKE_HARD", _cmdObj, AGLToASL [4600, 4920, 0]] call MDU_fnc_issueDroneOrder;
    [_bluDrones, "INTERCEPT_AIR", _cmdObj, objNull] call MDU_fnc_issueDroneOrder;

    // Live 40mm Drone40 Recon & Airborne Jammer deployments on Server!
    [_cmdObj, "RECON",  AGLToASL [4595, 4630, 52], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    [_cmdObj, "JAMMER", AGLToASL [4610, 4630, 58], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;

    // Tear Anti-Drone Net mid-battle (syncs JIP!)
    _net1 setVariable ["mdu_net_torn", true, true];

    // 7) LATE JIP CLIENT JOINS RIGHT IN THE MIDDLE OF THE 36-DRONE BATTLE!
    private _jipPeer = if (_hasSquad4) then {"p5"} else {"p3"};
    [_jipPeer] call skd_fnc_join;
    [_jipPeer, AGLToASL [4590, 4555, 0], 0] call skd_fnc_place;

    // Soak remaining battle time (~10s post-JIP -> total ~22s of full combined-arms warfare!)
    private _tEnd = diag_tickTime + 10.0;
    ["server", { diag_tickTime >= (_this select 0) }, "36-drone Dual-HC battle soak finished", 16, [_tEnd]] call skd_fnc_waitUntil;

    // Diagnostic snapshot on Late JIP client before assertion
    private _jipSnap = [_jipPeer, {
        params ["_n1"];
        [
            count (missionNamespace getVariable ["mdu_jammer_staticSources", []]),
            count (missionNamespace getVariable ["mdu_laser_turretSources", []]),
            count (missionNamespace getVariable ["mdu_detector_alarmSources", []]),
            _n1 getVariable ["mdu_net_torn", false]
        ]
    }, [_net1]] call skd_fnc_on;
    ["jip_sync_snapshot", _jipSnap] call skd_fnc_evidence;

    // Verify JIP client received active battle state (jammers, HEL turrets, alarms, torn net) cleanly!
    [_jipPeer, {
        params ["_n1"];
        (count (missionNamespace getVariable ["mdu_jammer_staticSources", []]) >= 2) &&
        {(count (missionNamespace getVariable ["mdu_laser_turretSources", []]) >= 2)} &&
        {(count (missionNamespace getVariable ["mdu_detector_alarmSources", []]) >= 2)} &&
        {_n1 getVariable ["mdu_net_torn", false]}
    }, "==", true, format ["Mid-battle Late JIP %1 received all active Jammers, HEL Turrets, Alarms & Torn Net cleanly", _jipPeer], 10, [_net1]] call skd_fnc_expectOn;

    private _opDowned = { !alive _x || {_x getVariable ["mdu_jammed", false]} } count _opDrones;
    private _fpsSrv1  = round diag_fps;
    private _fpsHc1_1 = ["hc1", { round diag_fps }] call skd_fnc_on;
    private _fpsHc2_1 = if (_hasHc2) then { ["hc2", { round diag_fps }] call skd_fnc_on } else { _fpsHc1_1 };
    private _fpsJip   = [_jipPeer, { round diag_fps }] call skd_fnc_on;

    ["clan_battle_op_downed", _opDowned] call skd_fnc_evidence;
    ["clan_battle_fps_srv", [_fpsSrv0, _fpsSrv1]] call skd_fnc_evidence;
    ["clan_battle_fps_hc1", [_fpsHc1_0, _fpsHc1_1]] call skd_fnc_evidence;
    ["clan_battle_fps_hc2", [_fpsHc2_0, _fpsHc2_1]] call skd_fnc_evidence;
    ["clan_battle_fps_jip", _fpsJip] call skd_fnc_evidence;

    [_opDowned, ">=", 4, "Combined-arms air defense (2x HEL + 2x C-RAM + 2x Jammer + 12 BLUFOR swarm) downed >=4 OPFOR drones"] call skd_fnc_expect;
    [_fpsSrv1,  ">=", 10, "Dedicated Server FPS remained healthy (>=10) under 36-drone + 16-infantry Dual-HC battle"] call skd_fnc_expect;
    [_fpsHc1_1, ">=", 10, "Headless Client hc1 FPS remained healthy (>=10) under heavy OPFOR swarm offload"] call skd_fnc_expect;
    [_fpsHc2_1, ">=", 10, "Headless Client hc2 FPS remained healthy (>=10) under BLUFOR swarm + C-RAM/HEL offload"] call skd_fnc_expect;

    // Cleanup all Drone40 spawned UAVs too
    {
        if (_x getVariable ["mdu_isDrone40", false]) then {
            _spawnedVehs pushBackUnique _x;
        };
    } forEach allUnitsUAV;
    [_spawnedVehs] call (_lib get "cleanupVehicles");
    {if (!isNull _x) then {deleteVehicle _x;};} forEach _spawnedMen;
    {if (!isNull _x) then {deleteGroup _x;};} forEach _spawnedGrps;

    // Verify 0 global array leaks across ALL clients (including Late JIP!)
    ["all", {
        ((missionNamespace getVariable ["mdu_jammer_staticSources", []]) findIf {isNull _x || {!alive _x}}) < 0 &&
        {((missionNamespace getVariable ["mdu_laser_turretSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {((missionNamespace getVariable ["mdu_detector_alarmSources", []]) findIf {isNull _x || {!alive _x}}) < 0}
    }, "==", true, "Zero null/dead leaks across all 3 global MDU arrays on Server, HCs, Clients & Late JIP", 10] call skd_fnc_expectEach;
}] call skd_fnc_step;

[{
    removeBackpack player;
    removeGoggles player;
    player removeItems "MDU_DroneDetector";
    mdu_jam_active = false;
    mdu_det_powerOn = false;
    player setVariable ["mdu_jammerState", [false, 0, 0], true];
}, [], "p1"] call skd_fnc_cleanup;

[{
    removeBackpack player;
    removeGoggles player;
    player removeItems "MDU_DroneDetector";
    mdu_jam_active = false;
    mdu_det_powerOn = false;
    player setVariable ["mdu_jammerState", [false, 0, 0], true];
}, [], "p2"] call skd_fnc_cleanup;
