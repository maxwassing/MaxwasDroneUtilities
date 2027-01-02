#!/usr/bin/env python3
"""
Maxwa's Drone Utilities (MDU) — Comprehensive Full-Mod Live Arma 3 QA Suite!
Runs in an isolated temporary profile on real bro_oregon terrain with the full 23-mod LowTac
modpack + @MaxwasDroneUtilities (NEVER modifies user's Arma 3 profile or original missions!).

Suites:
  --suite ai      : All 16 Drone AI & Support AI live combat checks (A01..A16)
  --suite gear    : All Gear, 3-Tier RD-1 HUD, 4-Antenna EW Gun + 3D LCD, Jammer/Sensor Bags,
                    C-UAS Launcher + 3 Canisters, MZF512/AA40/Rifles/FRAG-12 Ballistics,
                    Swarm Command Panel (RCtrl+O) + 5 Filters + Hard Strike, all 11 Modules +
                    fenAIS, Showcase Stations sweep, and 7 live visual screenshots (G01..G14)!
  --suite all     : Runs both suites sequentially and prints combined scorecard.
"""
from __future__ import annotations

import argparse
import ctypes
import ctypes.wintypes
import pathlib
import shutil
import subprocess
import sys
import time
from PIL import Image, ImageGrab

def grab_arma_window(dst: pathlib.Path) -> bool:
    """Capture the Arma 3 client framebuffer via Win32 PrintWindow(PW_RENDERFULLCONTENT|PW_CLIENTONLY)
    so another foreground window NEVER photobombs the screenshot! Falls back to ImageGrab if needed."""
    user32 = ctypes.windll.user32
    gdi32 = ctypes.windll.gdi32
    try:
        user32.SetProcessDPIAware()
    except Exception:
        pass
    hwnd_found = []
    @ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.wintypes.HWND, ctypes.wintypes.LPARAM)
    def enum_cb(hwnd, _):
        if user32.IsWindowVisible(hwnd):
            n = user32.GetWindowTextLengthW(hwnd)
            if n > 0:
                buf = ctypes.create_unicode_buffer(n + 1)
                user32.GetWindowTextW(hwnd, buf, n + 1)
                if 'Arma 3' in buf.value and 'Launcher' not in buf.value and 'Tools' not in buf.value:
                    hwnd_found.append(hwnd)
        return True
    user32.EnumWindows(enum_cb, 0)
    if not hwnd_found:
        return False
    hwnd = hwnd_found[0]
    rect = ctypes.wintypes.RECT()
    if not user32.GetClientRect(hwnd, ctypes.byref(rect)):
        return False
    w = rect.right - rect.left
    h = rect.bottom - rect.top
    if w < 320 or h < 240:
        return False

    # 1) DWM PrintWindow capture (captures exact Arma 3 DX11 surface even when occluded!)
    class BITMAPINFOHEADER(ctypes.Structure):
        _fields_ = [
            ('biSize', ctypes.wintypes.DWORD),
            ('biWidth', ctypes.wintypes.LONG),
            ('biHeight', ctypes.wintypes.LONG),
            ('biPlanes', ctypes.wintypes.WORD),
            ('biBitCount', ctypes.wintypes.WORD),
            ('biCompression', ctypes.wintypes.DWORD),
            ('biSizeImage', ctypes.wintypes.DWORD),
            ('biXPelsPerMeter', ctypes.wintypes.LONG),
            ('biYPelsPerMeter', ctypes.wintypes.LONG),
            ('biClrUsed', ctypes.wintypes.DWORD),
            ('biClrImportant', ctypes.wintypes.DWORD),
        ]

    hdc_win = user32.GetDC(hwnd)
    hdc_mem = gdi32.CreateCompatibleDC(hdc_win)
    hbmp = gdi32.CreateCompatibleBitmap(hdc_win, w, h)
    old_obj = gdi32.SelectObject(hdc_mem, hbmp)
    ok_pw = False
    try:
        # PW_CLIENTONLY (1) | PW_RENDERFULLCONTENT (2) = 3
        if user32.PrintWindow(hwnd, hdc_mem, 3):
            bmi = BITMAPINFOHEADER()
            bmi.biSize = ctypes.sizeof(BITMAPINFOHEADER)
            bmi.biWidth = w
            bmi.biHeight = -h  # top-down DIB
            bmi.biPlanes = 1
            bmi.biBitCount = 32
            bmi.biCompression = 0  # BI_RGB
            buf = ctypes.create_string_buffer(w * h * 4)
            if gdi32.GetDIBits(hdc_mem, hbmp, 0, h, buf, ctypes.byref(bmi), 0):
                img = Image.frombuffer('RGB', (w, h), buf, 'raw', 'BGRX', 0, 1)
                # Ensure frame isn't blank/black
                extrema = img.getextrema()
                if any(hi > 8 for _, hi in extrema):
                    img.save(dst)
                    ok_pw = True
    finally:
        gdi32.SelectObject(hdc_mem, old_obj)
        gdi32.DeleteObject(hbmp)
        gdi32.DeleteDC(hdc_mem)
        user32.ReleaseDC(hwnd, hdc_win)

    if ok_pw:
        return True

    # 2) Fallback: bring window forward and use ImageGrab
    pt_tl = ctypes.wintypes.POINT(rect.left, rect.top)
    pt_br = ctypes.wintypes.POINT(rect.right, rect.bottom)
    user32.ClientToScreen(hwnd, ctypes.byref(pt_tl))
    user32.ClientToScreen(hwnd, ctypes.byref(pt_br))
    try:
        user32.SetForegroundWindow(hwnd)
        time.sleep(0.15)
    except Exception:
        pass
    img = ImageGrab.grab(bbox=(pt_tl.x, pt_tl.y, pt_br.x, pt_br.y), all_screens=True)
    img.save(dst)
    return True

ROOT = pathlib.Path(__file__).resolve().parent.parent
ART_DIR = pathlib.Path(r'C:\Users\maxwa\.gemini\antigravity\brain\c0efce85-651c-48b6-bffe-f9ef400c5822')
SCRATCH_BASE = ART_DIR / 'scratch' / 'full_mod_qa'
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
# SUITE A: ALL 16 DRONE AI & SUPPORT AI LIVE COMBAT CHECKS (bro_oregon 23 mods)
# =============================================================================
SQF_SUITE_AI = r"""
[] spawn {
    private _pass = 0;
    private _fail = 0;
    private _chk = {
        params ["_name", "_cond", ["_info", ""]];
        if (_cond) then {
            _pass = _pass + 1;
            diag_log format ["[QA_AI] PASS | %1 | %2", _name, _info];
        } else {
            _fail = _fail + 1;
            diag_log format ["[QA_AI] FAIL | %1 | %2", _name, _info];
        };
    };

    waitUntil {sleep 0.25; time > 2.5 && {!isNull (missionNamespace getVariable ["MDU_Laptop_Lab", objNull])}};
    sleep 1.2;
    private _f = MDU_SC_labFieldPos;
    private _fpsStart = round diag_fps;
    diag_log format ["[QA_AI] START | field=%1 | fps=%2", _f, _fpsStart];

    // -------------------------------------------------------------------------
    // A01: BLITZ FPV — Open Field High-Speed Dive & Kill
    // -------------------------------------------------------------------------
    private _g1 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g1 setCombatMode "BLUE";
    private _d1 = ["LAB", "O_Crocus_AP", east, _f getPos [190, 65], 42, "BLITZ", _f, 160, 480, "ALL"] call MDU_SC_spawnDrone;
    private _spd1 = 0;
    for "_i" from 1 to 26 do {
        sleep 0.5;
        if (alive _d1) then {_spd1 = _spd1 max (vectorMagnitude velocity _d1);};
        if (!alive _d1 || {({alive _x} count (units _g1)) < 4}) exitWith {};
    };
    private _dead1 = 4 - ({alive _x} count (units _g1));
    ["A01_Blitz_OpenField", (_dead1 > 0) && {_spd1 >= 24}, format ["maxSpd=%1m/s dead=%2/4", round _spd1, _dead1]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A02: BLITZ FPV — Aggressive Dive THROUGH 3 White SmokeShell Clouds!
    // -------------------------------------------------------------------------
    private _g2 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g2 setCombatMode "BLUE";
    {
        private _smk = createVehicle ["SmokeShell", _f getPos [5, _x], [], 0, "CAN_COLLIDE"];
        ["LAB", [_smk], [], []] call MDU_SC_track;
    } forEach [0, 120, 240];
    sleep 1.2;
    private _d2 = ["LAB", "O_Crocus_AP", east, _f getPos [185, 85], 40, "BLITZ", _f, 160, 480, "ALL"] call MDU_SC_spawnDrone;
    for "_i" from 1 to 26 do {
        sleep 0.5;
        if (!alive _d2 || {({alive _x} count (units _g2)) < 4}) exitWith {};
    };
    private _dead2 = 4 - ({alive _x} count (units _g2));
    ["A02_Blitz_ThroughSmoke", _dead2 > 0, format ["deadThroughSmoke=%1/4", _dead2]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A03: BLITZ FPV — Solid Building Breach Strike on Real Oregon House!
    // -------------------------------------------------------------------------
    private _houses = nearestObjects [MDU_SC_locDorp, ["House", "Building"], 220];
    private _hObj = objNull;
    private _hPos = [];
    {
        private _bpos = _x buildingPos -1;
        if (count _bpos >= 2) exitWith {
            _hObj = _x;
            _hPos = _bpos select 0;
        };
    } forEach _houses;
    if (!isNull _hObj) then {
        private _gb = createGroup [west, true];
        private _ub = _gb createUnit ["B_Soldier_F", _hPos, [], 0, "CAN_COLLIDE"];
        _ub setPosATL _hPos;
        doStop _ub;
        _gb setCombatMode "BLUE";
        ["LAB", [_ub], [_gb], []] call MDU_SC_track;

        private _h2D = [getPosATL _hObj select 0, getPosATL _hObj select 1, 0];
        private _db = ["LAB", "O_Crocus_AT", east, _h2D getPos [125, 220], 35, "BLITZ", _h2D, 150, 450, "ALL"] call MDU_SC_spawnDrone;
        // Relay target directly so BLITZ immediately knows enemy ducked inside the building!
        _db setVariable ["mdu_ai_relayedTarget", [_ub, time], false];
        private _breached = false;
        for "_i" from 1 to 34 do {
            sleep 0.5;
            if (!alive _db || {!alive _ub} || {(damage _hObj) > 0.02}) exitWith {_breached = true;};
        };
        ["A03_Blitz_BuildingBreach", _breached, format ["house=%1 droneAlive=%2 unitAlive=%3 houseDmg=%4", typeOf _hObj, alive _db, alive _ub, damage _hObj]] call _chk;
    } else {
        ["A03_Blitz_BuildingBreach", false, "no enterable house found near Dorp"] call _chk;
    };
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A04: STALKER FPV — Menacing Orbit/Feint Then Decisive Dive & Kill
    // -------------------------------------------------------------------------
    private _g4 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g4 setCombatMode "BLUE";
    private _d4 = ["LAB", "O_Crocus_AP", east, _f getPos [135, 110], 30, "STALKER", _f, 160, 480, "ALL"] call MDU_SC_spawnDrone;
    private _sawStalkOrbit = false;
    for "_i" from 1 to 64 do {
        sleep 0.5;
        if (alive _d4 && {!(_d4 getVariable ["mdu_fpv_committing", false])} && {!isNull (_d4 getVariable ["mdu_fpv_target", objNull])}) then {
            _sawStalkOrbit = true;
        };
        if (!alive _d4 || {({alive _x} count (units _g4)) < 4}) exitWith {};
    };
    private _dead4 = 4 - ({alive _x} count (units _g4));
    ["A04_Stalker_OrbitAndKill", _sawStalkOrbit && {_dead4 > 0}, format ["orbited=%1 dead=%2/4", _sawStalkOrbit, _dead4]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A05: STALKER FPV — Patient Building Perimeter Loiter (does NOT breach wall!)
    // -------------------------------------------------------------------------
    if (!isNull _hObj) then {
        private _gs = createGroup [west, true];
        private _us = _gs createUnit ["B_Soldier_F", _hPos, [], 0, "CAN_COLLIDE"];
        _us setPosATL _hPos;
        doStop _us;
        _gs setCombatMode "BLUE";
        ["LAB", [_us], [_gs], []] call MDU_SC_track;

        private _h2D = [getPosATL _hObj select 0, getPosATL _hObj select 1, 0];
        private _ds = ["LAB", "O_Crocus_AP", east, _h2D getPos [55, 180], 26, "STALKER", _h2D, 150, 450, "ALL"] call MDU_SC_spawnDrone;
        _ds setVariable ["mdu_ai_relayedTarget", [_us, time], false];
        sleep 8.0;
        private _stillLoitering = alive _ds && {alive _us} && {!(_ds getVariable ["mdu_fpv_committing", false])};
        ["A05_Stalker_BuildingLoiter", _stillLoitering, format ["droneAlive=%1 unitAlive=%2 dist=%3m", alive _ds, alive _us, round (_ds distance2D _us)]] call _chk;
    } else {
        ["A05_Stalker_BuildingLoiter", false, "no house"] call _chk;
    };
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A06: TURA DROPPER — Physical 40mm Pylon Bomb Release + Empty -> SCOUT Handoff!
    // -------------------------------------------------------------------------
    private _g6 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g6 setCombatMode "BLUE";
    private _tura = ["LAB", "O_Tura_UAV_02_IED_lxWS", east, _f getPos [55, 45], 44, "DROPPER", _f, 150, 450, "ALL"] call MDU_SC_spawnDrone;
    private _m0 = count (magazines _tura);
    private _droppedReal = false;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if (count (magazines _tura) < _m0) exitWith {_droppedReal = true;};
    };
    // Now empty remaining bombs -> confirm Tura climbs smoothly into high SCOUT orbit (>65m AGL)!
    _tura setVehicleAmmo 0;
    {_tura removeMagazine _x;} forEach (magazines _tura);
    private _climbedScout = false;
    for "_i" from 1 to 26 do {
        sleep 0.5;
        if (((getPosATL _tura) select 2) > 62) exitWith {_climbedScout = true;};
    };
    ["A06_Dropper_TuraRealAndScout", _droppedReal && {_climbedScout}, format ["m0=%1 dropped=%2 scoutAlt=%3m", _m0, _droppedReal, round ((getPosATL _tura) select 2)]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A07: UNARMED DARTER DROPPER — Scripted G_40mm_HE Fallback Release!
    // -------------------------------------------------------------------------
    private _g7 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g7 setCombatMode "BLUE";
    private _saw40 = false;
    private _d7 = ["LAB", "O_UAV_01_F", east, _f getPos [45, 90], 42, "DROPPER", _f, 150, 420, "ALL"] call MDU_SC_spawnDrone;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if ((_d7 getVariable ["mdu_dropper_drops", 0]) > 0) exitWith {_saw40 = true;};
    };
    ["A07_Dropper_UnarmedFallback", _saw40, format ["drops=%1", _d7 getVariable ["mdu_dropper_drops", 0]]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A08: SKIRMISH GUN-DRONES (Zafir + MX SW) — Disciplined Bursts, Kills & Winchester RTB!
    // -------------------------------------------------------------------------
    private _g8 = ["LAB", west, _f, 6, "HOLD", _f] call MDU_SC_spawnSquad;
    _g8 setCombatMode "BLUE";
    private _apZ = ["LAB", "O_UAV_02_lxWS", east, _f getPos [75, 40],  22, "SKIRMISH", _f, 140, 420, "ALL"] call MDU_SC_spawnDrone;
    private _apM = ["LAB", "B_UAV_02_lxWS", east, _f getPos [80, 140], 24, "SKIRMISH", _f, 140, 420, "ALL"] call MDU_SC_spawnDrone;
    sleep 1.4;
    private _z0 = 0; {if ((_x select 0) find "762" >= 0) then {_z0 = _z0 + (_x select 1);};} forEach (magazinesAmmo _apZ);
    private _m0b = 0; {if ((_x select 0) find "65x39" >= 0) then {_m0b = _m0b + (_x select 1);};} forEach (magazinesAmmo _apM);
    sleep 11.0;
    private _z1 = 0; {if ((_x select 0) find "762" >= 0) then {_z1 = _z1 + (_x select 1);};} forEach (magazinesAmmo _apZ);
    private _m1b = 0; {if ((_x select 0) find "65x39" >= 0) then {_m1b = _m1b + (_x select 1);};} forEach (magazinesAmmo _apM);
    private _zFired = _z0 - _z1;
    private _mFired = _m0b - _m1b;
    private _dead8 = 6 - ({alive _x} count (units _g8));

    // Strip ammo on Zafir AP-5 -> confirm Winchester climb-out & RTB!
    private _dBefore = _apZ distance2D _f;
    _apZ setVehicleAmmo 0;
    sleep 7.5;
    private _winchOk = (_apZ getVariable ["mdu_skirm_winchester", false]) && {((getPosATL _apZ) select 2) > 45} && {(_apZ distance2D _f) > (_dBefore + 35)};
    ["A08_Skirmish_BurstsAndWinchesterRTB", (_zFired >= 2) && {_zFired <= 38} && {_mFired >= 2} && {_winchOk}, format ["zafirFired=%1 mxFired=%2 dead=%3/6 winch=%4 alt=%5m dist=%6->%7m", _zFired, _mFired, _dead8, _apZ getVariable ["mdu_skirm_winchester", false], round ((getPosATL _apZ) select 2), round _dBefore, round (_apZ distance2D _f)]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A09: INTERCEPTOR — Air-to-Air Kill on Flying BLUFOR Drone & Heli Intercept!
    // -------------------------------------------------------------------------
    private _bDrt = ["LAB", "B_UAV_01_F", west, _f getPos [50, 200], 85, "SCOUT", _f, 90, 400, "ALL"] call MDU_SC_spawnDrone;
    private _intD = ["LAB", "O_Crocus_AP", east, _f getPos [195, 25], 95, "INTERCEPTOR", _f, 240, 650, "DRONES"] call MDU_SC_spawnDrone;
    private _airKill = false;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if (!alive _bDrt || {!alive _intD}) exitWith {_airKill = !alive _bDrt;};
    };
    ["A09_Interceptor_AirToAir", _airKill, format ["targetDroneAlive=%1 interceptorAlive=%2", alive _bDrt, alive _intD]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A10: SCOUT + AI UAV OPERATOR (Relay -> Launch -> cutOnDeath!) + Friendly AR Uplink!
    // -------------------------------------------------------------------------
    // Part A: Friendly Scout spots OPFOR infantry -> sends ephemeral static ring (mdu_det_arScoutPings, NOT live wallhack diamond in scnPings!)
    player addGoggles "MDU_Goggles_AR";
    mdu_det_scnPings = createHashMap;
    mdu_det_arScoutPings = [];
    private _opTgt = ["LAB", east, _f, 3, "HOLD", _f] call MDU_SC_spawnSquad;
    _opTgt setCombatMode "BLUE";
    private _fSc = ["LAB", "B_UAV_01_F", west, _f getPos [75, 270], 85, "SCOUT", _f, 120, 450, "ALL"] call MDU_SC_spawnDrone;
    sleep 4.5;
    private _arUplinkOk = ((count (missionNamespace getVariable ["mdu_det_arScoutPings", []])) > 0) && {(count (missionNamespace getVariable ["mdu_det_scnPings", createHashMap])) == 0};

    // Part B: OPFOR UAV Operator launches Crocus, then Operator dies -> active drone loses link!
    private _opGrp = createGroup [east, true];
    private _opMan = _opGrp createUnit ["O_Soldier_F", _f getPos [160, 90], [], 0, "NONE"];
    _opMan setVariable ["mdu_ai_alwaysActive", true, true];
    ["LAB", [_opMan], [_opGrp], []] call MDU_SC_track;
    private _bSq = ["LAB", west, _f getPos [80, 270], 3, "HOLD", _f] call MDU_SC_spawnSquad;
    _bSq setCombatMode "BLUE";
    [_opMan, "O_Crocus_AP", "BLITZ", 3, 1, 5, 700, true] call MDU_fnc_startUAVOperator;
    private _uavsBefore = +allUnitsUAV;
    private _launched = objNull;
    for "_i" from 1 to 26 do {
        sleep 0.5;
        private _new = (allUnitsUAV - _uavsBefore) select {alive _x && {typeOf _x == "O_Crocus_AP"}};
        if !(_new isEqualTo []) exitWith {_launched = _new select 0;};
    };
    private _cutOk = false;
    if (!isNull _launched) then {
        ["LAB", [_launched] + (crew _launched), [group driver _launched], []] call MDU_SC_track;
        _opMan setDamage 1;
        for "_i" from 1 to 14 do {
            sleep 0.5;
            if (!alive _launched || {_launched getVariable ["mdu_jammed", false]} || {_launched getVariable ["mdu_ai_stop", false]}) exitWith {_cutOk = true;};
        };
    };
    ["A10_Scout_OpCutOnDeath_ArUplink", _arUplinkOk && {!isNull _launched} && {_cutOk}, format ["scoutRings=%1 liveTags=%2 launched=%3 cutOnDeath=%4", count (missionNamespace getVariable ["mdu_det_arScoutPings", []]), count (missionNamespace getVariable ["mdu_det_scnPings", createHashMap]), !isNull _launched, _cutOk]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A11: UGV HUNTER — Drives, Flanks & Acquires Squad
    // -------------------------------------------------------------------------
    private _g11 = ["LAB", west, _f, 4, "HOLD", _f] call MDU_SC_spawnSquad;
    _g11 setCombatMode "BLUE";
    private _ugv = ["LAB", "O_UGV_01_rcws_F", _f getPos [135, 95], east, 270, 7] call MDU_SC_spawnGroundObj;
    private _uStart = getPosATL _ugv;
    _ugv setVariable ["mdu_ai_alwaysActive", true, true];
    [_ugv, "UGV_HUNTER", [AGLToASL _f, 180, 450, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    sleep 12.0;
    private _uMoved = _uStart distance2D (getPosATL _ugv);
    ["A11_UgvHunter_FlankAndEngage", (_ugv getVariable ["mdu_ai_running", false]) && {_uMoved > 6}, format ["moved=%1m distToSquad=%2m", round _uMoved, round (_ugv distance2D _f)]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A12: SMART 34m BOIDS SWARM — Separation & Target Deconfliction!
    // -------------------------------------------------------------------------
    private _swarm = [];
    for "_i" from 0 to 4 do {
        private _sd = ["LAB", "O_Crocus_AP", east, _f getPos [6, _i * 72], 42, "STALKER", _f, 120, 420, "ALL"] call MDU_SC_spawnDrone;
        _swarm pushBack _sd;
    };
    private _minStart = (_swarm select 0) distance (_swarm select 1);
    sleep 8.0;
    private _sumD = 0; private _cntD = 0; private _minEnd = 999;
    for "_a" from 0 to 3 do {
        for "_b" from (_a + 1) to 4 do {
            if (alive (_swarm select _a) && {alive (_swarm select _b)}) then {
                private _dd = (_swarm select _a) distance (_swarm select _b);
                _sumD = _sumD + _dd;
                _cntD = _cntD + 1;
                _minEnd = _minEnd min _dd;
            };
        };
    };
    private _avgEnd = if (_cntD > 0) then {_sumD / _cntD} else {0};
    ["A12_SmartSwarm_34m_Boids", _avgEnd > (_minStart + 14) && {_minEnd > (_minStart + 3)}, format ["start=%1m -> avg=%2m min=%3m", round _minStart, round _avgEnd, round _minEnd]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A13: FIBER-OPTIC STEALTH — Invisible to RF Scan, Immune to EMP/Hijack, Vulnerable to Laser!
    // -------------------------------------------------------------------------
    private _fo = ["LAB", "O_Crocus_AP", east, (getPosATL player) getPos [85, 90], 35, "SCOUT", getPosATL player, 120, 350, "ALL", true] call MDU_SC_spawnDrone;
    sleep 0.6;
    private _rfScan = [player, 400, false] call MDU_fnc_scanDrones;
    private _foHidden = (_rfScan findIf {(_x select 0) isEqualTo _fo}) < 0;
    [_fo, player, "EMP_GUN", "CRASH"] call MDU_fnc_jamDroneLocal;
    [_fo, player] call MDU_fnc_hijackDroneServer;
    sleep 0.4;
    private _foImmuneRf = !(_fo getVariable ["mdu_jammed", false]) && {!(_fo getVariable ["mdu_hijacked", false])};
    [_fo, player, 6.5, true] call MDU_fnc_dazzleDroneLocal;
    sleep 0.3;
    private _foLaserKill = _fo getVariable ["mdu_jammed", false];
    ["A13_FiberOptic_StealthAndLaserVuln", _foHidden && {_foImmuneRf} && {_foLaserKill}, format ["hidden=%1 immuneRf=%2 laserKill=%3", _foHidden, _foImmuneRf, _foLaserKill]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A14: AI EW SPECIALIST — Detects Active Overdrive Jammer -> Home-on-Jam Relay -> Stops on Death!
    // -------------------------------------------------------------------------
    private _ewG = createGroup [east, true];
    private _ewU = _ewG createUnit ["O_Soldier_SL_F", _f, [], 0, "NONE"];
    private _sqE = ["LAB", east, _f getPos [35, 90], 3, "HOLD", _f] call MDU_SC_spawnSquad;
    private _drE = ["LAB", "O_Crocus_AP", east, _f getPos [90, 90], 45, "SCOUT", _f, 120, 350, "ALL"] call MDU_SC_spawnDrone;
    ["LAB", [_ewU], [_ewG], []] call MDU_SC_track;
    [_ewU, 650, 900, false] call MDU_fnc_startEwSpecialist;

    private _jVeh = ["LAB", "B_LSV_01_unarmed_F", _f getPos [260, 270], west, 90, 6] call MDU_SC_spawnGroundObj;
    [_jVeh, 200, true, west] call MDU_fnc_registerStaticJammer;
    private _relayedOk = false;
    for "_i" from 1 to 20 do {
        sleep 0.5;
        private _rel = _drE getVariable ["mdu_ai_relayedTarget", [objNull, -999]];
        if ((_rel select 0) isEqualTo _jVeh || {(_sqE knowsAbout _jVeh) >= 1.5}) exitWith {_relayedOk = true;};
    };
    _ewU setDamage 1;
    sleep 1.2;
    private _stoppedOnDeath = !(_ewU getVariable ["mdu_ew_specActive", true]);
    ["A14_EwSpecialist_HomeOnJam", _relayedOk && {_stoppedOnDeath}, format ["relayed=%1 knows=%2 deadStop=%3", _relayedOk, _sqE knowsAbout _jVeh, _stoppedOnDeath]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A15: PRAETORIAN C-RAM (500m) + STATIC FOB ALARM (500m detect / 300m sound)
    // -------------------------------------------------------------------------
    private _cram = ["LAB", "B_AAA_System_01_F", _f, west, 90, 7] call MDU_SC_spawnGroundObj;
    private _pole = ["LAB", "Land_Loudspeakers_F", _f getPos [12, 210], sideEmpty, 0, 3] call MDU_SC_spawnGroundObj;
    [_pole, 500, "WEST", "CRAM", -1, true, false] call MDU_fnc_registerDroneAlarm;
    [_cram, 500, 5, true, false, true, "DRONES", false] call MDU_fnc_startCramAI;

    private _tgtC = ["LAB", "O_Crocus_AP", east, _f getPos [260, 45], 70, "SCOUT", _f, 150, 450, "ALL"] call MDU_SC_spawnDrone;
    private _alTrig = false;
    private _cramKill = false;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if (_pole getVariable ["mdu_alarm_active", false]) then {_alTrig = true;};
        if (!alive _tgtC) exitWith {_cramKill = true;};
    };
    private _alAud = (_pole getVariable ["mdu_alarm_cfg", []]) param [3, 0];
    ["A15_Cram500m_And_Alarm300m", _alTrig && {_cramKill} && {_alAud == 300}, format ["alarmTriggered=%1 cramKilled=%2 aud=%3m", _alTrig, _cramKill, _alAud]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A16: HEL ANTI-DRONE LASER TURRET (700m) — Fiber-Optic Burnout + SmokeShell Occlusion!
    // -------------------------------------------------------------------------
    private _hel = ["LAB", "B_Radar_System_01_F", _f, west, 90, 7] call MDU_SC_spawnGroundObj;
    [_hel, 700, 4, 2.0, "DRONES"] call MDU_fnc_startLaserTurret;
    private _hFo1 = ["LAB", "O_Crocus_AP", east, _f getPos [155, 300], 62, "SCOUT", _f, 140, 450, "ALL", true] call MDU_SC_spawnDrone;
    private _hBeam = false;
    private _hBurn = false;
    for "_i" from 1 to 20 do {
        sleep 0.5;
        if ((_hel getVariable ["mdu_laser_beam", [false]]) param [0, false]) then {_hBeam = true;};
        if (!alive _hFo1 || {_hFo1 getVariable ["mdu_jammed", false]}) exitWith {_hBurn = true;};
    };
    // Throw SmokeShell 5m from HEL turret -> verify smoke blocks optical acquisition!
    private _hSmk = createVehicle ["SmokeShell", (getPosATL _hel) getPos [5, 0], [], 0, "CAN_COLLIDE"];
    ["LAB", [_hSmk], [], []] call MDU_SC_track;
    private _hFo2 = ["LAB", "O_Crocus_AP", east, _f getPos [155, 300], 62, "SCOUT", _f, 140, 450, "ALL", true] call MDU_SC_spawnDrone;
    sleep 2.0;
    private _smokeBlocked = !((_hel getVariable ["mdu_laser_beam", [false]]) param [0, false]);
    ["A16_HelLaser_BurnAndSmokeBlock", _hBeam && {_hBurn} && {_smokeBlocked}, format ["beam=%1 foBurn=%2 smokeBlocked=%3", _hBeam, _hBurn, _smokeBlocked]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A17: LAB 12 FENNEK HMG C-RAM (320m) + REAL ARMAFPV CROCUS UN-CAPTIVE & GROUND AI REVEAL!
    // (Placed 115m south of _f so A16's lingering SmokeShell cloud never blocks optics!)
    // -------------------------------------------------------------------------
    private _f17 = _f getPos [115, 180];
    private _fenCls = if (isClass (configFile >> "CfgVehicles" >> "NAF_Fennek_HMG_nfpw")) then {"NAF_Fennek_HMG_nfpw"} else {"B_MRAP_01_hmg_F"};
    private _fen = ["LAB", _fenCls, _f17, west, 90, 7] call MDU_SC_spawnGroundObj;
    private _sq17 = ["LAB", west, _f17 getPos [14, 180], 4, "HOLD", _f17] call MDU_SC_spawnSquad;
    [_fen, 320, 5, false, false, true, "DRONES", false] call MDU_fnc_startCramAI;

    private _fenWpn = ((_fen weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher", "SmokeLauncher"]) param [0, ""];
    private _fenAmmo0 = if (_fenWpn != "") then {_fen ammo _fenWpn} else {0};

    private _croc17 = ["LAB", "O_Crocus_AP", east, _f17 getPos [145, 70], 34, "STALKER", _f17, 140, 420, "ALL"] call MDU_SC_spawnDrone;
    private _fenFired = false;
    private _infKnew = false;
    private _uncap = false;
    for "_i" from 1 to 26 do {
        sleep 0.5;
        if (alive _croc17 && {!(captive _croc17)}) then {_uncap = true;};
        if ((_sq17 knowsAbout _croc17) >= 2.0) then {_infKnew = true;};
        if (_fenWpn != "" && {(_fen ammo _fenWpn) < _fenAmmo0}) then {_fenFired = true;};
        if (_fenFired && {_infKnew} && {_uncap}) exitWith {};
    };
    private _fenAmmo1 = if (_fenWpn != "") then {_fen ammo _fenWpn} else {0};
    ["A17_FennekHMG_And_CrocusUncaptive", _uncap && {_infKnew} && {_fenFired}, format ["cls=%1 wpn=%2 ammo=%3->%4 uncap=%5 infKnows=%6", _fenCls, _fenWpn, _fenAmmo0, _fenAmmo1, _uncap, round ((_sq17 knowsAbout _croc17) * 10) / 10]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // A18: ROADSIDE AMBUSH SLEEPER + HIGH-ALT RELAY + HEAVY 14 KG BABA YAGA BUILDING-HUNTER!
    // -------------------------------------------------------------------------
    // 1) AMBUSH Crocus AP silent on roadside (0 RF) -> wakes & leaps vertically when BLUFOR approaches!
    private _amb18 = ["LAB", "O_Crocus_AP", east, _f getPos [65, 90], 0, "AMBUSH", _f getPos [65, 90], 110, 320, "ALL"] call MDU_SC_spawnDrone;
    sleep 0.8;
    mdu_core_cacheTime = -10;
    private _amb18Silent = (_amb18 getVariable ["mdu_ai_sleeping", false]) && {!(isEngineOn _amb18)} && {(([player, 400, false] call MDU_fnc_scanDrones) findIf {(_x select 0) isEqualTo _amb18}) < 0};
    private _gAmb18 = ["LAB", west, _f getPos [12, 90], 3, "HOLD", _f] call MDU_SC_spawnSquad;
    _gAmb18 setCombatMode "BLUE";
    private _amb18Woke = false;
    for "_i" from 1 to 14 do {
        sleep 0.35;
        if (!(_amb18 getVariable ["mdu_ai_sleeping", true]) && {((getPosATL _amb18) select 2) > 4}) exitWith {_amb18Woke = true;};
    };

    // 2) RELAY high-alt coordinator boosts linked Crocus Stalker!
    private _rel18 = ["LAB", "O_UAV_01_F", east, _f getPos [85, 0], 165, "RELAY", _f, 180, 580, "ALL"] call MDU_SC_spawnDrone;
    private _slv18 = ["LAB", "O_Crocus_AP", east, _f getPos [95, 180], 45, "STALKER", _f, 150, 260, "ALL"] call MDU_SC_spawnDrone;
    private _rel18Boost = false;
    for "_i" from 1 to 12 do {
        sleep 0.35;
        if ((_rel18 getVariable ["mdu_ai_isRelay", false]) && {time < (_slv18 getVariable ["mdu_ai_relayBoostUntil", -999])}) exitWith {_rel18Boost = true;};
    };
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // 3) Heavy 14 kg Baba Yaga (Tura) hunts squad sheltered INSIDE Cargo House & demolishes roof!
    private _bh18 = ["LAB", "Land_Cargo_House_V1_F", _f, sideEmpty, 90, 7] call MDU_SC_spawnGroundObj;
    sleep 1.8; // Wait past MDU_SC_spawnGroundObj 1.6s allowDamage grace period!
    private _bp18 = (_bh18 buildingPos -1);
    private _inP18 = if !(_bp18 isEqualTo []) then {_bp18 select 0} else {(getPosATL _bh18) vectorAdd [0, 0, 0.4]};
    private _gBh18 = createGroup [west, true];
    private _uBh18 = _gBh18 createUnit ["B_Soldier_F", _inP18, [], 0, "CAN_COLLIDE"];
    _uBh18 setPosATL _inP18;
    doStop _uBh18;
    _gBh18 setCombatMode "BLUE";
    ["LAB", [_uBh18], [_gBh18], []] call MDU_SC_track;

    private _baba18 = ["LAB", "O_Tura_UAV_02_IED_lxWS", east, _f getPos [10, 45], 58, "DROPPER", _f, 120, 380, "ALL", false, false, false, "MDU_BUNKER_14KG"] call MDU_SC_spawnDrone;
    private _babaHit18 = false;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if ((_baba18 getVariable ["mdu_dropper_bunkerHits", 0]) >= 1) exitWith {_babaHit18 = true;};
    };
    sleep 0.45;
    private _babaDmg18 = damage _bh18;
    ["A18_Ambush_Relay_And_BabaYaga14kg", _amb18Silent && {_amb18Woke} && {_rel18Boost} && {_babaHit18} && {_babaDmg18 > 0.25}, format ["ambSil=%1 ambWoke=%2 relBoost=%3 babaHit=%4 houseDmg=%5", _amb18Silent, _amb18Woke, _rel18Boost, _babaHit18, round (_babaDmg18 * 100) / 100]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // -------------------------------------------------------------------------
    // A19: ANTI-DRONE NETS (CamoNet + Wire Fence) & SMART TORN-NET GAP NAVIGATION ON OREGON!
    // (Spawned 75m north of _f on fresh flat ground clear of A18's demolished house!)
    // -------------------------------------------------------------------------
    private _nP19 = [_f getPos [75, 0], 0, 30, 8] call MDU_SC_findSafeGround;
    private _netTop19 = createVehicle ["CamoNet_BLUFOR_big_F", _nP19, [], 0, "CAN_COLLIDE"];
    _netTop19 setPosATL [_nP19 select 0, _nP19 select 1, 0];
    private _fN19 = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fN19 setDir 0;  _fN19 setPosATL (_nP19 getPos [4.0, 0]);
    private _fE19 = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fE19 setDir 90; _fE19 setPosATL (_nP19 getPos [4.0, 90]);
    private _fW19 = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fW19 setDir 90; _fW19 setPosATL (_nP19 getPos [4.0, 270]);
    private _fS19 = createVehicle ["Land_Net_FenceD_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fS19 setDir 0; _fS19 setPosATL (_nP19 getPos [4.0, 180]);
    _fS19 setVariable ["mdu_net_torn", true, true];
    ["LAB", [_netTop19, _fN19, _fE19, _fW19, _fS19], [], []] call MDU_SC_track;

    private _g19 = createGroup [west, true];
    private _u19 = _g19 createUnit ["B_Soldier_F", _nP19, [], 0, "CAN_COLLIDE"];
    _u19 setPosATL [_nP19 select 0, _nP19 select 1, 0];
    doStop _u19;
    _g19 setCombatMode "BLUE";
    ["LAB", [_u19], [_g19], []] call MDU_SC_track;

    private _fpv19 = ["LAB", "O_Crocus_AP", east, _nP19 getPos [55, 5], 24, "BLITZ", _nP19, 100, 320, "ALL"] call MDU_SC_spawnDrone;
    sleep 0.4;
    (["FIND_GAP", [_fpv19, _u19, (getPosASL _u19) vectorAdd [0, 0, 1.1]]] call MDU_fnc_aiCheckDroneNet) params ["_blk19", "", "_gap19"];
    private _gapFound19 = _blk19 && {!(_gap19 isEqualTo [])};
    private _netAct19 = false;
    for "_i" from 1 to 32 do {
        sleep 0.5;
        if (!alive _fpv19 || {_fpv19 getVariable ["mdu_jammed", false]} || {!alive _u19} || {(_netTop19 getVariable ["mdu_net_hits", 0]) > 0}) exitWith {_netAct19 = true;};
    };
    ["A19_AntiDroneNets_GapThread_And_Catch", _gapFound19 && {_netAct19}, format ["blk=%1 gapFound=%2 netHits=%3 fpvAlive=%4 unitAlive=%5", _blk19, !(_gap19 isEqualTo []), _netTop19 getVariable ["mdu_net_hits", 0], alive _fpv19, alive _u19]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;

    diag_log format ["[QA_AI] DONE | PASS=%1 | FAIL=%2 | FPS_START=%3 | FPS_END=%4", _pass, _fail, _fpsStart, round diag_fps];
    sleep 0.5;
    endMission "END1";
};
"""

# =============================================================================
# SUITE B: GEAR, 3-TIER RD-1 HUD, 4-ANTENNA EW GUN + 3D LCD, BALLISTICS,
#          C-UAS LAUNCHER (3 CANISTERS), SWARM PANEL (5 FILTERS), 11 MODULES & SCREENSHOTS!
# =============================================================================
SQF_SUITE_GEAR = r"""
[] spawn {
    private _pass = 0;
    private _fail = 0;
    private _chk = {
        params ["_name", "_cond", ["_info", ""]];
        if (_cond) then {
            _pass = _pass + 1;
            diag_log format ["[QA_GEAR] PASS | %1 | %2", _name, _info];
        } else {
            _fail = _fail + 1;
            diag_log format ["[QA_GEAR] FAIL | %1 | %2", _name, _info];
        };
    };

    waitUntil {sleep 0.25; time > 2.5 && {!isNull (missionNamespace getVariable ["MDU_Laptop_Gear", objNull])}};
    sleep 2.4; // Let 3D showroom mannequins settle cleanly
    private _pBase = getPosATL player;
    private _f = MDU_SC_labFieldPos;
    // Move player to clean open Lab Overlook field for gear & combat live checks (keeps Base Showroom spotless!)
    private _p0 = _f getPos [140, 265];
    _p0 set [2, 0];
    player setPosATL _p0;
    player setDir 85;
    player allowDamage false;
    diag_log format ["[QA_GEAR] START | fps=%1", round diag_fps];

    // -------------------------------------------------------------------------
    // G01: RD-1 DETECTOR — 3 Visual Tiers (Solo Meter -> 3-Node Triangulation -> Sensor 360 Radar) + Audio!
    // -------------------------------------------------------------------------
    ["KIT_1_FRONTLINE"] call MDU_SC_fnc_equipKit;
    hintSilent "";
    private _dRf = ["LAB", "O_Crocus_AP", east, _p0 getPos [125, 85], 35, "SCOUT", _p0 getPos [125, 85], 35, 350, "ALL"] call MDU_SC_spawnDrone;
    private _dUgv = ["LAB", "O_UGV_01_rcws_F", _p0 getPos [160, 112], east, 270, 7] call MDU_SC_spawnGroundObj;
    // Place enemy static jammer 220m NE (190m from _dRf -> won't jam _dRf, well inside 250m ESM detection!)
    private _opJam = ["LAB", "O_MRAP_02_F", _p0 getPos [220, 30], sideEmpty, 0, 6] call MDU_SC_spawnGroundObj;
    [_opJam, 100, true, east] call MDU_fnc_registerStaticJammer;

    // Tier 1: Solo RD-1 (Signal Meter HUD + PiP Cam + Audio FULL->HALF->OFF)
    if (!mdu_det_hudOpen) then {[] call MDU_fnc_toggleHUD;};
    [] call MDU_fnc_toggleCam;
    sleep 1.4;
    private _tier1Ok = mdu_det_hudOpen && {mdu_det_camOpen} && {(missionNamespace getVariable ["mdu_det_triTier", -1]) == 0};
    private _aud0 = missionNamespace getVariable ["mdu_det_audioLevel", 2];
    [] call MDU_fnc_toggleAudio;
    private _aud1 = missionNamespace getVariable ["mdu_det_audioLevel", 2];
    [] call MDU_fnc_toggleAudio;
    private _aud2 = missionNamespace getVariable ["mdu_det_audioLevel", 2];
    [] call MDU_fnc_toggleAudio; // restore FULL
    private _audOk = (_aud0 == 2) && {_aud1 == 1} && {_aud2 == 0};
    hintSilent "";
    diag_log "[QA_SNAP] qa_01_rd1_solo_meter.png";
    sleep 1.6;

    // Tier 2: 2 spaced squadmates in group player with MDU_DroneDetector -> 3-Node Pinpoint Triangulation!
    private _tm1 = (group player) createUnit ["B_Soldier_F", _p0 getPos [35, 0],   [], 0, "NONE"];
    private _tm2 = (group player) createUnit ["B_Soldier_F", _p0 getPos [35, 180], [], 0, "NONE"];
    _tm1 addItem "MDU_DroneDetector";
    _tm2 addItem "MDU_DroneDetector";
    ["LAB", [_tm1, _tm2], [], []] call MDU_SC_track;
    sleep 1.2;
    private _triNodes = missionNamespace getVariable ["mdu_det_triCount", 1];
    private _triTier2 = missionNamespace getVariable ["mdu_det_triTier", 0];

    // Tier 3: Equip Sensor Relay Backpack -> 1000m DF Compass Radar + Jammer ESM magenta contact + UGV square!
    removeBackpack player;
    player addBackpack "MDU_Sensor_Bag_WDL";
    sleep 1.2;
    private _tier3Ok = (missionNamespace getVariable ["mdu_det_hasSensorBoost", false]) && {(missionNamespace getVariable ["mdu_det_triTier", 0]) == 3};
    private _esmFound = (count ([player, 400, true] call MDU_fnc_scanJammers)) > 0;
    hintSilent "";
    diag_log "[QA_SNAP] qa_02_rd1_sensor_radar_esm.png";
    sleep 1.6;
    [] call MDU_fnc_toggleCam;
    [] call MDU_fnc_toggleHUD;

    ["G01_RD1_3Tiers_Audio_ESM", _tier1Ok && {_audOk} && {_triNodes >= 3} && {_triTier2 == 2} && {_tier3Ok} && {_esmFound}, format ["t1=%1 aud=%2->%3->%4 tri=%5(tier=%6) t3=%7 esm=%8", _tier1Ok, _aud0, _aud1, _aud2, _triNodes, _triTier2, _tier3Ok, _esmFound]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // -------------------------------------------------------------------------
    // G02: MDU EW SPECTRUM GUN — All 4 Antennas, 3D Pistol LCD, Power Profile, Reload & Zero Contact Overlay!
    // -------------------------------------------------------------------------
    ["KIT_3_JAMMER"] call MDU_SC_fnc_equipKit;
    player removeWeapon (primaryWeapon player); // Ensures instant clean handgun raise for 3D LCD screenshot!
    player selectWeapon "MDU_EW_Gun";
    private _g2D = ["LAB", "O_Crocus_AP", east, _p0 getPos [95, 85], 24, "SCOUT", _p0 getPos [95, 85], 25, 300, "ALL"] call MDU_SC_spawnDrone;
    private _rolesSeen = [];
    {
        player addHandgunItem _x;
        sleep 0.35;
        _rolesSeen pushBack (missionNamespace getVariable ["mdu_esd_activeRole", "NONE"]);
    } forEach ["MDU_Antenna_Scanner", "MDU_Antenna_Jammer", "MDU_Antenna_Hijack", "MDU_Antenna_Dazzler"];

    // Switch back to LPDA Scanner, verify 3D LCD Muzzle_10 == 1 & Contact overlay hidden!
    player addHandgunItem "MDU_Antenna_Scanner";
    sleep 1.4;
    private _lcdOn = (player ammo "Muzzle_10") == 1;
    private _noContactOverlay = isNull (uiNamespace getVariable ["RscDisplaySpectrumAnalyzer", displayNull]);
    [1] call MDU_fnc_cycleGunPower;
    ([] call MDU_fnc_getGunPowerProfile) params ["_pName", "_pRng", "_pDrn"];
    private _boostOk = (_pName == "BOOST") && {abs (_pRng - 1.5) < 0.05} && {abs (_pDrn - 1.5) < 0.05};
    mdu_jam_esdCharge = 25;
    ["GUN"] call MDU_fnc_reloadJammer;
    private _reloadOk = (mdu_jam_esdCharge >= 99);
    player switchCamera "INTERNAL";
    player setDir 85;
    hintSilent "";
    sleep 0.5;
    diag_log "[QA_SNAP] qa_03_ew_gun_3d_lcd.png";
    sleep 1.6;

    ["G02_EwGun_4Antennas_LCD_Power", (_rolesSeen isEqualTo ["SCANNER", "EMP_GUN", "HIJACKER", "DAZZLER"]) && {_lcdOn} && {_noContactOverlay} && {_boostOk} && {_reloadOk}, format ["roles=%1 lcd=%2 boost=%3 reload=%4", _rolesSeen, _lcdOn, _boostOk, _reloadOk]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // -------------------------------------------------------------------------
    // G03: REALISTIC JAM MODES (SAFE DISARM vs NATURAL IMPACT) & HIJACK SIDE FLIP!
    // -------------------------------------------------------------------------
    private _j1 = ["LAB", "O_Crocus_AP", east, _p0 getPos [110, 65],  18, "SCOUT", _p0 getPos [110, 65], 40, 300, "ALL"] call MDU_SC_spawnDrone;
    private _j2 = ["LAB", "O_UAV_01_F",  east, _p0 getPos [130, 85],  35, "SCOUT", _p0 getPos [130, 85], 40, 300, "ALL"] call MDU_SC_spawnDrone;
    private _j3 = ["LAB", "O_Crocus_AP", east, _p0 getPos [150, 105], 18, "SCOUT", _p0 getPos [150, 105], 40, 300, "ALL"] call MDU_SC_spawnDrone;
    sleep 1.6; // Wait past 1.2s spawn allowDamage grace period!
    // Hijack _j2 -> switches from EAST to WEST!
    [_j2, player] call MDU_fnc_hijackDroneServer;
    // Jam _j1 in CRASH (Safe Disarm) -> warhead disarmed (DB_fpv_isDetonating=true) so it lands safely without exploding!
    [_j1, player, "EMP_GUN", "CRASH"] call MDU_fnc_jamDroneLocal;
    // Jam _j3 in IMPACT (Natural Impact) -> armed FPV falls and explodes naturally on ground impact!
    [_j3, player, "EMP_GUN", "IMPACT"] call MDU_fnc_jamDroneLocal;
    sleep 0.25;
    private _j3JammedPre = _j3 getVariable ["mdu_jammed", false];
    for "_w" from 1 to 16 do {
        sleep 0.5;
        if (!alive _j3 && {((getPosATL _j1) select 2) < 3}) exitWith {};
    };
    private _j1Disarmed = (_j1 getVariable ["mdu_jammed", false]) && {_j1 getVariable ["DB_fpv_isDetonating", false]} && {!(_j1 getVariable ["mdu_impactDetonated", false])};
    private _j3Impacted = _j3JammedPre && {!alive _j3};
    ["G03_JamModes_And_Hijack", (_j2 getVariable ["mdu_hijacked", false]) && {side group _j2 == west} && {_j1Disarmed} && {_j3Impacted}, format ["hijSide=%1 j1SafeDisarm=%2 j3NaturalImpact=%3(pre=%4,alive=%5)", side group _j2, _j1Disarmed, _j3Impacted, _j3JammedPre, alive _j3]] call _chk;

    // -------------------------------------------------------------------------
    // G04: JAMMER & SENSOR BACKPACKS (All 8 classes, 10kg compact load, SMART reactive mode!)
    // -------------------------------------------------------------------------
    private _allBags = ["MDU_Jammer_Bag_Black","MDU_Jammer_Bag_WDL","MDU_Jammer_Bag_MTP","MDU_Jammer_Bag_EAF","MDU_Sensor_Bag_Black","MDU_Sensor_Bag_WDL","MDU_Sensor_Bag_MTP","MDU_Sensor_Bag_EAF"];
    private _bagsOk = (_allBags findIf {!isClass (configFile >> "CfgVehicles" >> _x) || {getNumber (configFile >> "CfgVehicles" >> _x >> "maximumLoad") > 120}}) < 0;
    removeBackpack player;
    player addBackpack "MDU_Jammer_Bag_Black";
    player addItem "MDU_DroneDetector";
    mdu_jam_active = false;
    [] call MDU_fnc_toggleJammerBag;
    private _sawSmart = false;
    for "_c" from 1 to 5 do {
        [] call MDU_fnc_cycleJammerPower;
        if (missionNamespace getVariable ["mdu_jam_smartMode", false]) exitWith {_sawSmart = true;};
    };
    sleep 0.6;
    [] call MDU_fnc_toggleJammerBag;
    ["G04_Backpacks_Compact_And_SMART", _bagsOk && {_sawSmart}, format ["all8BagsCompact=%1 smartMode=%2", _bagsOk, _sawSmart]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // G05: C-UAS OPTICAL LAUNCHER — CLU Battery (RCtrl+T), Straight Dumbfire, 70-Deg Gimbal & All 3 Canisters!
    // -------------------------------------------------------------------------
    ["KIT_4_LAUNCHER"] call MDU_SC_fnc_equipKit;
    mdu_cuas_cluCharge = 0;
    private _startZero = (mdu_cuas_cluCharge <= 0.1);
    ["CUAS"] call MDU_fnc_reloadJammer;
    private _cluCharged = (mdu_cuas_cluCharge >= 99);

    private _launchAimed = {
        params ["_ammoCls", "_tgtObj", "_offAz"];
        private _sASL = (eyePos player) vectorAdd [0, 0, 2.5];
        private _tASL = getPosASL _tgtObj;
        private _v = vectorNormalized (_tASL vectorDiff _sASL);
        if (_offAz != 0) then {
            private _c = cos _offAz; private _s = sin _offAz;
            _v = [(_v select 0) * _c - (_v select 1) * _s, (_v select 0) * _s + (_v select 1) * _c, _v select 2];
        };
        private _m = createVehicle [_ammoCls, ASLToAGL _sASL, [], 0, "CAN_COLLIDE"];
        _m setPosASL _sASL;
        _m setVectorDirAndUp [_v, [0, 0, 1]];
        _m setVelocity (_v vectorMultiply 75);
        [_m, _tgtObj, player] call MDU_fnc_guideCuasMissile;
        _m
    };

    private _ct1 = ["LAB", "O_Crocus_AP", east, _p0 getPos [140, 82], 38, "SCOUT", _p0 getPos [140, 82], 45, 300, "ALL"] call MDU_SC_spawnDrone;
    private _ct2 = ["LAB", "O_Crocus_AP", east, _p0 getPos [155, 95], 42, "SCOUT", _p0 getPos [155, 95], 45, 300, "ALL"] call MDU_SC_spawnDrone;
    private _ctOff = ["LAB", "O_UAV_01_F", east, _p0 getPos [165, 130], 45, "SCOUT", _p0 getPos [165, 130], 45, 300, "ALL"] call MDU_SC_spawnDrone;
    sleep 0.4;

    // 1) Aimed MICRO kill on _ct1, 2) Aimed EMP jam on _ct2, 3) 95-deg off-boresight shot misses _ctOff (no magic U-turn!)
    ["MDU_Ammo_CUAS_Micro", _ct1, 0] call _launchAimed;
    ["MDU_Ammo_CUAS_EMP",   _ct2, 0] call _launchAimed;
    ["MDU_Ammo_CUAS_Micro", _ctOff, 95] call _launchAimed;
    // 4) Straight dumbfire (objNull target -> should NOT loft sharply upward!)
    private _m3 = createVehicle ["MDU_Ammo_CUAS_Micro", ASLToAGL ((eyePos player) vectorAdd [0, 0, 3]), [], 0, "CAN_COLLIDE"];
    _m3 setVelocity [70, 0, 0];
    [_m3, objNull, player] call MDU_fnc_guideCuasMissile;
    sleep 0.4;
    private _dumbVz = if (!isNull _m3) then {(velocity _m3) select 2} else {0};
    sleep 2.2;
    private _microKilled = !alive _ct1;
    private _empJammed = (!alive _ct2) || {_ct2 getVariable ["mdu_jammed", false]};
    private _gimbalRealistic = alive _ctOff;

    // 5) Aimed SWARM triple-burst canister against a pair of Fiber-Optic drones 8m apart!
    private _cs1 = ["LAB", "O_Crocus_AP", east, _p0 getPos [130, 78], 38, "SCOUT", _p0 getPos [130, 78], 30, 300, "ALL", true] call MDU_SC_spawnDrone;
    private _cs2 = ["LAB", "O_Crocus_AP", east, _p0 getPos [136, 80], 39, "SCOUT", _p0 getPos [136, 80], 30, 300, "ALL", true] call MDU_SC_spawnDrone;
    sleep 0.3;
    ["MDU_Ammo_CUAS_Swarm", _cs1, 0] call _launchAimed;
    sleep 2.4;
    private _swarmKilledBoth = (!alive _cs1) && {!alive _cs2};

    // 6) Custom MDU C-UAS Optical CLU Scope (RscOptics_MDU_CUAS) open + clean hip-fire hide!
    player selectWeapon "MDU_Launcher_CUAS";
    sleep 1.4;
    player switchCamera "GUNNER";
    sleep 0.4;
    private _optDisp = uiNamespace getVariable ["MDU_CuasOptics_Display", displayNull];
    private _optOpenOk = (!isNull _optDisp) && {_optDisp getVariable ["mdu_cuasOpticsShown", false]};
    player switchCamera "INTERNAL";
    sleep 0.3;
    private _optHideOk = (isNull _optDisp) || {!(_optDisp getVariable ["mdu_cuasOpticsShown", true])};

    ["G05_CUAS_Launcher_All3Canisters", _startZero && {_cluCharged} && {_dumbVz < 4} && {_microKilled} && {_empJammed} && {_swarmKilledBoth} && {_gimbalRealistic} && {_optOpenOk} && {_optHideOk}, format ["clu=%1->%2 dumbVz=%3 micro=%4 emp=%5 swarm2x=%6 gimbal70=%7 optics=%8/%9", _startZero, _cluCharged, round _dumbVz, _microKilled, _empJammed, _swarmKilledBoth, _gimbalRealistic, _optOpenOk, _optHideOk]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // G06: ANTI-DRONE FIREARMS, MAGAZINE WELLS & FRAG-12 HEDP BALLISTICS!
    // -------------------------------------------------------------------------
    private _wellTests = [
        ["gm_hk512_ris_wud",    ["MDU_7Rnd_12GA_CUAS_Tungsten","MDU_7Rnd_12GA_CUAS_Flak","MDU_7Rnd_12GA_CUAS_FlakLR","MDU_7Rnd_12GA_CUAS_Slug","MDU_7Rnd_12GA_CUAS_FRAG12"]],
        ["sgun_aa40_lxWS",      ["MDU_20Rnd_12GA_CUAS_Tungsten","MDU_20Rnd_12GA_CUAS_Flak","MDU_20Rnd_12GA_CUAS_FlakLR","MDU_20Rnd_12GA_CUAS_Slug","MDU_20Rnd_12GA_CUAS_FRAG12"]],
        ["arifle_AKM_F",        ["MDU_30Rnd_762x39_CUAS_Shot","MDU_30Rnd_762x39_CUAS_Shot_Yel","MDU_30Rnd_762x39_CUAS_Shot_Grn","MDU_30Rnd_762x39_CUAS_Shot_Wht","MDU_30Rnd_762x39_CUAS_Mix"]],
        ["arifle_AKS_F",        ["MDU_30Rnd_545x39_CUAS_Shot","MDU_30Rnd_545x39_CUAS_Mix"]],
        ["arifle_SPAR_01_blk_F",["MDU_30Rnd_556x45_CUAS_Shot","MDU_30Rnd_556x45_CUAS_Mix"]],
        ["arifle_MX_Black_F",   ["MDU_30Rnd_65x39_CUAS_Shot","MDU_30Rnd_65x39_CUAS_Mix"]]
    ];
    private _wellsOk = true;
    private _wellFail = "";
    {
        _x params ["_w", "_mags"];
        if (isClass (configFile >> "CfgWeapons" >> _w)) then {
            private _compat = ([_w] call CBA_fnc_compatibleMagazines) apply {toLower _x};
            {
                if !((toLower _x) in _compat) then {_wellsOk = false; _wellFail = format ["%1 missing %2", _w, _x];};
            } forEach _mags;
        };
    } forEach _wellTests;

    // Live FRAG-12 HEDP impact ballistics: UGV takes real damage, T-100 MBT takes 0 hull damage!
    private _bUgv = ["LAB", "O_UGV_01_rcws_F", _f getPos [30, 0],   sideEmpty, 0, 5] call MDU_SC_spawnGroundObj;
    private _bMbt = ["LAB", "O_MBT_02_cannon_F", _f getPos [30, 180], sideEmpty, 0, 7] call MDU_SC_spawnGroundObj;
    sleep 1.9;
    for "_k" from 1 to 3 do {
        private _fr1 = createVehicle ["MDU_Ammo_12GA_FRAG12", (getPosATL _bUgv) vectorAdd [0, -8, 1.1], [], 0, "CAN_COLLIDE"];
        _fr1 setVelocity [0, 320, 0];
        private _fr2 = createVehicle ["MDU_Ammo_12GA_FRAG12", (getPosATL _bMbt) vectorAdd [0, -10, 1.5], [], 0, "CAN_COLLIDE"];
        _fr2 setVelocity [0, 320, 0];
        sleep 0.25;
    };
    sleep 0.5;
    private _ugvDmg = damage _bUgv;
    private _mbtHull = _bMbt getHitPointDamage "HitHull";
    ["G06_MagWells_And_Frag12Ballistics", _wellsOk && {_ugvDmg > 0.15} && {alive _bMbt} && {_mbtHull < 0.05}, format ["wells=%1 (%2) ugvDmg=%3 mbtHull=%4", _wellsOk, _wellFail, _ugvDmg, _mbtHull]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // G07: SWARM COMMAND PANEL (Right Ctrl + O), 5 TARGET FILTERS & HARD STRIKE!
    // -------------------------------------------------------------------------
    ["KIT_5_COMMANDER"] call MDU_SC_fnc_equipKit;
    private _fD = ["LAB", "B_Crocus_AT", west, _f getPos [40, 270], 40, "BLITZ", _f, 140, 450, "ALL"] call MDU_SC_spawnDrone;
    private _oInf = ["LAB", east, _f getPos [60, 90], 2, "HOLD", _f] call MDU_SC_spawnSquad;
    _oInf setCombatMode "BLUE";
    private _oTnk = ["LAB", "O_MBT_02_cannon_F", _f getPos [110, 90], east, 270, 7] call MDU_SC_spawnGroundObj;
    (group driver _oTnk) setCombatMode "BLUE";
    private _oDrn = ["LAB", "O_UAV_01_F", east, _f getPos [125, 65], 65, "SCOUT", _f, 80, 300, "ALL", false, true] call MDU_SC_spawnDrone;
    sleep 0.6;

    _fD setVariable ["mdu_ai_targetMask", [false, false, true, false, false], true];
    private _pickTank = [_fD, west, 450, "ALL", false] call MDU_fnc_aiFindTarget;
    _fD setVariable ["mdu_ai_targetMask", [false, false, false, false, true], true];
    private _pickDrone = [_fD, west, 450, "ALL", false] call MDU_fnc_aiFindTarget;

    // Test STRIKE_HARD transit gate (> 110m -> transitOnly=true) + empty tight hover (<= 110m -> rad=24)!
    [_fD, "STRIKE_HARD", player, _f getPos [450, 0]] call MDU_fnc_issueDroneOrder;
    ([_fD, getPosASL _fD, 180] call MDU_fnc_aiGetAnchor) params ["", "", "", "", "_trFar"];
    [_fD, "STRIKE_HARD", player, getPosASL _fD] call MDU_fnc_issueDroneOrder;
    ([_fD, getPosASL _fD, 180] call MDU_fnc_aiGetAnchor) params ["", "_radArr", "", "", "_trArr"];

    // Open clickable Swarm Command Panel dialog (IDD 94707) & capture full-window screenshot!
    hintSilent "";
    [] call MDU_fnc_openDroneCommand;
    sleep 0.5;
    private _panelOpen = !isNull (findDisplay 94707);
    diag_log "[QA_SNAP] qa_04_swarm_command_panel.png";
    sleep 1.6;
    if (_panelOpen) then {closeDialog 0;};

    ["G07_SwarmPanel_5Filters_HardStrike", (_pickTank isEqualTo _oTnk) && {_pickDrone isEqualTo _oDrn} && {_trFar} && {!_trArr} && {_radArr == 24} && {_panelOpen}, format ["pickTank=%1 pickDrone=%2 trFar=%3 radArr=%4 panel=%5", typeOf _pickTank, typeOf _pickDrone, _trFar, _radArr, _panelOpen]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // G08: ALL 12/12 EDEN/ZEUS MODULES LIVE INVOCATION!
    // -------------------------------------------------------------------------
    private _modClasses = [
        "MDU_Module_GiveDetector", "MDU_Module_FiberOptic", "MDU_Module_RegisterDrone",
        "MDU_Module_StaticJammer", "MDU_Module_DroneAI", "MDU_Module_UAVOperator",
        "MDU_Module_DroneSpawner", "MDU_Module_DroneAlarm", "MDU_Module_CRAM",
        "MDU_Module_EWSpecialist", "MDU_Module_LaserTurret", "MDU_Module_DroneNet"
    ];
    private _modCfgOk = (_modClasses findIf {!isClass (configFile >> "CfgVehicles" >> _x)}) < 0;

    private _lgGrp = createGroup sideLogic;
    private _lg = _lgGrp createUnit ["Logic", _f, [], 0, "NONE"];
    private _mGrp = createGroup [west, true];
    private _mMan = _mGrp createUnit ["B_Soldier_F", _f getPos [12, 0], [], 0, "NONE"];
    private _mDrn = ["LAB", "O_UAV_01_F", east, _f getPos [50, 90], 45, "SCOUT", _f, 90, 300, "ALL"] call MDU_SC_spawnDrone;
    // Place DroneAI module target 240m away (well outside _mVeh's 120m static jammer bubble!)
    private _mAiDrn = createVehicle ["O_UAV_01_F", _f getPos [240, 110], [], 0, "FLY"];
    createVehicleCrew _mAiDrn;
    _mAiDrn setPosATL ((_f getPos [240, 110]) vectorAdd [0, 0, 45]);
    ["LAB", [_mAiDrn] + (crew _mAiDrn), [group driver _mAiDrn], []] call MDU_SC_track;
    private _mVeh = ["LAB", "B_MRAP_01_F", _f getPos [20, 180], west, 0, 6] call MDU_SC_spawnGroundObj;
    private _mPole = ["LAB", "Land_Loudspeakers_F", _f getPos [14, 270], sideEmpty, 0, 3] call MDU_SC_spawnGroundObj;
    private _mCram = ["LAB", "B_AAA_System_01_F", _f getPos [24, 300], west, 0, 7] call MDU_SC_spawnGroundObj;
    private _mHel = ["LAB", "B_Radar_System_01_F", _f getPos [24, 60], west, 0, 7] call MDU_SC_spawnGroundObj;
    private _mOpG = createGroup [east, true];
    private _mOp = _mOpG createUnit ["O_Soldier_F", _f getPos [35, 130], [], 0, "NONE"];
    private _mEw = _mOpG createUnit ["O_Soldier_SL_F", _f getPos [38, 150], [], 0, "NONE"];
    ["LAB", [_lg, _mMan, _mOp, _mEw], [_lgGrp, _mGrp, _mOpG], []] call MDU_SC_track;

    _lg setVariable ["GiveSpectrumDevice", true];
    _lg setVariable ["GiveJammerBag", true];
    _lg setVariable ["SpawnerMode", "TRAINING"];
    _lg setVariable ["DronesPerWave", 1];
    _lg setVariable ["WaveCount", 1];
    _lg setVariable ["RespawnTraining", false];
    private _uavPreSp = +allUnitsUAV;
    [_lg, [_mMan], true] call MDU_fnc_moduleGiveDetector;
    [_lg, [_mDrn], true] call MDU_fnc_moduleFiberOptic;
    [_lg, [_mVeh], true] call MDU_fnc_moduleRegisterDrone;
    [_lg, [_mVeh], true] call MDU_fnc_moduleStaticJammer;
    [_lg, [_mAiDrn], true] call MDU_fnc_moduleDroneAI;
    [_lg, [_mPole], true] call MDU_fnc_moduleDroneAlarm;
    [_lg, [_mCram], true] call MDU_fnc_moduleCRAM;
    [_lg, [_mHel], true] call MDU_fnc_moduleLaserTurret;
    [_lg, [_mOp], true] call MDU_fnc_moduleUAVOperator;
    [_lg, [_mEw], true] call MDU_fnc_moduleEWSpecialist;
    [_lg, [], true] call MDU_fnc_moduleDroneSpawner;
    _lg setVariable ["NetState", "INTACT"];
    [_lg, [_mPole], true] call MDU_fnc_moduleDroneNet;
    sleep 1.2;
    private _spNew = (allUnitsUAV - _uavPreSp) select {alive _x};
    {["LAB", [_x] + (crew _x), [group driver _x], []] call MDU_SC_track;} forEach _spNew;

    private _mJamOn = (_mVeh getVariable ["mdu_jammerState", [false]]) param [0, false];
    private _mEffectsOk =
        ("MDU_DroneDetector" in (items _mMan)) &&
        {_mDrn getVariable ["mdu_isFiberOptic", false]} &&
        {_mVeh getVariable ["mdu_isDrone", false]} &&
        {_mJamOn} &&
        {_mAiDrn getVariable ["mdu_ai_running", false]} &&
        {!(_spNew isEqualTo [])} &&
        {_mCram getVariable ["mdu_cram_running", false]} &&
        {_mHel getVariable ["mdu_hel_running", false]} &&
        {_mEw getVariable ["mdu_ew_specActive", false]} &&
        {_mPole getVariable ["mdu_isDroneNet", false]};

    ["G08_All12Modules_LiveInvoke", _modCfgOk && {_mEffectsOk}, format ["cfg12=%1 det=%2 fo=%3 reg=%4 jam=%5 ai=%6 sp=%7 cram=%8 hel=%9 ew=%10 net=%11", _modCfgOk, ("MDU_DroneDetector" in (items _mMan)), _mDrn getVariable ["mdu_isFiberOptic", false], _mVeh getVariable ["mdu_isDrone", false], _mJamOn, _mAiDrn getVariable ["mdu_ai_running", false], count _spNew, _mCram getVariable ["mdu_cram_running", false], _mHel getVariable ["mdu_hel_running", false], _mEw getVariable ["mdu_ew_specActive", false], _mPole getVariable ["mdu_isDroneNet", false]]] call _chk;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.6;

    // -------------------------------------------------------------------------
    // G09: VISUAL SHOWCASE SCREENSHOTS — HEL LASER (DAY + NVG) & PVP STATIC OVERLAY!
    // -------------------------------------------------------------------------
    sleep 2.2; // Let previous explosion smoke clear completely
    private _helV = ["LAB", "B_Radar_System_01_F", _f, west, 45, 7] call MDU_SC_spawnGroundObj;
    [_helV, 700, 4, 15.0, "DRONES"] call MDU_fnc_startLaserTurret;
    private _foV = ["LAB", "O_Crocus_AP", east, _f getPos [115, 45], 40, "SCOUT", _f getPos [115, 45], 18, 350, "ALL", true] call MDU_SC_spawnDrone;
    private _hpV = getPosATL _helV;
    private _camH = "camera" camCreate (_hpV getPos [38, 125] vectorAdd [0, 0, 9]);
    _camH cameraEffect ["internal", "back"];
    waitUntil {sleep 0.1; ((_helV getVariable ["mdu_laser_beam", [false]]) param [0, false])};
    private _midV = (_hpV vectorAdd (getPosATL _foV)) vectorMultiply 0.5;
    _camH camSetTarget _midV;
    _camH camSetFov 0.85;
    _camH camCommit 0;
    hintSilent "";
    sleep 0.5;
    diag_log "[QA_SNAP] qa_05_hel_laser_oregon_day.png";
    sleep 1.6;
    // Dramatic Oregon blue-hour twilight (20:30) — HEL crimson beam glows vividly against dark pines!
    setDate [2035, 6, 24, 20, 30];
    _midV = (_hpV vectorAdd (getPosATL _foV)) vectorMultiply 0.5;
    _camH camSetTarget _midV;
    _camH camCommit 0;
    sleep 0.7;
    diag_log "[QA_SNAP] qa_06_hel_laser_oregon_nvg.png";
    sleep 1.6;
    _camH cameraEffect ["terminate", "back"];
    camDestroy _camH;
    ["LAB", true] call MDU_SC_cleanup;
    ["GEAR", "TIME_DAY"] call MDU_SC_fnc_handleRequest;

    // PvP RF Static Overlay screenshot (actual 2D RF LINK SEVERED / NO SIGNAL HUD!)
    [objNull, 1.0, "SEVERED", "EMP"] call MDU_fnc_onJamInterference;
    sleep 0.25;
    diag_log "[QA_SNAP] qa_07_pvp_rf_static_eject.png";
    sleep 2.0;

    // -------------------------------------------------------------------------
    // G10: SHOWCASE STATIONS COMPLETE SWEEP (Base + Skeet + Battle Overlook + Clean Reset!)
    // -------------------------------------------------------------------------
    ["GEAR", "ADMIN_STATS"] call MDU_SC_fnc_handleRequest;
    ["SKEET", "SKEET_ALL_LAYERS"] call MDU_SC_fnc_handleRequest;
    sleep 1.5;
    private _skAll = count MDU_SC_skeetObjs;
    ["SKEET", "RESET"] call MDU_SC_fnc_handleRequest;
    ["CHAOS", "CHAOS_09_LASER_FOB"] call MDU_SC_fnc_handleRequest;
    sleep 11.5;
    private _chOv = missionNamespace getVariable ["MDU_SC_activeBattleOverlook", []];
    private _chFlagExisted = !isNull (missionNamespace getVariable ["MDU_Chaos_ReturnFlag", objNull]);
    ["CHAOS", "RESET"] call MDU_SC_fnc_handleRequest;
    sleep 1.0;
    private _resetClean = (count MDU_SC_labObjs == 0) && {count MDU_SC_skeetObjs == 0} && {count MDU_SC_chaosObjs == 0} && {(missionNamespace getVariable ["MDU_SC_activeBattleOverlook", []]) isEqualTo []};
    ["G10_ShowcaseStations_And_AtomicReset", (_skAll >= 8) && {!(_chOv isEqualTo [])} && {_chFlagExisted} && {_resetClean}, format ["skeetAll=%1 overlook=%2 flag=%3 resetClean=%4 fps=%5", _skAll, !(_chOv isEqualTo []), _chFlagExisted, _resetClean, round diag_fps]] call _chk;

    // -------------------------------------------------------------------------
    // G11: DISPOSABLE ANTI-DRONE NET TUBE (35m) — Unique Model, Real Gravity Arc, ACE Throw & Fiber Catch!
    // -------------------------------------------------------------------------
    ["KIT_1_FRONTLINE"] call MDU_SC_fnc_equipKit;
    private _hasNetMag = "MDU_NetLauncher_Tube" in (magazines player);
    private _throwMuzOk = "MDU_NetLauncher_Muzzle" in (getArray (configFile >> "CfgWeapons" >> "Throw" >> "muzzles"));
    private _netModelOk = ((toLower (getText (configFile >> "CfgAmmo" >> "MDU_Ammo_NetLauncher" >> "model"))) find "flare_yellow") >= 0;

    // Spawn real Fiber-Optic O_Crocus_AP hovering 22m north-east of player at 7m AGL
    private _pPos = getPosATL player;
    private _netTgt = ["LAB", "O_Crocus_AP", east, _pPos getPos [22, 55], 7] call MDU_SC_spawnHoverTarget;
    _netTgt setVariable ["mdu_isFiberOptic", true, true];
    _netTgt setVariable ["mdu_trainingSafe", false, true];
    sleep 0.5;

    // 1) Side-view real-gravity arc check: fire a clean unblocked net toward open sky (135 deg) & capture late falling tilt!
    private _sideDir = vectorNormalized [sin 135, cos 135, 0.34];
    private _sideOrig = (eyePos player) vectorAdd [0, 0, 0.35];
    private _camSide = "camera" camCreate ((_pPos getPos [19, 210]) vectorAdd [0, 0, 5.2]);
    _camSide cameraEffect ["internal", "back"];
    _camSide camSetTarget ((_pPos getPos [22, 135]) vectorAdd [0, 0, 3.8]);
    _camSide camSetFov 0.88;
    _camSide camCommit 0;
    hintSilent "";
    [player, _sideOrig, _sideDir, objNull] call MDU_fnc_fireNetLauncher;
    sleep 1.25;
    diag_log "[QA_SNAP] qa_09_net_gravity_arc.png";
    sleep 0.6;
    _camSide cameraEffect ["terminate", "back"];
    camDestroy _camSide;

    // 2) Aimed shot at Fiber-Optic Crocus + ACE Advanced Throwing hook check!
    private _oNet = (eyePos player) vectorAdd [0, 0, 0.05];
    private _dNet = vectorNormalized ((getPosASL _netTgt) vectorDiff _oNet);
    private _camN = "camera" camCreate ((_pPos getPos [4.2, 210]) vectorAdd [0, 0, 2.3]);
    _camN cameraEffect ["internal", "back"];
    _camN camSetTarget ((getPosATL _netTgt) vectorAdd [0, 0, -1.0]);
    _camN camSetFov 0.72;
    _camN camCommit 0;
    sleep 0.25;

    private _fakeProj = createVehicle ["MDU_Ammo_NetLauncher", _pPos vectorAdd [0, 0, 1.4], [], 0, "CAN_COLLIDE"];
    ["ace_firedPlayer", [player, "Throw", "MDU_NetLauncher_Muzzle", "MDU_NetLauncher_Muzzle", "MDU_Ammo_NetLauncher", "MDU_NetLauncher_Tube", _fakeProj]] call CBA_fnc_localEvent;
    sleep 0.08;
    private _projDeleted = isNull _fakeProj;
    sleep 0.28;
    [player, _oNet, _dNet, objNull] call MDU_fnc_fireNetLauncher;
    sleep 0.28;
    diag_log "[QA_SNAP] qa_08_net_launcher_3d.png";
    sleep 1.4;
    private _netCaught = (_netTgt getVariable ["mdu_jammed", false]) || {!alive _netTgt};
    _camN cameraEffect ["terminate", "back"];
    camDestroy _camN;
    ["LAB", true] call MDU_SC_cleanup;

    ["G11_NetLauncher_3D_ACE_FiberCatch", _hasNetMag && {_throwMuzOk} && {_netModelOk} && {_projDeleted} && {_netCaught}, format ["mag=%1 muz=%2 mdl=%3 projDel=%4 foCaught=%5", _hasNetMag, _throwMuzOk, _netModelOk, _projDeleted, _netCaught]] call _chk;

    // -------------------------------------------------------------------------
    // G12: MDU AR VISOR SOFT RF PROBABILITY HALOS & MAGENTA JAMMER WAVES!
    // -------------------------------------------------------------------------
    ["KIT_2_SPOTTER"] call MDU_SC_fnc_equipKit;
    player setPosATL _p0;
    player setDir 85;
    player switchCamera "INTERNAL";
    mdu_det_scnPings = createHashMap;
    private _rfDrn1 = ["LAB", "O_Crocus_AP", east, _p0 getPos [62, 68], 18] call MDU_SC_spawnHoverTarget;
    private _rfDrn2 = ["LAB", "O_Tura_UAV_02_IED_lxWS", east, _p0 getPos [66, 102], 22] call MDU_SC_spawnHoverTarget;
    private _foSkip = ["LAB", "O_Crocus_AP", east, _p0 getPos [55, 85], 20] call MDU_SC_spawnHoverTarget;
    _foSkip setVariable ["mdu_isFiberOptic", true, true];
    private _arJamSrc = ["LAB", "O_MRAP_02_F", _p0 getPos [132, 86], sideEmpty, 270, 6] call MDU_SC_spawnGroundObj;
    [_arJamSrc, 60, true, east] call MDU_fnc_registerStaticJammer;

    sleep 1.4;
    private _softArr = missionNamespace getVariable ["mdu_det_arSoftRf", []];
    private _softRfCnt = {!(_x select 3)} count _softArr;
    private _softJamCnt = {(_x select 3)} count _softArr;
    private _foSkippedOk = (_softArr findIf {(_x select 0) isEqualTo _foSkip}) < 0;
    hintSilent "";
    diag_log "[QA_SNAP] qa_10_ar_soft_rf_waves.png";
    sleep 1.6;
    ["LAB", true] call MDU_SC_cleanup;

    ["G12_AR_Visor_SoftRF_And_JammerWaves", (_softRfCnt >= 2) && {_softJamCnt >= 1} && {_foSkippedOk}, format ["rfHalos=%1 jamWaves=%2 foInvisible=%3", _softRfCnt, _softJamCnt, _foSkippedOk]] call _chk;

    // -------------------------------------------------------------------------
    // G13: 40mm HIGH-TECH UGL SUITE — KIT 6, DRONE40 (RECON/HE/JAM) & PIKE SAL LASER STRIKE!
    // -------------------------------------------------------------------------
    ["KIT_6_GL_HITECH"] call MDU_SC_fnc_equipKit;
    private _glWpn = primaryWeapon player;
    private _glMuz = (getArray (configFile >> "CfgWeapons" >> _glWpn >> "muzzles")) param [1, "EGLM"];
    private _glCompat = (compatibleMagazines [_glWpn, _glMuz]) apply {toLower _x};
    private _glFitOk = (["mdu_1rnd_40mm_drone40_recon","mdu_1rnd_40mm_drone40_he","mdu_1rnd_40mm_drone40_jammer","mdu_1rnd_40mm_pike_sal"] findIf {!(_x in _glCompat)}) < 0;
    private _glCrateOk = (count (nearestObjects [[224.2, 5763.8, 0], ["Box_NATO_WpsLaunch_F"], 6])) > 0;

    // Unfold Drone40 Recon & Airborne 65m Jammer live in Oregon
    private _uavPreG13 = +allUnitsUAV;
    [player, "RECON",  (getPosASL player) vectorAdd [0, 35, 42], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    [player, "JAMMER", (getPosASL player) vectorAdd [30, 35, 42], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    sleep 0.7;
    private _d40G13 = (allUnitsUAV - _uavPreG13) select {alive _x && {_x getVariable ["mdu_isDrone40", false]}};
    {["LAB", [_x] + (crew _x), [group driver _x], []] call MDU_SC_track;} forEach _d40G13;
    private _d40SpawnOk = (count _d40G13 >= 2);

    // Live 40mm Pike SAL off-axis laser strike onto an OPFOR MRAP 210m away!
    private _pkTgt = ["LAB", "O_MRAP_02_F", _p0 getPos [210, 96], sideEmpty, 270, 6] call MDU_SC_spawnGroundObj;
    sleep 1.8; // past spawn allowDamage grace period
    private _pkLas = createVehicle ["LaserTargetW", (getPosATL _pkTgt) vectorAdd [0, 0, 0.8], [], 0, "CAN_COLLIDE"];
    _pkLas setPosASL ((getPosASL _pkTgt) vectorAdd [0, 0, 0.65]);
    ["LAB", [_pkLas], [], []] call MDU_SC_track;

    // Fire Pike soft-launch aimed 12 deg LEFT (dir 84) -> must curve right onto LaserTargetW at dir 96!
    private _pkO = (eyePos player) vectorAdd [sin 84 * 2, cos 84 * 2, 0.5];
    private _pkSh = createVehicle ["MDU_Ammo_40mm_Pike_Launch", ASLToAGL _pkO, [], 0, "CAN_COLLIDE"];
    _pkSh setPosASL _pkO;
    _pkSh setVelocity [sin 84 * 52, cos 84 * 52, 3.0];
    [player, _pkSh] call MDU_fnc_launchPikeMissile;

    private _pkT13 = diag_tickTime + 5.5;
    waitUntil {sleep 0.15; ((damage _pkTgt) >= 0.08) || {diag_tickTime > _pkT13}};
    sleep 0.25;
    private _pkHits13 = (getAllHitPointsDamage _pkTgt) param [2, [0]];
    private _pkMax13 = if !(_pkHits13 isEqualTo []) then {selectMax _pkHits13} else {0};
    private _pkOk13 = ((player getVariable ["mdu_pike_lastGuided", [false]]) param [0, false]) && {(damage _pkTgt) >= 0.08} && {_pkMax13 >= 0.40};
    ["LAB", true] call MDU_SC_cleanup;

    ["G13_40mm_Drone40_Pike_And_GlCrate", _glFitOk && {_glCrateOk} && {_d40SpawnOk} && {_pkOk13}, format ["wpn=%1 fit=%2 crate=%3 d40=%4 pikeHit=%5(dmg=%6,hitPt=%7)", _glWpn, _glFitOk, _glCrateOk, count _d40G13, _pkOk13, round ((damage _pkTgt) * 100) / 100, round (_pkMax13 * 100) / 100]] call _chk;

    // -------------------------------------------------------------------------
    // G14: PHYSICAL UI CLICKABLE ROSTER + HIJACK BLUE AR TAG FLIP + NO-WALLHACK SCOUT +
    //      DE-CHEATED DAZZLER (0 RF + 100m INF BLIND) + BABA YAGA PELICAN vs TURA VISUALS!
    // -------------------------------------------------------------------------
    ["KIT_5_COMMANDER"] call MDU_SC_fnc_equipKit;
    player setPosATL _p0;
    player setDir 85;
    player switchCamera "INTERNAL";
    mdu_det_scnPings = createHashMap;
    mdu_det_arScoutPings = [];

    // 1) Hijack previously RED-tagged OPFOR drone -> AR tag MUST flip from "OPFOR" -> "BLUFOR" on frame 0!
    private _hjDrn = ["LAB", "O_Crocus_AP", east, _p0 getPos [55, 85], 24] call MDU_SC_spawnHoverTarget;
    private _hjKey = if (isMultiplayer) then {netId _hjDrn} else {str _hjDrn};
    if (_hjKey == "" || {_hjKey == "0:0"}) then {_hjKey = str _hjDrn;};
    mdu_det_scnPings set [_hjKey, [_hjDrn, diag_tickTime + 120, "OPFOR", [1, 0.34, 0.28, 1], "Crocus AP", "FPV", "FPV"]];
    [_hjDrn, player] call MDU_fnc_hijackDroneServer;
    private _hjWait = diag_tickTime + 4.5;
    waitUntil {sleep 0.15; ((side group _hjDrn) isEqualTo west) || {diag_tickTime > _hjWait}};
    sleep 0.45;
    private _tagAfter = mdu_det_scnPings getOrDefault [_hjKey, []];
    private _tagFlippedBlue = (!(_tagAfter isEqualTo [])) && {((_tagAfter select 2) == "BLUFOR")};

    // 2) Scout ground infantry spot MUST go into ephemeral static mdu_det_arScoutPings (NOT live wallhack scnPings!)
    private _scInfG = createGroup [east, true];
    private _scInf = _scInfG createUnit ["O_Soldier_F", _p0 getPos [75, 110], [], 0, "NONE"];
    ["LAB", [_scInf], [_scInfG], []] call MDU_SC_track;
    private _preScnCnt = count mdu_det_scnPings;
    [_scInf, _hjDrn, "OPFOR", [1, 0.34, 0.28, 1], "Rifleman", "INF", "INF", 24, 1500] call MDU_fnc_receiveSharedArTag;
    private _noInfWallhack = (count mdu_det_scnPings == _preScnCnt) && {(count mdu_det_arScoutPings) >= 1};

    // 3) Connected-terminal drone stays running AI + Physical UI click on clickable roster rows!
    private _rD2 = ["LAB", "B_UAV_02_lxWS", west, _p0 getPos [70, 65], 32, "SKIRMISH", _p0, 120, 350, "ALL"] call MDU_SC_spawnDrone;
    private _rD3 = ["LAB", "B_UAV_01_F",    west, _p0 getPos [85, 105], 45, "SCOUT",    _p0, 120, 400, "ALL"] call MDU_SC_spawnDrone;
    sleep 0.5;
    player connectTerminalToUAV _hjDrn;
    [_hjDrn, "ESCORT", player, objNull] call MDU_fnc_issueDroneOrder;
    sleep 0.55;
    private _connStillRunning = (_hjDrn getVariable ["mdu_ai_running", false]) && {((getConnectedUAV player) isEqualTo _hjDrn)};

    hintSilent "";
    mdu_cmd_targetMask = [true, true, false, true, true];
    [] call MDU_fnc_openDroneCommand;
    sleep 0.4;
    private _cmdD = findDisplay 94707;
    private _row1Ok = (!isNull _cmdD) && {!isNull (_cmdD displayCtrl 94815)} && {!isNull (_cmdD displayCtrl 94816)};
    private _clickedRowOk = false;
    private _clickedMaskOk = false;
    if (_row1Ok) then {
        private _preSel = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
        (_cmdD displayCtrl 94816) ctrlActivate true; // Full user-click simulation on row #2!
        sleep 0.25;
        private _postSel = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
        _clickedRowOk = (!isNull _postSel) && {!(_postSel isEqualTo _preSel)} && {!(missionNamespace getVariable ["mdu_cmd_uiAllSwarm", true])};
        // Full user-click simulation on Heavy Armor filter button (94832) for selected drone!
        (_cmdD displayCtrl 94832) ctrlActivate true;
        sleep 0.25;
        private _mPost = _postSel getVariable ["mdu_ai_targetMask", []];
        _clickedMaskOk = (!(_mPost isEqualTo [])) && {(_mPost param [2, false])};
    };
    diag_log "[QA_SNAP] qa_11_clickable_swarm_panel.png";
    sleep 1.4;
    if (!isNull (findDisplay 94707)) then {closeDialog 0;};
    player connectTerminalToUAV objNull;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // 4) Macro close-up visual check: AL-6 Pelican (O_UAV_06_F) carrying 1x 14kg olive ordnance charge visibly slung between landing skids!
    private _pel14 = ["LAB", "O_UAV_06_F",            east, _p0 getPos [14, 85], 25, "DROPPER", _p0 getPos [14, 85], 20, 50, "ALL", false, true, false, "MDU_BUNKER_14KG"] call MDU_SC_spawnDrone;
    private _tur14 = ["LAB", "O_Tura_UAV_02_IED_lxWS",east, _p0 getPos [14, 95], 25, "DROPPER", _p0 getPos [14, 95], 20, 50, "ALL", false, true, false, "MDU_BUNKER_14KG"] call MDU_SC_spawnDrone;
    sleep 0.65;
    private _tura40Stripped = (count (magazines _tur14)) == 0;
    private _pelB = _pel14 getVariable ["mdu_dropper_carriedBomb", objNull];
    private _turB = _tur14 getVariable ["mdu_dropper_carriedBomb", objNull];
    private _pelBombOk = (!isNull _pelB) && {(_pelB distance _pel14) < 1.5} && {!isNull _turB} && {(_turB distance _tur14) < 1.5};
    private _pelP = (_p0 getPos [14, 85]) vectorAdd [0, 0, 6.0];
    _pel14 setPosATL _pelP; _pel14 setDir 270; _pel14 setVectorUp [0, 0, 1]; _pel14 setVelocity [0, 0, 0];
    sleep 0.08;
    _pel14 enableSimulation false; _tur14 enableSimulation false;
    private _cam14 = "camera" camCreate (getPosATL _pel14);
    _cam14 cameraEffect ["internal", "back"];
    _cam14 camSetTarget _pel14;
    _cam14 camSetRelPos [0.6, 2.8, -0.45];
    _cam14 camSetFov 0.62;
    _cam14 camCommit 0;
    hintSilent "";
    sleep 0.4;
    screenshot "qa_12_baba_yaga_pelican_vs_tura.png";
    sleep 0.9;
    diag_log "[QA_SNAP] qa_12_baba_yaga_pelican_vs_tura.png";
    sleep 1.2;
    _pel14 enableSimulation true; _tur14 enableSimulation true;
    _cam14 cameraEffect ["terminate", "back"];
    camDestroy _cam14;
    ["LAB", true] call MDU_SC_cleanup;
    sleep 0.5;

    // 5) De-Cheated Optical Laser Dazzler (0 RF scan, LCD=532.0, emerald light-field cone + 100m AI infantry blind!) + Anti-Drone Net visual!
    ["KIT_3_JAMMER"] call MDU_SC_fnc_equipKit;
    player selectWeapon "MDU_EW_Gun";
    player addHandgunItem "MDU_Antenna_Dazzler";
    private _dzInfG = createGroup [east, true];
    private _dzInf = _dzInfG createUnit ["O_Soldier_F", _p0 getPos [38, 85], [], 0, "CAN_COLLIDE"];
    _dzInf setDir 265;
    _dzInf setSkill ["aimingAccuracy", 0.65];
    doStop _dzInf;
    _dzInfG setCombatMode "BLUE";
    private _dzNet = createVehicle ["CamoNet_BLUFOR_big_F", _p0 getPos [38, 85], [], 0, "CAN_COLLIDE"];
    _dzNet setPosATL (_p0 getPos [38, 85]);
    ["LAB", [_dzInf, _dzNet], [_dzInfG], []] call MDU_SC_track;

    player setDir 85;
    // Real fn_drawLasers3D schema: [active, kind, targetObj, heat, maxLen]
    player setVariable ["mdu_laser_beam", [true, "DAZZLER", _dzInf, 0.75, 300], true];
    [_dzInf, player, 2.5] call MDU_fnc_dazzleUnitLocal;
    mdu_ew_lastScanMhz = 0;
    [] call MDU_fnc_updateSpectrumDevice;
    private _dazNoRf = (missionNamespace getVariable ["mdu_ew_lastScanMhz", 0]) == 0;
    private _dazBlindOk = (_dzInf skill "aimingAccuracy") < 0.30;
    private _cam13 = "camera" camCreate ((_p0 getPos [4.5, 225]) vectorAdd [0, 0, 2.6]);
    _cam13 cameraEffect ["internal", "back"];
    _cam13 camSetTarget ((getPosATL _dzNet) vectorAdd [0, 0, 1.6]);
    _cam13 camSetFov 0.78;
    _cam13 camCommit 0;
    hintSilent "";
    sleep 0.45;
    diag_log "[QA_SNAP] qa_13_dazzler_lightfield_and_nets.png";
    sleep 1.4;
    player setVariable ["mdu_laser_beam", [false], true];
    _cam13 cameraEffect ["terminate", "back"];
    camDestroy _cam13;
    ["LAB", true] call MDU_SC_cleanup;

    ["G14_HijackTag_ClickableUI_DazzlerNoRF_BabaYaga", _tagFlippedBlue && {_noInfWallhack} && {_connStillRunning} && {_clickedRowOk} && {_clickedMaskOk} && {_tura40Stripped} && {_pelBombOk} && {_dazNoRf} && {_dazBlindOk}, format ["blueTag=%1 noWallhack=%2 connAI=%3 clickRow=%4 clickMask=%5 turaStrip=%6 pelBomb=%7 dazNoRf=%8 dazBlind=%9", _tagFlippedBlue, _noInfWallhack, _connStillRunning, _clickedRowOk, _clickedMaskOk, _tura40Stripped, _pelBombOk, _dazNoRf, _dazBlindOk]] call _chk;

    diag_log format ["[QA_GEAR] DONE | PASS=%1 | FAIL=%2 | FPS=%3", _pass, _fail, round diag_fps];
    sleep 0.5;
    endMission "END1";
};
"""


def run_suite(name: str, tag: str, sqf_code: str, timeout_s: int = 380) -> tuple[int, int, int]:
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
        f'-name=QA_{name}',
        f'-autotest={cfg}',
        '-nosplash', '-skipIntro', '-noPause',
        '-window', '-x=1280', '-y=720', '-world=empty',
    ]
    print(f'\n[{tag}] Launching live 23-mod LowTac Arma 3 QA suite ({name})...')
    proc = subprocess.Popen(cmd, cwd=str(ARMA3))

    t0 = time.time()
    rpt_file = None
    done = False
    snapped: set[str] = set()
    while time.time() - t0 < timeout_s:
        rpts = sorted(prof.glob('*.rpt'), key=lambda p: p.stat().st_mtime, reverse=True)
        if rpts:
            rpt_file = rpts[0]
            txt = rpt_file.read_text(encoding='utf-8', errors='replace')
            for line in txt.splitlines():
                if '[QA_SNAP] ' in line:
                    fname = line.split('[QA_SNAP] ', 1)[1].strip().strip('"')
                    if fname and fname not in snapped:
                        snapped.add(fname)
                        dst = ART_DIR / fname
                        native_hits = list(prof.rglob(fname))
                        if native_hits:
                            shutil.copy2(native_hits[0], dst)
                            print(f'[{tag}] Captured NATIVE GPU screenshot -> {dst.name} (ok=True)')
                        else:
                            ok = grab_arma_window(dst)
                            print(f'[{tag}] Captured full-HUD screenshot -> {dst.name} (ok={ok})')
            if f'[{tag}] DONE' in txt:
                done = True
                break
        if proc.poll() is not None:
            break
        time.sleep(0.35)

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

    shots = sorted(prof.rglob('*.png'))
    if shots:
        print(f'[{tag}] Captured {len(shots)} live screenshot(s):')
        for s in shots:
            dst = ART_DIR / s.name
            shutil.copy2(s, dst)
            print('  Copied ->', dst)

    if not done:
        print(f'[{tag}] TIMEOUT: suite did not reach DONE within {timeout_s}s!')
        fails += 1
    return (passes, fails, len(bad))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--suite', choices=['ai', 'gear', 'all'], default='all')
    args = ap.parse_args()

    tot_p, tot_f, tot_e = 0, 0, 0
    if args.suite in ('ai', 'all'):
        p, f, e = run_suite('ai_matrix', 'QA_AI', SQF_SUITE_AI, timeout_s=440)
        tot_p += p; tot_f += f; tot_e += e
    if args.suite in ('gear', 'all'):
        p, f, e = run_suite('gear_ui_modules', 'QA_GEAR', SQF_SUITE_GEAR, timeout_s=360)
        tot_p += p; tot_f += f; tot_e += e

    print(f'\n=== FULL-MOD LIVE QA SUMMARY: PASS={tot_p} | FAIL={tot_f} | RPT_ERRS={tot_e} ===')
    if tot_f > 0 or tot_e > 0:
        sys.exit(1)


if __name__ == '__main__':
    main()
