#!/usr/bin/env python3
"""
Maxwa's Drone Utilities (MDU) - Live 3D Arma 3 AI Combat & Stress Benchmark.

Spawns real combat scenarios for ALL 7 AI playstyles + AI UAV Operator + 20-drone FPS stress
on headless `arma3server_x64.exe` (`MP_ZGM_m13.VR`) inside isolated `tests/_server_tmp/`,
measuring real grenade drops, FPV intercept kills, Stalker orbit/commit behavior,
Skirmish gun-drone bursts, Interceptor air-to-air kills, Scout relay -> Operator launch,
UGV RCWS engagement, and server FPS under 20 active AI drones!
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build

ARMA3_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Arma 3")
SERVER_EXE = ARMA3_DIR / "arma3server_x64.exe"
CBA_DIR = ARMA3_DIR / "!LT_MODS" / "!LT_Modset_Core" / "@LT_CBA_A3"
TMP_DIR = ROOT / "tests" / "_server_tmp"

BENCH_CONFIG_CPP = r"""
class CfgPatches {
    class mdu_aibench {
        name = "MDU Live AI Combat Benchmark";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {"cba_xeh", "mdu_core", "mdu_ai", "mdu_jammer"};
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_aibench {
        init = "if (isServer) then {call compile preprocessFileLineNumbers '\mdu_aibench\runBench.sqf';};";
    };
};
"""

RUN_BENCH_SQF = r"""
if (!isServer) exitWith {};
if (missionNamespace getVariable ["mdu_bench_started", false]) exitWith {};
mdu_bench_started = true;

[] spawn {
    waitUntil {time > 0.5};
    sleep 1.0;

    // Enable active 20Hz steering physics on headless server with 0 human players
    mdu_ai_lodDistance = 0;
    mdu_ai_dropperCooldown = 4;

    private _log = {
        params ["_tag", "_msg"];
        diag_log format ["[MDU_BENCH] %1 | %2", _tag, _msg];
    };

    private _cleanup = {
        params ["_objs"];
        {
            if (!isNull _x) then {
                {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _x);
                deleteVehicle _x;
            };
        } forEach _objs;
    };

    ["START", format ["world=%1 fpsBase=%2", worldName, round diag_fps]] call _log;

    // =========================================================================
    // 1. DROPPER BENCHMARK (Real grenade drop accuracy & lethality on infantry!)
    // =========================================================================
    private _b1Grp = createGroup [west, true];
    private _t1a = _b1Grp createUnit ["B_Soldier_F", [1500, 1500, 0], [], 0, "NONE"];
    private _t1b = _b1Grp createUnit ["B_Soldier_F", [1503, 1501, 0], [], 0, "NONE"];
    private _t1c = _b1Grp createUnit ["B_Soldier_F", [1497, 1499, 0], [], 0, "NONE"];
    {_x disableAI "MOVE"; _x disableAI "AUTOTARGET"; _x disableAI "TARGET";} forEach [_t1a, _t1b, _t1c];

    private _dropper = createVehicle ["O_UAV_01_F", [1500, 1590, 46], [], 0, "FLY"];
    createVehicleCrew _dropper;
    _dropper setPosATL [1500, 1590, 46];
    _dropper engineOn true;
    [_dropper, "DROPPER", [AGLToASL [1500, 1500, 0], 120, 350, 3, "G_40mm_HE", "INFANTRY"]] call MDU_fnc_startDroneAI;

    private _dropSeen = 0;
    private _minHorizDrop = 999;
    private _maxAltDrop = 0;
    private _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 20 && {alive _dropper}} do {
        private _hErr = _dropper distance2D _t1a;
        if (_hErr < _minHorizDrop) then {_minHorizDrop = _hErr;};
        private _alt = (getPosATL _dropper) select 2;
        if (_alt > _maxAltDrop) then {_maxAltDrop = _alt;};
        private _nades = (getPosATL _t1a) nearObjects ["G_40mm_HE", 80];
        if (count _nades > 0) then {_dropSeen = _dropSeen + 1;};
        sleep 0.25;
    };
    private _dmg1 = [damage _t1a, damage _t1b, damage _t1c];
    private _dead1 = {!alive _x} count [_t1a, _t1b, _t1c];
    ["B01_DROPPER", format ["minHorizErr=%1m maxAlt=%2m nadeTicks=%3 dead=%4/3 dmgs=%5", round _minHorizDrop, round _maxAltDrop, _dropSeen, _dead1, _dmg1 apply {round (_x * 100)}]] call _log;
    [[_dropper, _t1a, _t1b, _t1c]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 2. BLITZ FPV BENCHMARK (High-speed direct dive on moving target!)
    // =========================================================================
    private _b2Grp = createGroup [west, true];
    private _t2 = _b2Grp createUnit ["B_Soldier_F", [2000, 1500, 0], [], 0, "NONE"];
    _t2 disableAI "AUTOTARGET"; _t2 disableAI "TARGET";
    _b2Grp addWaypoint [[2080, 1500, 0], 0];

    private _blitz = createVehicle ["O_UAV_01_F", [2000, 1650, 40], [], 0, "FLY"];
    createVehicleCrew _blitz;
    _blitz setPosATL [2000, 1650, 40];
    _blitz engineOn true;
    [_blitz, "BLITZ", [AGLToASL [2000, 1500, 0], 160, 350, 1, "G_40mm_HE", "INFANTRY"]] call MDU_fnc_startDroneAI;

    private _maxSpd2 = 0;
    private _minDist2 = 999;
    private _hitTime2 = -1;
    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 16 && {alive _blitz} && {alive _t2}} do {
        private _spd = vectorMagnitude (velocity _blitz);
        if (_spd > _maxSpd2) then {_maxSpd2 = _spd;};
        private _d = _blitz distance _t2;
        if (_d < _minDist2) then {_minDist2 = _d;};
        sleep 0.15;
    };
    if (!alive _t2 || {!alive _blitz}) then {_hitTime2 = diag_tickTime - _t0;};
    ["B02_BLITZ", format ["targetDead=%1 droneDetonated=%2 hitTime=%3s maxSpd=%4m/s minDist=%5m targetDmg=%6%%", !alive _t2, !alive _blitz, (round (_hitTime2 * 10)) / 10, round _maxSpd2, round _minDist2, round ((damage _t2) * 100)]] call _log;
    [[_blitz, _t2]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 3. STALKER BENCHMARK (Harassing low orbit + feints before commit!)
    // =========================================================================
    private _b3Grp = createGroup [west, true];
    private _t3 = _b3Grp createUnit ["B_Soldier_F", [2500, 1500, 0], [], 0, "NONE"];
    _t3 disableAI "MOVE"; _t3 disableAI "AUTOTARGET"; _t3 disableAI "TARGET";

    private _stalk = createVehicle ["O_UAV_01_F", [2500, 1610, 35], [], 0, "FLY"];
    createVehicleCrew _stalk;
    _stalk setPosATL [2500, 1610, 35];
    _stalk engineOn true;
    [_stalk, "STALKER", [AGLToASL [2500, 1500, 0], 140, 350, 1, "G_40mm_HE", "INFANTRY"]] call MDU_fnc_startDroneAI;

    private _orbitSamples = 0;
    private _minDist3 = 999;
    private _hitTime3 = -1;
    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 25 && {alive _stalk} && {alive _t3}} do {
        private _d = _stalk distance2D _t3;
        if (_d < _minDist3) then {_minDist3 = _d;};
        if (_d >= 12 && {_d <= 48}) then {_orbitSamples = _orbitSamples + 1;};
        sleep 0.25;
    };
    if (!alive _t3 || {!alive _stalk}) then {_hitTime3 = diag_tickTime - _t0;};
    ["B03_STALKER", format ["targetDead=%1 hitTime=%2s orbitTicks=%3 minDist=%4m targetDmg=%5%%", !alive _t3, (round (_hitTime3 * 10)) / 10, _orbitSamples, round _minDist3, round ((damage _t3) * 100)]] call _log;
    [[_stalk, _t3]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 4. SKIRMISH ARMED GUN-DRONE BENCHMARK (Apex MQ-12 Falcon B_T_UAV_03_dynamicLoadout_F with OPFOR AI crew!)
    // =========================================================================
    private _b4Grp = createGroup [west, true];
    private _t4a = _b4Grp createUnit ["B_Soldier_F", [3000, 1500, 0], [], 0, "NONE"];
    private _t4b = _b4Grp createUnit ["B_Soldier_F", [3004, 1502, 0], [], 0, "NONE"];
    {_x disableAI "MOVE"; _x disableAI "AUTOTARGET"; _x disableAI "TARGET";} forEach [_t4a, _t4b];

    private _skirm = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [3000, 1640, 45], [], 0, "FLY"];
    private _skGrp = createGroup [east, true];
    private _skDrv = _skGrp createUnit ["O_UAV_AI", [0,0,0], [], 0, "NONE"];
    private _skGun = _skGrp createUnit ["O_UAV_AI", [0,0,0], [], 0, "NONE"];
    _skDrv moveInDriver _skirm;
    _skGun moveInGunner _skirm;
    _skirm setPosATL [3000, 1640, 45];
    _skirm engineOn true;
    _skirm setVariable ["mdu_bench_shots", 0];
    _skirm addEventHandler ["Fired", {
        params ["_veh"];
        _veh setVariable ["mdu_bench_shots", (_veh getVariable ["mdu_bench_shots", 0]) + 1];
    }];
    [_skirm, "SKIRMISH", [AGLToASL [3000, 1500, 0], 180, 400, 1, "G_40mm_HE", "INFANTRY"]] call MDU_fnc_startDroneAI;

    private _dists4 = [];
    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 18 && {alive _skirm}} do {
        _dists4 pushBack (round (_skirm distance2D _t4a));
        sleep 0.5;
    };
    private _shots4 = _skirm getVariable ["mdu_bench_shots", 0];
    private _dead4 = {!alive _x} count [_t4a, _t4b];
    ["B04_SKIRMISH", format ["shotsFired=%1 dead=%2/2 dmgs=[%3,%4] distSample=%5..%6m", _shots4, _dead4, round ((damage _t4a)*100), round ((damage _t4b)*100), selectMin _dists4, selectMax _dists4]] call _log;
    [[_skirm, _t4a, _t4b]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 5. INTERCEPTOR AIR-TO-AIR DOGFIGHT BENCHMARK (FPV Interceptor vs Moving BLUFOR UAV!)
    // =========================================================================
    private _bluFlyer = createVehicle ["B_UAV_01_F", [3500, 1500, 85], [], 0, "FLY"];
    createVehicleCrew _bluFlyer;
    _bluFlyer setPosATL [3500, 1500, 85];
    _bluFlyer engineOn true;
    // Give target drone active Scout orbit so it moves realistically at ~12 m/s!
    [_bluFlyer, "SCOUT", [AGLToASL [3500, 1500, 0], 140, 300, 1, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    private _inter = createVehicle ["O_UAV_01_F", [3500, 1690, 95], [], 0, "FLY"];
    createVehicleCrew _inter;
    _inter setPosATL [3500, 1690, 95];
    _inter engineOn true;
    [_inter, "INTERCEPTOR", [AGLToASL [3500, 1500, 0], 220, 400, 1, "G_40mm_HE", "DRONES"]] call MDU_fnc_startDroneAI;

    private _minDist5 = 999;
    private _hitTime5 = -1;
    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 20 && {alive _inter} && {alive _bluFlyer}} do {
        private _d = _inter distance _bluFlyer;
        if (_d < _minDist5) then {_minDist5 = _d;};
        sleep 0.12;
    };
    if (!alive _bluFlyer || {!alive _inter}) then {_hitTime5 = diag_tickTime - _t0;};
    ["B05_INTERCEPTOR_FPV", format ["targetDroneKilled=%1 interDetonated=%2 hitTime=%3s minDist=%4m targetDmg=%5%%", !alive _bluFlyer, !alive _inter, (round (_hitTime5 * 10)) / 10, round _minDist5, round ((damage _bluFlyer)*100)]] call _log;
    [[_inter, _bluFlyer]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 6. SCOUT RELAY + AI UAV OPERATOR BENCHMARK
    // =========================================================================
    private _b6Grp = createGroup [west, true];
    private _t6 = _b6Grp createUnit ["B_Soldier_F", [4000, 1500, 0], [], 0, "NONE"];
    _t6 disableAI "MOVE"; _t6 disableAI "AUTOTARGET"; _t6 disableAI "TARGET";

    private _opGrp = createGroup [east, true];
    private _opUnit = _opGrp createUnit ["O_Soldier_F", [4000, 1950, 0], [], 0, "NONE"];
    [_opUnit, "O_UAV_01_F", "BLITZ", 2, 1, 15, 200, true] call MDU_fnc_startUAVOperator; // actRange 200m < 450m -> MUST rely on Scout relay!

    private _scout = createVehicle ["O_UAV_01_F", [4000, 1650, 100], [], 0, "FLY"];
    createVehicleCrew _scout;
    _scout setPosATL [4000, 1650, 100];
    _scout engineOn true;
    [_scout, "SCOUT", [AGLToASL [4000, 1500, 0], 160, 400, 1, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    private _beforeOpUavs = +allUnitsUAV;
    private _relayedOk = false;
    private _launchedCnt = 0;
    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 12} do {
        private _rel = _opUnit getVariable ["mdu_op_relayedTarget", [objNull, -999]];
        if (!isNull (_rel select 0)) then {_relayedOk = true;};
        private _newD = (allUnitsUAV - _beforeOpUavs) select {alive _x};
        if (count _newD > _launchedCnt) then {_launchedCnt = count _newD;};
        sleep 0.5;
    };
    private _spawnedByOp = (allUnitsUAV - _beforeOpUavs);
    ["B06_SCOUT_AND_OPERATOR", format ["scoutAlt=%1m relayedToOp=%2 opLaunchedDrones=%3", round ((getPosATL _scout) select 2), _relayedOk, _launchedCnt]] call _log;
    [[_scout, _opUnit, _t6] + _spawnedByOp] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 7. UGV HUNTER (Armed O_UGV_01_rcws_F) BENCHMARK
    // =========================================================================
    private _b7Grp = createGroup [west, true];
    private _t7 = _b7Grp createUnit ["B_Soldier_F", [4500, 1500, 0], [], 0, "NONE"];
    _t7 disableAI "MOVE"; _t7 disableAI "AUTOTARGET"; _t7 disableAI "TARGET";

    private _ugv = createVehicle ["O_UGV_01_rcws_F", [4500, 1630, 0], [], 0, "NONE"];
    createVehicleCrew _ugv;
    _ugv setVariable ["mdu_bench_shots", 0];
    _ugv addEventHandler ["Fired", {
        params ["_veh"];
        _veh setVariable ["mdu_bench_shots", (_veh getVariable ["mdu_bench_shots", 0]) + 1];
    }];
    [_ugv, "UGV_HUNTER", [AGLToASL [4500, 1500, 0], 140, 320, 1, "G_40mm_HE", "INFANTRY"]] call MDU_fnc_startDroneAI;

    _t0 = diag_tickTime;
    while {(diag_tickTime - _t0) < 15 && {alive _ugv} && {alive _t7}} do {
        sleep 0.5;
    };
    ["B07_UGV_HUNTER", format ["shotsFired=%1 targetDead=%2 endDist=%3m", _ugv getVariable ["mdu_bench_shots", 0], !alive _t7, round (_ugv distance2D _t7)]] call _log;
    [[_ugv, _t7]] call _cleanup;
    sleep 0.5;

    // =========================================================================
    // 8. 20-DRONE HEAVY SERVER STRESS TEST (All 20 actively steering at once!)
    // =========================================================================
    private _stressDrones = [];
    private _fpsBeforeStress = diag_fps;
    for "_i" from 0 to 19 do {
        private _ang = _i * 18;
        private _p = [5000 + (sin _ang) * 180, 1500 + (cos _ang) * 180, 45 + ((_i mod 4) * 15)];
        private _d = createVehicle ["O_UAV_01_F", _p, [], 0, "FLY"];
        createVehicleCrew _d;
        _d setPosATL _p;
        _d engineOn true;
        private _st = ["BLITZ", "STALKER", "DROPPER", "SCOUT", "INTERCEPTOR"] select (_i mod 5);
        [_d, _st, [AGLToASL [5000, 1500, 0], 200, 350, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _stressDrones pushBack _d;
    };
    private _fpsMin = 999;
    private _fpsSamples = [];
    for "_k" from 1 to 16 do {
        sleep 0.5;
        private _f = diag_fps;
        _fpsSamples pushBack (round _f);
        if (_f < _fpsMin) then {_fpsMin = _f;};
    };
    private _fpsAvg = 0;
    {_fpsAvg = _fpsAvg + _x;} forEach _fpsSamples;
    _fpsAvg = round (_fpsAvg / (count _fpsSamples));
    ["B08_STRESS_20_DRONES", format ["fpsBefore=%1 fpsAvg20=%2 fpsMin20=%3 activeGroups=%4", round _fpsBeforeStress, _fpsAvg, round _fpsMin, count allGroups]] call _log;
    [_stressDrones] call _cleanup;

    diag_log "[MDU_BENCH] ALL_DONE";
};
"""


def build_bench_addon() -> Path:
    if TMP_DIR.exists():
        shutil.rmtree(TMP_DIR, ignore_errors=True)
    TMP_DIR.mkdir(parents=True, exist_ok=True)

    src_b = TMP_DIR / "bench_src"
    src_b.mkdir(parents=True, exist_ok=True)
    (src_b / "$PBOPREFIX$").write_text("mdu_aibench\n", encoding="utf-8")
    (src_b / "config.cpp").write_text(BENCH_CONFIG_CPP.strip() + "\n", encoding="utf-8")
    (src_b / "runBench.sqf").write_text(RUN_BENCH_SQF.strip() + "\n", encoding="utf-8")

    mod_dir = TMP_DIR / "@MDU_AIBench"
    addons_dir = mod_dir / "addons"
    addons_dir.mkdir(parents=True, exist_ok=True)
    build.pack_pbo(src_b, addons_dir / "mdu_aibench.pbo")
    return mod_dir


def main() -> int:
    print("=== MDU Live 3D Arma 3 AI Combat & Stress Benchmark ===")
    bench_mod = build_bench_addon()
    prof_dir = TMP_DIR / "profile"
    prof_dir.mkdir(parents=True, exist_ok=True)

    server_cfg = TMP_DIR / "server.cfg"
    server_cfg.write_text(
        'hostname = "MDU AI Benchmark";\n'
        'maxPlayers = 2;\n'
        'persistent = 1;\n'
        'verifySignatures = 0;\n'
        'class Missions {\n'
        '    class MDU_Bench {\n'
        '        template = "MP_ZGM_m13.VR";\n'
        '        difficulty = "Regular";\n'
        '    };\n'
        '};\n',
        encoding="utf-8",
    )

    mod_arg = f"{CBA_DIR};{ROOT};{bench_mod}"
    cmd = [
        str(SERVER_EXE),
        "-port=2398",
        f"-config={server_cfg}",
        f"-profiles={prof_dir}",
        "-name=mdu_bench",
        f"-mod={mod_arg}",
        "-autoInit",
        "-nosound",
        "-noSplash",
    ]

    print("Launching arma3server_x64.exe on MP_ZGM_m13.VR (running all 8 live AI combat scenarios, ~120-160s)...")
    proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rpt_file: Path | None = None
    finished = False
    t0 = time.time()
    timeout_s = 210.0

    try:
        while (time.time() - t0) < timeout_s:
            rpts = sorted(prof_dir.glob("*.rpt"), key=lambda p: p.stat().st_mtime, reverse=True)
            if rpts:
                rpt_file = rpts[0]
                txt = rpt_file.read_text(encoding="utf-8", errors="ignore")
                if "[MDU_BENCH] ALL_DONE" in txt:
                    finished = True
                    break
            if proc.poll() is not None:
                break
            time.sleep(1.5)
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait(timeout=5)
        print(f"Benchmark server stopped cleanly after {time.time() - t0:.1f}s.")

    if not rpt_file or not rpt_file.exists():
        print("ERROR: No RPT generated.")
        return 1

    lines = rpt_file.read_text(encoding="utf-8", errors="ignore").splitlines()
    print("\n--- Live 3D Arma 3 AI Combat Benchmark Results ---")
    for l in lines:
        if "[MDU_BENCH]" in l:
            print(" ", l)

    errs = []
    for i, l in enumerate(lines):
        ll = l.lower()
        if "error in expression" in ll or "undefined variable" in ll:
            ctx = "\n".join(lines[max(0, i - 1):min(len(lines), i + 4)])
            if "mdu" in ctx.lower():
                errs.append(ctx)
    print(f"\nMDU SQF Errors during live AI combat: {len(errs)}")
    for e in errs:
        print(e)

    return 0 if finished and not errs else 1


if __name__ == "__main__":
    sys.exit(main())
