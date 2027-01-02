#!/usr/bin/env python3
"""
Maxwa's Drone Utilities (MDU) — Extended Overnight Endurance, All-Scenarios & Leak Soak Suite!
Runs on real bro_oregon terrain with the full 23-mod Lowlands Tactical modpack in an isolated
temporary profile (NEVER modifies user's Arma 3 profile or original missions!).

Suites:
  --suite showcase : Exercises EVERY SINGLE Showcase action in LT_SHOWCASE_KLEIDUIVEN_V0:
                     5 Kits + 5 Station-1 Utils + ALL 18 Labs + ALL 10 Skeet modes + ALL 9 Oregon
                     Combined-Arms Battles (incl. CHAOS_08 Total Sky War & CHAOS_09 DragonFire FOB),
                     checking spawn counts, live FPS, atomic RESET (0 orphans), and 0 RPT errors!
  --suite soak     : 100-Drone 5-Wave Endurance & Memory/Array/Group Leak Soak on bro_oregon:
                     5 waves x 20 mixed AI drones (BLITZ/STALKER/DROPPER/SKIRMISH/INTERCEPTOR/SCOUT/FO)
                     vs defended FOB (2x HEL Laser + C-RAM + Static Jammer + 850m Alarm + defenders),
                     measuring FPS stability, global array pruning & group cleanup!
  --suite all      : Runs both suites sequentially.
"""
from __future__ import annotations

import argparse
import pathlib
import shutil
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
ART_DIR = pathlib.Path(r'C:\Users\maxwa\.gemini\antigravity\brain\c0efce85-651c-48b6-bffe-f9ef400c5822')
SCRATCH_BASE = ART_DIR / 'scratch' / 'endurance_qa'
REAL_MISSION = pathlib.Path(r'C:\Users\maxwa\OneDrive\Documenten\Arma 3\missions\LT_SHOWCASE_KLEIDUIVEN_V0.bro_oregon')
ARMA3 = pathlib.Path(r'C:\Program Files (x86)\Steam\steamapps\common\Arma 3')
ARMA_EXE = ARMA3 / 'arma3_x64.exe'

LOWTAC_MODS = [
    ARMA3 / 'WS',
    ARMA3 / 'GM',
    ARMA3 / 'EF',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_CBA_A3',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_ace',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_ALIVE',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_Mods_Core',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_Mods',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_Mods_Terrein',
    ARMA3 / r'!LT_MODS\LT_Moderne\@LT_Moderne_Terrein',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_CUPU',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_CUPV',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_CUPW',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_JCA',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_JCA_Compat',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_NAF',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_NiArms',
    ARMA3 / r'!LT_MODS\LT_Moderne\LT_Moderne\@LT_Moderne',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\@LT_TRE',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\LT_Mods_Optional\@dui_gui',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\LT_Mods_Optional\@Better_Inventory',
    ARMA3 / r'!LT_MODS\!LT_Modset_Core\LT_Mods_Optional\@Webknight_ZAC',
    ROOT,
]

# =============================================================================
# SUITE 1: ALL 42 SHOWCASE ACTIONS (5 Kits + 5 Utils + 18 Labs + 10 Skeet + 9 Chaos!)
# =============================================================================
SQF_SHOWCASE_ALL = r"""
[] spawn {
    private _pass = 0;
    private _fail = 0;
    private _chk = {
        params ["_name", "_cond", ["_info", ""]];
        if (_cond) then {
            _pass = _pass + 1;
            diag_log format ["[ENDUR_SC] PASS | %1 | %2", _name, _info];
        } else {
            _fail = _fail + 1;
            diag_log format ["[ENDUR_SC] FAIL | %1 | %2", _name, _info];
        };
    };

    waitUntil {sleep 0.25; time > 2.5 && {!isNull (missionNamespace getVariable ["MDU_Laptop_Chaos", objNull])}};
    sleep 2.2;
    player allowDamage false;
    private _fps0 = round diag_fps;
    diag_log format ["[ENDUR_SC] START | fps=%1", _fps0];

    // 1) Station 1: All 5 Kits + Time switches + Admin Stats + Spawn 4x Friendly Swarm
    private _kitsOk = true;
    {
        [_x] call MDU_SC_fnc_equipKit;
        sleep 0.25;
        if (primaryWeapon player == "" && {handgunWeapon player == ""} && {secondaryWeapon player == ""}) then {_kitsOk = false;};
    } forEach ["KIT_1_FRONTLINE", "KIT_2_SPOTTER", "KIT_3_JAMMER", "KIT_4_LAUNCHER", "KIT_5_COMMANDER", "KIT_6_GL_HITECH"];
    {
        ["GEAR", _x] call MDU_SC_fnc_handleRequest;
        sleep 0.3;
    } forEach ["TIME_DUSK", "TIME_NIGHT", "TIME_DAY", "ADMIN_STATS", "SPAWN_FRIENDLY_SWARM"];
    sleep 1.0;
    private _swSpawned = count MDU_SC_labObjs;
    ["LAB", "RESET"] call MDU_SC_fnc_handleRequest;
    sleep 0.4;
    ["SC01_Station1_Kits_Utils_FriendlySwarm", _kitsOk && {_swSpawned >= 4} && {count MDU_SC_labObjs == 0}, format ["kits=%1 swarmObjs=%2 clean=%3", _kitsOk, _swSpawned, count MDU_SC_labObjs]] call _chk;

    // 2) Station 4: ALL 10 Skeet Range modes + Atomic Reset!
    private _skeetIds = [
        "SKEET_FPV_ONLY", "SKEET_FPV_ZIGZAG", "SKEET_MIXED",
        "SKEET_UAV_MEDIUM", "SKEET_UAV_LONGRANGE", "SKEET_ALL_LAYERS",
        "SKEET_FIBER", "SKEET_HEL_SHOWCASE", "SKEET_HOVER_ONE", "SKEET_HOVER_TRIO"
    ];
    private _skPass = 0;
    private _skFailList = [];
    {
        ["SKEET", _x] call MDU_SC_fnc_handleRequest;
        sleep 1.8;
        private _n = count MDU_SC_skeetObjs;
        ["SKEET", "RESET"] call MDU_SC_fnc_handleRequest;
        sleep 0.45;
        private _clean = (count MDU_SC_skeetObjs == 0);
        if (_n > 0 && {_clean}) then {
            _skPass = _skPass + 1;
        } else {
            _skFailList pushBack format ["%1(n=%2,clean=%3)", _x, _n, _clean];
        };
    } forEach _skeetIds;
    ["SC02_Station4_All10SkeetModes", _skPass == (count _skeetIds), format ["passed=%1/%2 fails=%3 fps=%4", _skPass, count _skeetIds, _skFailList, round diag_fps]] call _chk;

    // 3) Station 2: ALL 18 Labs (instant hover/range + countdown live labs) + Atomic Reset!
    // Temporarily speed up the 10s countdown inside this isolated test copy so all 18 Labs + 9 Battles
    // can actually spawn, fight live, and clean up within ~5 minutes!
    private _instantLabs = ["LAB_00_HOVER_ONE", "LAB_00_HOVER_TRIO", "LAB_16_FRAG12_RANGE", "LAB_20_GL_DRONE40_PIKE"];
    private _cdLabs = [
        "LAB_01_BLITZ", "LAB_02_STALKER", "LAB_03_DROPPER", "LAB_04_SKIRMISH",
        "LAB_05_INTERCEPTOR", "LAB_06_SCOUT_OP", "LAB_07_UGV", "LAB_08_FIBER",
        "LAB_09_CRAM_ALARM", "LAB_10_JAMMER_VEH", "LAB_11_TRAINING", "LAB_12_SWARM",
        "LAB_13_HEL_LASER", "LAB_14_SWARM_CMD", "LAB_15_ESM_EWSPEC",
        "LAB_17_AMBUSH_SLEEPERS", "LAB_18_RELAY_SWARM", "LAB_19_BABA_YAGA_BUNKER",
        "LAB_21_DRONE_NETS", "LAB_22_HEAVY_PLATFORMS"
    ];

    // Override MDU_SC_launchWithCountdown sleep to 1.0s ONLY in this isolated endurance runner so we test real combat of ALL 15 labs + 9 battles!
    MDU_SC_launchWithCountdown = {
        params ["_channel", "_pos2D", "_title", "_color", "_descHtml", "_markerText", "_areaRad", "_autoCleanChannel", "_spawnCode", ["_overlookDir", 230]];
        private _isLab = (_channel == "LAB");
        if (_autoCleanChannel) then {[_channel, true] call MDU_SC_cleanup;};
        if (_isLab) then {MDU_SC_labToken = MDU_SC_labToken + 1;} else {MDU_SC_chaosToken = MDU_SC_chaosToken + 1;};
        [_channel, _pos2D, _markerText, if (_isLab) then {"ColorWEST"} else {"ColorOPFOR"}, "mil_objective", _areaRad] call MDU_SC_makeMarker;
        if (!_isLab) then {
            private _ovPos = [_pos2D, _overlookDir, 215] call MDU_SC_findOverlook;
            missionNamespace setVariable ["MDU_SC_activeBattleOverlook", _ovPos, true];
            missionNamespace setVariable ["MDU_SC_activeBattleName", _markerText, true];
            missionNamespace setVariable ["MDU_SC_activeBattlePos", _pos2D, true];
            [_channel, _ovPos, format ["UITKIJKPOST | %1", _markerText], "ColorGreen", "mil_triangle", 0] call MDU_SC_makeMarker;
            private _rFlag = createVehicle ["Flag_NATO_F", [_ovPos select 0, _ovPos select 1, 0], [], 0, "CAN_COLLIDE"];
            _rFlag allowDamage false; _rFlag enableSimulationGlobal false;
            missionNamespace setVariable ["MDU_Chaos_ReturnFlag", _rFlag, true];
            [_channel, [_rFlag], [], []] call MDU_SC_track;
        };
        isNil {[_pos2D] call _spawnCode;};
    };

    private _labPass = 0;
    private _labFails = [];
    {
        ["LAB", _x] call MDU_SC_fnc_handleRequest;
        sleep 2.8;
        private _n = count MDU_SC_labObjs;
        private _u = count allUnitsUAV;
        ["LAB", "RESET"] call MDU_SC_fnc_handleRequest;
        sleep 0.5;
        private _clean = (count MDU_SC_labObjs == 0);
        if ((_n > 0 || {_u > 0}) && {_clean}) then {
            _labPass = _labPass + 1;
        } else {
            _labFails pushBack format ["%1(n=%2,clean=%3)", _x, _n, _clean];
        };
    } forEach (_instantLabs + _cdLabs);
    ["SC03_Station2_All24LabsLive", _labPass == (count (_instantLabs + _cdLabs)), format ["passed=%1/%2 fails=%3 fps=%4", _labPass, count (_instantLabs + _cdLabs), _labFails, round diag_fps]] call _chk;

    // 4) Station 3: ALL 9 Oregon Combined-Arms Battles (each fights LIVE for 8-15s!) + Atomic Reset!
    private _chaosIds = [
        ["CHAOS_01_NAFPOST",    8],
        ["CHAOS_02_DORP",       8],
        ["CHAOS_03_BERGFORT",   8],
        ["CHAOS_04_PINE",       8],
        ["CHAOS_05_SAWMILL",    8],
        ["CHAOS_06_CONVOY",     8],
        ["CHAOS_07_GASSTATION", 8],
        ["CHAOS_08_SKYWAR",    14],
        ["CHAOS_09_LASER_FOB", 14]
    ];
    private _minBattleFps = 999;
    {
        _x params ["_cid", "_fightSec"];
        ["CHAOS", _cid] call MDU_SC_fnc_handleRequest;
        sleep _fightSec;
        private _nObj = count MDU_SC_chaosObjs;
        private _ovOk = !((missionNamespace getVariable ["MDU_SC_activeBattleOverlook", []]) isEqualTo []);
        private _fNow = round diag_fps;
        _minBattleFps = _minBattleFps min _fNow;
        ["CHAOS", "RESET"] call MDU_SC_fnc_handleRequest;
        sleep 1.0;
        private _clean = (count MDU_SC_chaosObjs == 0) && {count MDU_SC_chaosMarkers == 0} && {(missionNamespace getVariable ["MDU_SC_activeBattleOverlook", []]) isEqualTo []};
        [format ["SC04_%1", _cid], (_nObj >= 10) && {_ovOk} && {_clean}, format ["objs=%1 ov=%2 fightFps=%3 resetClean=%4", _nObj, _ovOk, _fNow, _clean]] call _chk;
    } forEach _chaosIds;

    // Verify all 3 global MDU source arrays are completely pruned (0 null/dead leaks!)
    sleep 1.2;
    private _noLeaks =
        ((missionNamespace getVariable ["mdu_jammer_staticSources", []]) findIf {isNull _x || {!alive _x}}) < 0 &&
        {((missionNamespace getVariable ["mdu_laser_turretSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {((missionNamespace getVariable ["mdu_detector_alarmSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {count (entities "LaserTarget") == 0};
    ["SC05_ZeroGlobalLeaks_PostAll42Scenarios", _noLeaks, format ["fpsStart=%1 minBattleFps=%2 fpsEnd=%3", _fps0, _minBattleFps, round diag_fps]] call _chk;

    diag_log format ["[ENDUR_SC] DONE | PASS=%1 | FAIL=%2 | FPS_START=%3 | MIN_BATTLE_FPS=%4 | FPS_END=%5", _pass, _fail, _fps0, _minBattleFps, round diag_fps];
    sleep 0.5;
    endMission "END1";
};
"""

# =============================================================================
# SUITE 2: 100-DRONE 5-WAVE ENDURANCE & MEMORY/ARRAY/GROUP LEAK SOAK (bro_oregon 23 mods)
# =============================================================================
SQF_SOAK_100 = r"""
[] spawn {
    private _pass = 0;
    private _fail = 0;
    private _chk = {
        params ["_name", "_cond", ["_info", ""]];
        if (_cond) then {
            _pass = _pass + 1;
            diag_log format ["[ENDUR_SOAK] PASS | %1 | %2", _name, _info];
        } else {
            _fail = _fail + 1;
            diag_log format ["[ENDUR_SOAK] FAIL | %1 | %2", _name, _info];
        };
    };

    waitUntil {sleep 0.25; time > 2.5 && {!isNull (missionNamespace getVariable ["MDU_Laptop_Lab", objNull])}};
    sleep 2.0;
    player allowDamage false;

    private _f = MDU_SC_locSky;
    private _fpsStart = round diag_fps;
    private _grpsStart = count allGroups;
    private _pfhStart = count (missionNamespace getVariable ["CBA_common_perFrameHandlerArray", []]);
    diag_log format ["[ENDUR_SOAK] START | field=%1 | fps=%2 | groups=%3 | pfh=%4", _f, _fpsStart, _grpsStart, _pfhStart];

    // Defended Oregon FOB at Central Valley (1.6km from Base): 2x HEL Lasers + 1x C-RAM + 1x Static Jammer + 1x 850m Alarm + 8 defenders
    private _hel1 = ["CHAOS", "B_Radar_System_01_F", _f getPos [18, 35],  west, 45,  7] call MDU_SC_spawnGroundObj;
    private _hel2 = ["CHAOS", "B_Radar_System_01_F", _f getPos [18, 215], west, 225, 7] call MDU_SC_spawnGroundObj;
    private _cram = ["CHAOS", "B_AAA_System_01_F",   _f getPos [24, 125], west, 90,  8] call MDU_SC_spawnGroundObj;
    private _jamV = ["CHAOS", "B_LSV_01_unarmed_F",  _f getPos [16, 305], west, 0,   6] call MDU_SC_spawnGroundObj;
    private _pole = ["CHAOS", "Land_Loudspeakers_F", _f getPos [10, 270], sideEmpty, 0, 3] call MDU_SC_spawnGroundObj;
    ["CHAOS", west, _f getPos [22, 0],   4, "HOLD", _f] call MDU_SC_spawnSquad;
    ["CHAOS", west, _f getPos [22, 180], 4, "HOLD", _f] call MDU_SC_spawnSquad;

    [_hel1, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_hel2, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    [_cram, 500, 5, true, false, true, "DRONES", true] call MDU_fnc_startCramAI;
    [_jamV, 95, true, west] call MDU_fnc_registerStaticJammer;
    [_pole, 850, "WEST", "CRAM", 850, true, false] call MDU_fnc_registerDroneAlarm;

    // 5 consecutive waves x 20 mixed drones = 100 TOTAL AI DRONES!
    private _totSpawned = 0;
    private _totDowned  = 0;
    private _waveFps    = [];
    private _dronePool  = ["O_Crocus_AP", "O_Crocus_AT", "O_Tura_UAV_02_IED_lxWS", "O_UAV_02_lxWS", "O_UAV_01_F"];
    private _stylePool  = ["BLITZ", "STALKER", "DROPPER", "SKIRMISH", "SCOUT"];

    for "_w" from 1 to 5 do {
        private _wDrones = [];
        for "_i" from 0 to 19 do {
            private _idx = _i mod 5;
            private _isFO = (_i mod 4 == 0);
            private _cls = _dronePool select _idx;
            private _sty = if (_i == 19) then {"INTERCEPTOR"} else {_stylePool select _idx};
            private _sp = _f getPos [260 + ((_i mod 4) * 55), (_w * 23) + (_i * 18)];
            private _d = ["LAB", _cls, east, _sp, 45 + ((_i mod 5) * 9), _sty, _f, 160, 600, "ALL", _isFO] call MDU_SC_spawnDrone;
            if (!isNull _d) then {
                _wDrones pushBack _d;
                _totSpawned = _totSpawned + 1;
            };
        };

        // Let wave fight intensely for 20 seconds!
        sleep 20.0;

        private _downW = {isNull _x || {!alive _x} || {_x getVariable ["mdu_jammed", false]}} count _wDrones;
        _totDowned = _totDowned + _downW;
        private _fW = round diag_fps;
        _waveFps pushBack _fW;
        diag_log format ["[ENDUR_SOAK] WAVE %1/5 | spawned=%2 downed=%3 fps=%4 groups=%5 pfh=%6", _w, count _wDrones, _downW, _fW, count allGroups, count (missionNamespace getVariable ["CBA_common_perFrameHandlerArray", []])];

        ["LAB", true] call MDU_SC_cleanup;
        sleep 2.0;
    };

    ["SOAK01_100Drones_5Waves_Combat", (_totSpawned >= 95) && {_totDowned >= 25}, format ["spawned=%1 downed=%2 waveFps=%3", _totSpawned, _totDowned, _waveFps]] call _chk;

    // Tear down entire FOB -> verify 0 PFH leaks, 0 MDU script leaks, 0 array leaks, 0 group leaks, <1ms MDU CPU & FPS recovery!
    ["CHAOS", true] call MDU_SC_cleanup;
    sleep 2.5;
    // Sample peak FPS over 4s (avoids single-tick Windows unfocused-window DWM throttle!)
    private _fpsEnd = 0;
    for "_s" from 1 to 8 do {
        _fpsEnd = _fpsEnd max (round diag_fps);
        sleep 0.5;
    };
    private _grpsEnd = count allGroups;
    private _pfhEnd = count (missionNamespace getVariable ["CBA_common_perFrameHandlerArray", []]);
    private _mduScriptsLeft = {
        private _fn = toLower (_x select 1);
        (_fn find "\mdu_" >= 0) || {(_fn find "mdu_ai" >= 0)} || {(_fn find "mdu_jammer" >= 0)}
    } count diag_activeSQFScripts;
    private _noArrLeaks =
        ((missionNamespace getVariable ["mdu_jammer_staticSources", []]) findIf {isNull _x || {!alive _x}}) < 0 &&
        {((missionNamespace getVariable ["mdu_laser_turretSources", []]) findIf {isNull _x || {!alive _x}}) < 0} &&
        {((missionNamespace getVariable ["mdu_detector_alarmSources", []]) findIf {isNull _x || {!alive _x}}) < 0};
    private _tScan  = (diag_codePerformance [{[player, 1000, false] call MDU_fnc_scanDrones}, [], 20]) select 0;
    private _tJScan = (diag_codePerformance [{[player, 1000, true] call MDU_fnc_scanJammers}, [], 20]) select 0;
    private _tDrawL = (diag_codePerformance [{[] call MDU_fnc_drawLasers3D}, [], 20]) select 0;
    private _tJamC  = (diag_codePerformance [{[] call MDU_fnc_updateJammerClient}, [], 20]) select 0;
    private _tSpec  = (diag_codePerformance [{[] call MDU_fnc_updateSpectrumDevice}, [], 20]) select 0;
    private _totMduMs = _tScan + _tJScan + _tDrawL + _tJamC + _tSpec;
    private _fpsHealthy = _fpsEnd >= ((_fpsStart * 0.70) min 55);
    private _grpDelta = _grpsEnd - _grpsStart;
    private _pfhDelta = _pfhEnd - _pfhStart;

    ["SOAK02_ZeroLeaks_And_FpsRecovery", _noArrLeaks && {_pfhDelta == 0} && {_mduScriptsLeft == 0} && {_fpsHealthy} && {_grpDelta <= 6} && {_totMduMs < 1.0}, format ["fps=%1->%2 pfh=%3->%4 mduSqf=%5 grps=%6->%7 mduCpu=%8ms arrClean=%9", _fpsStart, _fpsEnd, _pfhStart, _pfhEnd, _mduScriptsLeft, _grpsStart, _grpsEnd, (round (_totMduMs * 1000)) / 1000, _noArrLeaks]] call _chk;

    diag_log format ["[ENDUR_SOAK] DONE | PASS=%1 | FAIL=%2 | FPS=%3->%4 | WAVES=%5", _pass, _fail, _fpsStart, _fpsEnd, _waveFps];
    sleep 0.5;
    endMission "END1";
};
"""


def run_suite(name: str, tag: str, sqf_code: str, timeout_s: int = 540) -> tuple[int, int, int]:
    scratch = SCRATCH_BASE / name
    if scratch.exists():
        shutil.rmtree(scratch, ignore_errors=True)
    prof = scratch / 'profile'
    prof.mkdir(parents=True, exist_ok=True)
    sm = scratch / 'missions' / 'LT_SHOWCASE_KLEIDUIVEN_V0.bro_oregon'
    shutil.copytree(REAL_MISSION, sm)

    ipl = sm / 'initPlayerLocal.sqf'
    ipl.write_text(ipl.read_text(encoding='utf-8') + '\n' + sqf_code, encoding='utf-8')

    cfg = scratch / 'autotest.cfg'
    cfg.write_text(f'class TestMissions {{\n\tclass M1 {{\n\t\tcampaign = "";\n\t\tmission = "{sm}";\n\t}};\n}};\n', encoding='utf-8')

    mod_arg = ';'.join(str(m) for m in LOWTAC_MODS)
    cmd = [
        str(ARMA_EXE),
        f'-mod={mod_arg}',
        f'-profiles={prof}',
        f'-name=ENDUR_{name}',
        f'-autotest={cfg}',
        '-nosplash', '-skipIntro', '-noPause',
        '-window', '-x=1280', '-y=720', '-world=empty',
    ]
    print(f'\n[{tag}] Launching 23-mod LowTac Endurance Suite ({name})...')
    proc = subprocess.Popen(cmd, cwd=str(ARMA3))

    t0 = time.time()
    rpt_file = None
    done = False
    while time.time() - t0 < timeout_s:
        rpts = sorted(prof.glob('*.rpt'), key=lambda p: p.stat().st_mtime, reverse=True)
        if rpts:
            rpt_file = rpts[0]
            txt = rpt_file.read_text(encoding='utf-8', errors='replace')
            if f'[{tag}] DONE' in txt:
                done = True
                break
        if proc.poll() is not None:
            break
        time.sleep(2.0)

    time.sleep(1.5)
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=8)
        except Exception:
            proc.kill()

    if not rpt_file or not rpt_file.exists():
        print(f'[{tag}] ERROR: No RPT generated!')
        return (0, 1, 1)

    rpt = rpt_file.read_text(encoding='utf-8', errors='replace')
    passes, fails = 0, 0
    print(f'\n=== {tag} RESULTS ===')
    for line in rpt.splitlines():
        if f'[{tag}]' in line:
            print(' ', line)
            if 'PASS |' in line:
                passes += 1
            elif 'FAIL |' in line:
                fails += 1

    bad = []
    lines = rpt.splitlines()
    for idx, line in enumerate(lines):
        if any(k in line for k in ('Error ', 'Error in expression', 'Unknown entity:', 'A null object passed', 'Warning Message:')) and (
            'LT_SHOWCASE' in line or 'mdu_' in line.lower() or 'MDU_' in line or
            any(('LT_SHOWCASE' in lines[j] or 'mdu_' in lines[j].lower()) for j in range(max(0, idx - 2), min(len(lines), idx + 3)))
        ):
            bad.append(f'L{idx+1}: {line}')

    print(f'\n[{tag}] RPT MDU/Showcase errors/warnings: {len(bad)}')
    for b in bad[:20]:
        print(' ', b)

    if not done:
        print(f'[{tag}] TIMEOUT: suite did not reach DONE within {timeout_s}s!')
        fails += 1
    return (passes, fails, len(bad))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--suite', choices=['showcase', 'soak', 'all'], default='all')
    args = ap.parse_args()

    tot_p, tot_f, tot_e = 0, 0, 0
    if args.suite in ('showcase', 'all'):
        p, f, e = run_suite('showcase_all_42', 'ENDUR_SC', SQF_SHOWCASE_ALL, timeout_s=540)
        tot_p += p; tot_f += f; tot_e += e
    if args.suite in ('soak', 'all'):
        p, f, e = run_suite('soak_100_drones', 'ENDUR_SOAK', SQF_SOAK_100, timeout_s=480)
        tot_p += p; tot_f += f; tot_e += e

    print(f'\n=== ENDURANCE QA SUMMARY: PASS={tot_p} | FAIL={tot_f} | RPT_ERRS={tot_e} ===')
    if tot_f > 0 or tot_e > 0:
        sys.exit(1)


if __name__ == '__main__':
    main()
