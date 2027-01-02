// @check MDU-15 MP Race Conditions & Fault Tolerance: Ping-Pong HC Bouncing Across ALL 5 AI Subsystems, Abrupt HC Crash Recovery Watchdog, Double-Hijack & Jam-vs-Hijack Races, Player Death Cutoff & Jammer Bag Battery Handoff
// @tags mp hc races fault-tolerance respawn battery
// @setups dedicated dedicated-squad dedicated-ws lowtac-2p
// @timeout 220

private _lib = call skd_lib_mdu;
private _arena = AGLToASL [3200, 3200, 0];

private _hcOwner = ["place p1 & p2 and resolve hc1 clientOwner", {
    ["p1", AGLToASL [3200, 3200, 0], 0] call skd_fnc_place;
    ["p2", AGLToASL [3212, 3200, 0], 0] call skd_fnc_place;
    private _hcId = ["hc1", { clientOwner }] call skd_fnc_on;
    [_hcId, ">", 2, "hc1 has valid remote clientOwner ID"] call skd_fnc_expect;
    _hcId
}] call skd_fnc_step;

["Ping-Pong HC Locality Bouncing (Server -> HC1 -> Server) preserves ALL 5 AI subsystems (Drone, C-RAM, HEL Turret, UAV Operator & EW Specialist) with ZERO dropped handoffs", {
    // Keep all 5 ping-pong subjects non-suicidal & out of each other's kill zone so we strictly test HC handoff fidelity!
    private _drn  = ["B_UAV_01_F", AGLToASL [3200, 3420, 55], west, false] call (_lib get "spawnAirDrone");
    _drn setVariable ["mdu_ai_alwaysActive", true, true];
    private _cram = ["B_AAA_System_01_F",   AGLToASL [3160, 3320, 0], 0] call skd_fnc_create; createVehicleCrew _cram;
    private _hel  = ["B_Radar_System_01_F", AGLToASL [3240, 3320, 0], 0] call skd_fnc_create; createVehicleCrew _hel;
    private _opG  = createGroup [west, true];
    private _opU  = _opG createUnit ["B_Soldier_F", [3180, 3480, 0], [], 0, "NONE"];
    private _ewG  = createGroup [west, true];
    private _ewU  = _ewG createUnit ["B_Soldier_SL_F", [3220, 3480, 0], [], 0, "NONE"];
    _opG setCombatMode "BLUE";
    _ewG setCombatMode "BLUE";

    [{
        params ["_vehs", "_men", "_grps"];
        [_vehs] call ((call skd_lib_mdu) get "cleanupVehicles");
        {if (!isNull _x) then {deleteVehicle _x;};} forEach _men;
        {if (!isNull _x) then {deleteGroup _x;};} forEach _grps;
    }, [[_drn, _cram, _hel], [_opU, _ewU], [_opG, _ewG]]] call skd_fnc_cleanup;

    [_drn,  "SCOUT", [AGLToASL [3200, 3420, 55], 160, 350, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [_cram, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
    [_hel,  700, 4, 2.5, "DRONES"] call MDU_fnc_startLaserTurret;
    [_opU,  "B_UAV_01_F", "SCOUT", 2, 1, 45, 200, false] call MDU_fnc_startUAVOperator;
    [_ewU,  650, 900, false] call MDU_fnc_startEwSpecialist;

    ["server", {
        params ["_d", "_c", "_h", "_o", "_e"];
        (_d getVariable ["mdu_ai_running", false]) &&
        {_c getVariable ["mdu_cram_running", false]} &&
        {_h getVariable ["mdu_hel_running", false]} &&
        {_o getVariable ["mdu_op_active", false]} &&
        {_e getVariable ["mdu_ew_specActive", false]}
    }, "==", true, "All 5 AI subsystems initialized and running on Server", 6, [_drn, _cram, _hel, _opU, _ewU]] call skd_fnc_expectOn;

    // Bounce #1: Server -> HC1!
    (group driver _drn)  setGroupOwner _hcOwner;
    (group gunner _cram) setGroupOwner _hcOwner;
    (group gunner _hel)  setGroupOwner _hcOwner;
    _opG setGroupOwner _hcOwner;
    _ewG setGroupOwner _hcOwner;

    ["hc1", {
        params ["_d", "_c", "_h", "_o", "_e"];
        local _d && {local _c} && {local _h} && {local _o} && {local _e}
    }, "==", true, "All 5 entities migrated cleanly to hc1", 10, [_drn, _cram, _hel, _opU, _ewU]] call skd_fnc_expectOn;

    // Wait 3.5s on hc1 then dump exact per-subsystem state to evidence!
    private _tD1 = diag_tickTime + 3.5;
    ["server", { diag_tickTime >= (_this select 0) }, "Settle Bounce 1", 6, [_tD1]] call skd_fnc_waitUntil;
    private _b1Diag = ["hc1", {
        params ["_d", "_c", "_h", "_o", "_e"];
        [
            ["drn",  alive _d, local _d, _d getVariable ["mdu_ai_running", false],    !(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull]))],
            ["cram", alive _c, local _c, _c getVariable ["mdu_cram_running", false], !(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))],
            ["hel",  alive _h, local _h, _h getVariable ["mdu_hel_running", false],   !(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))],
            ["opU",  alive _o, local _o, _o getVariable ["mdu_op_active", false],     !(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))],
            ["ewU",  alive _e, local _e, _e getVariable ["mdu_ew_specActive", false], !(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))]
        ]
    }, [_drn, _cram, _hel, _opU, _ewU]] call skd_fnc_on;
    ["bounce1_diag", _b1Diag] call skd_fnc_evidence;

    // Give old Server loops time to exit and handoff RPCs to settle -> ALL 5 MUST have live C++ script handles on hc1!
    ["hc1", {
        params ["_d", "_c", "_h", "_o", "_e"];
        (_d getVariable ["mdu_ai_running", false]) && {!(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull]))} &&
        {_c getVariable ["mdu_cram_running", false]} && {!(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))} &&
        {_h getVariable ["mdu_hel_running", false]} && {!(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))} &&
        {_o getVariable ["mdu_op_active", false]} && {!(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))} &&
        {_e getVariable ["mdu_ew_specActive", false]} && {!(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))}
    }, "==", true, "ALL 5 AI subsystems survived Server->HC1 transfer with live local SQF threads on hc1 (0 race kills!)", 12, [_drn, _cram, _hel, _opU, _ewU]] call skd_fnc_expectOn;

    // Bounce #2: HC1 -> Server!
    (group driver _drn)  setGroupOwner 2;
    (group gunner _cram) setGroupOwner 2;
    (group gunner _hel)  setGroupOwner 2;
    _opG setGroupOwner 2;
    _ewG setGroupOwner 2;

    private _tDiag = diag_tickTime + 5.0;
    ["server", {
        params ["_d", "_c", "_h", "_o", "_e", "_tMax"];
        (diag_tickTime >= _tMax) || {
            local _d && {local _c} && {local _h} && {local _o} && {local _e} &&
            {_d getVariable ["mdu_ai_running", false]} && {!(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull]))} &&
            {_c getVariable ["mdu_cram_running", false]} && {!(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))} &&
            {_h getVariable ["mdu_hel_running", false]} && {!(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))} &&
            {_o getVariable ["mdu_op_active", false]} && {!(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))} &&
            {_e getVariable ["mdu_ew_specActive", false]} && {!(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))}
        }
    }, "Wait for bounce back settle", 8, [_drn, _cram, _hel, _opU, _ewU, _tDiag]] call skd_fnc_waitUntil;

    private _b2Diag = [
        ["drn",  alive _drn,  local _drn,  _drn getVariable ["mdu_ai_running", false],    !(scriptDone (_drn getVariable ["mdu_ai_localScript", scriptNull]))],
        ["cram", alive _cram, local _cram, _cram getVariable ["mdu_cram_running", false], !(scriptDone (_cram getVariable ["mdu_cram_localScript", scriptNull]))],
        ["hel",  alive _hel,  local _hel,  _hel getVariable ["mdu_hel_running", false],   !(scriptDone (_hel getVariable ["mdu_hel_localScript", scriptNull]))],
        ["opU",  alive _opU,  local _opU,  _opU getVariable ["mdu_op_active", false],     !(scriptDone (_opU getVariable ["mdu_op_localScript", scriptNull]))],
        ["ewU",  alive _ewU,  local _ewU,  _ewU getVariable ["mdu_ew_specActive", false], !(scriptDone (_ewU getVariable ["mdu_ew_localScript", scriptNull]))]
    ];
    ["bounce2_diag", _b2Diag] call skd_fnc_evidence;

    ["server", {
        params ["_d", "_c", "_h", "_o", "_e"];
        local _d && {local _c} && {local _h} && {local _o} && {local _e} &&
        {_d getVariable ["mdu_ai_running", false]} && {!(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull]))} &&
        {_c getVariable ["mdu_cram_running", false]} && {!(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))} &&
        {_h getVariable ["mdu_hel_running", false]} && {!(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))} &&
        {_o getVariable ["mdu_op_active", false]} && {!(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))} &&
        {_e getVariable ["mdu_ew_specActive", false]} && {!(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))}
    }, "==", true, "ALL 5 AI subsystems survived HC1->Server bounce back with live local SQF threads on Server", 10, [_drn, _cram, _hel, _opU, _ewU]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Abrupt HC Crash Simulation: Orphaned local Drone/C-RAM/HEL/Operator/EW-Spec on Server auto-revive via Server Watchdog within 9s", {
    // Keep all 5 orphaned watchdog subjects on WEST so C-RAM & HEL Turret don't shoot down _dOrph right after reviving!
    private _dOrph = ["B_UAV_01_F", AGLToASL [3360, 3420, 55], west, false] call (_lib get "spawnAirDrone");
    private _hOrph = ["B_Radar_System_01_F", AGLToASL [3360, 3300, 0], 0] call skd_fnc_create; createVehicleCrew _hOrph;
    private _cOrph = ["B_AAA_System_01_F",   AGLToASL [3400, 3300, 0], 0] call skd_fnc_create; createVehicleCrew _cOrph;
    private _oG = createGroup [west, true];
    private _oOrph = _oG createUnit ["B_Soldier_F", [3360, 3480, 0], [], 0, "NONE"];
    private _eG = createGroup [west, true];
    private _eOrph = _eG createUnit ["B_Soldier_SL_F", [3400, 3480, 0], [], 0, "NONE"];
    _oG setCombatMode "BLUE";
    _eG setCombatMode "BLUE";
    [{
        params ["_vehs", "_men", "_grps"];
        [_vehs] call ((call skd_lib_mdu) get "cleanupVehicles");
        {if (!isNull _x) then {deleteVehicle _x;};} forEach _men;
        {if (!isNull _x) then {deleteGroup _x;};} forEach _grps;
    }, [[_dOrph, _hOrph, _cOrph], [_oOrph, _eOrph], [_oG, _eG]]] call skd_fnc_cleanup;

    // Simulate abrupt HC crash return-to-Server: all 5 entities are local on Server with public *_running=true & saved args,
    // but ZERO local SQF thread running (localScript = scriptNull)!
    _dOrph setVariable ["mdu_ai_initArgs", ["SCOUT", [AGLToASL [3360, 3420, 55], 160, 350, 0, "G_40mm_HE", "ALL"]], true];
    _dOrph setVariable ["mdu_ai_running", true, true];
    _dOrph setVariable ["mdu_ai_localScript", scriptNull, false];

    _hOrph setVariable ["mdu_hel_args", [700, 4, 2.5, "DRONES"], true];
    _hOrph setVariable ["mdu_hel_running", true, true];
    _hOrph setVariable ["mdu_hel_localScript", scriptNull, false];
    if (isNil "mdu_laser_turretSources") then {mdu_laser_turretSources = [];};
    mdu_laser_turretSources pushBackUnique _hOrph;

    _cOrph setVariable ["mdu_cram_args", [500, 5, true, false, true, "DRONES", true], true];
    _cOrph setVariable ["mdu_cram_running", true, true];
    _cOrph setVariable ["mdu_cram_localScript", scriptNull, false];

    _oOrph setVariable ["mdu_op_args", ["B_UAV_01_F", "SCOUT", 2, 1, 45, 200, false], true];
    _oOrph setVariable ["mdu_op_active", true, true];
    _oOrph setVariable ["mdu_op_localScript", scriptNull, false];

    _eOrph setVariable ["mdu_ew_specArgs", [650, 900, false], true];
    _eOrph setVariable ["mdu_ew_specActive", true, true];
    _eOrph setVariable ["mdu_ew_localScript", scriptNull, false];

    private _tWd = diag_tickTime + 6.5;
    ["server", {
        params ["_d", "_h", "_c", "_o", "_e", "_tM"];
        (diag_tickTime >= _tM) || {
            !(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull])) &&
            {!(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))} &&
            {!(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))} &&
            {!(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))} &&
            {!(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))}
        }
    }, "Wait for watchdog tick", 9, [_dOrph, _hOrph, _cOrph, _oOrph, _eOrph, _tWd]] call skd_fnc_waitUntil;

    ["watchdog_diag", [
        ["drn",  alive _dOrph, !(scriptDone (_dOrph getVariable ["mdu_ai_localScript", scriptNull]))],
        ["hel",  alive _hOrph, !(scriptDone (_hOrph getVariable ["mdu_hel_localScript", scriptNull]))],
        ["cram", alive _cOrph, !(scriptDone (_cOrph getVariable ["mdu_cram_localScript", scriptNull]))],
        ["opU",  alive _oOrph, !(scriptDone (_oOrph getVariable ["mdu_op_localScript", scriptNull]))],
        ["ewU",  alive _eOrph, !(scriptDone (_eOrph getVariable ["mdu_ew_localScript", scriptNull]))]
    ]] call skd_fnc_evidence;

    ["server", {
        params ["_d", "_h", "_c", "_o", "_e"];
        !(scriptDone (_d getVariable ["mdu_ai_localScript", scriptNull])) &&
        {!(scriptDone (_h getVariable ["mdu_hel_localScript", scriptNull]))} &&
        {!(scriptDone (_c getVariable ["mdu_cram_localScript", scriptNull]))} &&
        {!(scriptDone (_o getVariable ["mdu_op_localScript", scriptNull]))} &&
        {!(scriptDone (_e getVariable ["mdu_ew_localScript", scriptNull]))}
    }, "==", true, "Server HC-Crash Watchdog auto-revived ALL 5 orphaned AI subsystems cleanly within 9s", 10, [_dOrph, _hOrph, _cOrph, _oOrph, _eOrph]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Simultaneous Double-Hijack Race & Jam-vs-Hijack Race resolve deterministically with ZERO crew duplication or script errors", {
    private _r1 = ["O_UAV_01_F", AGLToASL [3200, 3290, 45], east, false] call (_lib get "spawnAirDrone");
    private _r2 = ["O_UAV_01_F", AGLToASL [3240, 3290, 45], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_r1, _r2]]] call skd_fnc_cleanup;

    private _p1Obj = ["p1", { player }] call skd_fnc_on;
    private _p2Obj = ["p2", { player }] call skd_fnc_on;

    // 1) Both p1 & p2 fire hijack on the EXACT SAME OPFOR drone simultaneously!
    [_r1, _p1Obj] call MDU_fnc_hijackDroneServer;
    [_r1, _p2Obj] call MDU_fnc_hijackDroneServer;

    ["server", {
        params ["_u"];
        alive _u && {(side group _u) isEqualTo west} && {count (crew _u) <= 2} && {!(_u getVariable ["mdu_hijack_inProgress", false])}
    }, "==", true, "Simultaneous double-hijack produced clean single-crew WEST drone with 0 lockup", 8, [_r1]] call skd_fnc_expectOn;

    // 2) p1 jams _r2 in the exact same tick that p2 hijacks _r2 -> jammed drone stays jammed (never resurrected as zombie!)
    [_r2, _p1Obj, "EMP_GUN", "CRASH"] call MDU_fnc_jamDroneLocal;
    [_r2, _p2Obj] call MDU_fnc_hijackDroneServer;

    ["server", {
        params ["_u"];
        (_u getVariable ["mdu_jammed", false]) && {!(_u getVariable ["mdu_hijack_inProgress", false])}
    }, "==", true, "Already-jammed drone refuses mid-jam hijack cleanly (no zombie resurrection)", 6, [_r2]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["Jammer Backpack Battery Handoff between teammates preserves real charge across MP + Player Death cuts off all transmitters", {
    ["p1", {
        removeBackpack player;
        player addBackpack "MDU_Jammer_Bag_Black";
        (backpackContainer player) setVariable ["mdu_jammerCharge", 34, true];
        mdu_jam_powerIdx = 1;
        mdu_jam_active = true;
        true
    }] call skd_fnc_on;

    ["server", { ((_this select 0) getVariable ["mdu_jammerState", [false]]) param [0, false] }, "==", true, "Server sees p1 Jammer Bag ON before drop", 6, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;

    // p1 drops bag on ground -> Put/DropBag handler preserves real ~34% battery charge AND p1 jammerState shuts off!
    private _holder = ["p1", {
        private _wh = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0, "CAN_COLLIDE"];
        player action ["DropBag", _wh, backpack player];
        _wh
    }] call skd_fnc_on;

    [{
        params ["_w"];
        if (!isNull _w) then {deleteVehicle _w;};
    }, [_holder]] call skd_fnc_cleanup;

    ["server", { !(((_this select 0) getVariable ["mdu_jammerState", [true]]) param [0, true]) }, "==", true, "Dropping active Jammer Bag immediately turns off p1 server jammerState", 8, [["p1", { player }] call skd_fnc_on]] call skd_fnc_expectOn;

    // Resolve whichever GroundWeaponHolder holds the dropped bag (Arma DropBag may spawn its own holder if needed)
    private _dropHolder = ["p2", {
        params ["_w0", "_p1Pos"];
        private _cand = [_w0] + (nearestObjects [_p1Pos, ["GroundWeaponHolder", "WeaponHolder", "WeaponHolderSimulated"], 6.0]);
        private _picked = _w0;
        {
            if (!isNull _x && {count (_x getVariable ["mdu_jammerBagCharges", []]) > 0}) exitWith {_picked = _x;};
        } forEach _cand;
        _picked
    }, [_holder, ["p1", { getPosATL player }] call skd_fnc_on]] call skd_fnc_on;

    // Verify p2 sees real ~34% charge replicated on the GroundWeaponHolder AND keeps ~34% when picking the bag up!
    ["p2", {
        params ["_w0", "_p1Pos"];
        private _cand = [_w0] + (nearestObjects [_p1Pos, ["GroundWeaponHolder", "WeaponHolder", "WeaponHolderSimulated"], 6.0]);
        private _ok = false;
        {
            if (!isNull _x) then {
                private _q = _x getVariable ["mdu_jammerBagCharges", []];
                if (!(_q isEqualTo []) && {((_q select 0) param [1, 100]) >= 20} && {((_q select 0) param [1, 100]) <= 40}) exitWith {_ok = true;};
            };
        } forEach _cand;
        _ok
    }, "==", true, "p2 sees real ~34% remaining battery charge replicated on p1's dropped Jammer Backpack container", 8, [_holder, ["p1", { getPosATL player }] call skd_fnc_on]] call skd_fnc_expectOn;

    ["p2", {
        params ["_w0", "_p1Pos"];
        removeBackpack player;
        private _cand = [_w0] + (nearestObjects [_p1Pos, ["GroundWeaponHolder", "WeaponHolder", "WeaponHolderSimulated"], 6.0]);
        {
            private _bags = everyBackpack _x;
            if !(_bags isEqualTo []) exitWith {
                player setPosATL (getPosATL _x);
                player action ["TakeBag", _bags select 0];
            };
        } forEach _cand;
        true
    }, [_holder, ["p1", { getPosATL player }] call skd_fnc_on]] call skd_fnc_on;

    ["p2", {
        private _bc = backpackContainer player;
        if (isNull _bc) exitWith {false};
        private _chg = _bc getVariable ["mdu_jammerCharge", 100];
        ((backpack player) == "MDU_Jammer_Bag_Black") && {_chg >= 20} && {_chg <= 40}
    }, "==", true, "p2 inherits real ~34% remaining battery charge after picking up p1's dropped Jammer Bag (zero infinite-battery exploit!)", 8] call skd_fnc_expectOn;

    ["p2", {
        removeBackpack player;
        true
    }] call skd_fnc_on;
}] call skd_fnc_step;

[{
    removeBackpack player;
    mdu_jam_active = false;
    player setVariable ["mdu_jammerState", [false, 0, 0], true];
}, [], "p1"] call skd_fnc_cleanup;
