#!/usr/bin/env python3
"""
Maxwa's Drone Utilities (MDU) - Real Arma 3 Dedicated Server Headless VR Smoke Test.

Runs `arma3server_x64.exe` on official built-in `MP_ZGM_m13.VR` in a completely isolated
temporary profile directory inside `tests/_server_tmp/` (NEVER modifies the user's Arma 3
install or Documents folder!).
Executes 11 live in-engine SQF assertions (functionality + Dedicated Server FPS & RPT hygiene),
then parses the real server RPT for 11/11 PASS and 0 MDU warnings/errors.
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
import build  # reuse pack_pbo cleanly

ARMA3_DIR = Path(r"C:\Program Files (x86)\Steam\steamapps\common\Arma 3")
SERVER_EXE = ARMA3_DIR / "arma3server_x64.exe"
CBA_DIR = ARMA3_DIR / "!LT_MODS" / "!LT_Modset_Core" / "@LT_CBA_A3"
TMP_DIR = ROOT / "tests" / "_server_tmp"

SMOKE_CONFIG_CPP = r"""
class CfgPatches {
    class mdu_smoketest {
        name = "MDU Automated VR Smoke Test";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {"cba_xeh", "mdu_core", "mdu_detector", "mdu_jammer", "mdu_hijack", "mdu_ai", "mdu_modules"};
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_smoketest {
        init = "if (isServer) then {call compile preprocessFileLineNumbers '\mdu_smoketest\runSmoke.sqf';};";
    };
};
"""

RUN_SMOKE_SQF = r"""
if (!isServer) exitWith {};
if (missionNamespace getVariable ["mdu_smoke_started", false]) exitWith {};
mdu_smoke_started = true;

[] spawn {
    private _passCount = 0;
    private _failCount = 0;
    private _assert = {
        params ["_name", "_cond", ["_detail", ""]];
        if (_cond) then {
            _passCount = _passCount + 1;
            diag_log format ["[MDU_SMOKE] PASS | %1 | %2", _name, _detail];
        } else {
            _failCount = _failCount + 1;
            diag_log format ["[MDU_SMOKE] FAIL | %1 | %2", _name, _detail];
        };
    };

    waitUntil {time > 0.5};
    sleep 1.0;
    private _fpsStart = diag_fps;
    diag_log format ["[MDU_SMOKE] START | world=%1 | fpsStart=%2", worldName, _fpsStart];

    // -------------------------------------------------------------------------
    // TEST 1: All 6 Addons Loaded + CBA Settings Defaults
    // -------------------------------------------------------------------------
    private _addonsOk = (["mdu_core","mdu_detector","mdu_jammer","mdu_hijack","mdu_ai","mdu_modules"] findIf {
        !(isClass (configFile >> "CfgPatches" >> _x))
    }) < 0;
    private _cbaOk = (missionNamespace getVariable ["mdu_core_keepAiFueled", false]) &&
        {(missionNamespace getVariable ["mdu_jammer_highRange", 0]) == 200} &&
        {(missionNamespace getVariable ["mdu_jammer_gunRange", 0]) == 400} &&
        {(missionNamespace getVariable ["mdu_jammer_gunCone", 0]) == 10} &&
        {(missionNamespace getVariable ["mdu_jammer_cuasRange", 0]) == 1000} &&
        {(missionNamespace getVariable ["mdu_jammer_cuasMinRange", 0]) == 30} &&
        {!(missionNamespace getVariable ["mdu_jammer_cuasRequireLock", true])} &&
        {(missionNamespace getVariable ["mdu_jammer_cuasArPreLock", false])} &&
        {(missionNamespace getVariable ["mdu_jammer_cuasShotsPerBattery", 0]) == 5} &&
        {!(missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", true])} &&
        {(missionNamespace getVariable ["mdu_jammer_cuasEmpRadius", 0]) == 100} &&
        {(missionNamespace getVariable ["mdu_jammer_defaultEffect", ""]) == "IMPACT"} &&
        {(missionNamespace getVariable ["mdu_detector_scannerMapMarkers", true]) == false} &&
        {!(missionNamespace getVariable ["mdu_detector_arRd1Link", true])} &&
        {(missionNamespace getVariable ["mdu_detector_arRfOverlay", false])} &&
        {(missionNamespace getVariable ["mdu_detector_arShareMode", ""]) == "SIDE"} &&
        {(missionNamespace getVariable ["mdu_detector_arShareRange", 0]) == 500} &&
        {(missionNamespace getVariable ["mdu_detector_soloRange", 0]) == 300} &&
        {(missionNamespace getVariable ["mdu_detector_triangulation", false])} &&
        {(missionNamespace getVariable ["mdu_detector_sensorTagDuration", 0]) == 300} &&
        {(missionNamespace getVariable ["mdu_detector_sensorShareRange", 0]) == 1500} &&
        {(missionNamespace getVariable ["mdu_detector_sensorTagVehicles", false])} &&
        {(missionNamespace getVariable ["mdu_detector_jammerEsm", false])} &&
        {(missionNamespace getVariable ["mdu_jammer_treInterference", false])} &&
        {(missionNamespace getVariable ["mdu_hijack_range", 0]) == 400} &&
        {(missionNamespace getVariable ["mdu_ai_cramDefaultRange", 0]) == 500} &&
        {(missionNamespace getVariable ["mdu_ai_detectRangeBase", 0]) == 350} &&
        {(missionNamespace getVariable ["mdu_ai_detectVariancePct", -1]) == 20} &&
        {(missionNamespace getVariable ["mdu_ai_scoutArUplink", false])} &&
        {(missionNamespace getVariable ["mdu_ai_lambsIntegration", false])} &&
        {(missionNamespace getVariable ["mdu_ai_lambsArtillery", false])};
    ["T01_Addons_And_CBA", _addonsOk && _cbaOk, format ["addons=%1 cba=%2", _addonsOk, _cbaOk]] call _assert;

    // -------------------------------------------------------------------------
    // TEST 2: Config Classes (Weapons, Magazines, Vehicles, Modules, Sounds, Slots)
    // -------------------------------------------------------------------------
    private _wpnsOk = (["MDU_DroneDetector","MDU_Battery","MDU_EW_Gun","MDU_Antenna_Scanner","MDU_Antenna_Jammer","MDU_Antenna_Hijack","MDU_Launcher_CUAS","MDU_UavTerminal_B","MDU_UavTerminal_O","MDU_UavTerminal_I"] findIf {
        !(isClass (configFile >> "CfgWeapons" >> _x))
    }) < 0;
    private _magsOk = ([
        "MDU_Mag_CUAS_Micro","MDU_Mag_CUAS_EMP","MDU_Mag_CUAS_Swarm",
        "MDU_30Rnd_762x39_CUAS_Shot","MDU_30Rnd_762x39_CUAS_Mix",
        "MDU_30Rnd_545x39_CUAS_Shot","MDU_30Rnd_545x39_CUAS_Mix",
        "MDU_30Rnd_556x45_CUAS_Shot","MDU_30Rnd_556x45_CUAS_Mix",
        "MDU_30Rnd_65x39_CUAS_Shot","MDU_30Rnd_65x39_CUAS_Mix",
        "MDU_2Rnd_12GA_CUAS_Tungsten","MDU_2Rnd_12GA_CUAS_Flak",
        "MDU_7Rnd_12GA_CUAS_Tungsten","MDU_7Rnd_12GA_CUAS_Flak","MDU_7Rnd_12GA_CUAS_FlakLR","MDU_7Rnd_12GA_CUAS_Slug","MDU_7Rnd_12GA_CUAS_FRAG12",
        "MDU_20Rnd_12GA_CUAS_Tungsten","MDU_20Rnd_12GA_CUAS_Flak","MDU_20Rnd_12GA_CUAS_FlakLR","MDU_20Rnd_12GA_CUAS_Slug","MDU_20Rnd_12GA_CUAS_FRAG12"
    ] findIf {
        !(isClass (configFile >> "CfgMagazines" >> _x))
    }) < 0;
    private _vehsOk = (["MDU_Jammer_Bag_Black","MDU_Jammer_Bag_WDL","MDU_Jammer_Bag_MTP","MDU_Jammer_Bag_EAF","MDU_Sensor_Bag_Black","MDU_Sensor_Bag_WDL","MDU_Sensor_Bag_MTP","MDU_Sensor_Bag_EAF","MDU_Box_EW","MDU_Module_GiveDetector","MDU_Module_FiberOptic","MDU_Module_RegisterDrone","MDU_Module_StaticJammer","MDU_Module_DroneAI","MDU_Module_UAVOperator","MDU_Module_DroneSpawner","MDU_Module_DroneAlarm","MDU_Module_CRAM","MDU_Module_EWSpecialist"] findIf {
        !(isClass (configFile >> "CfgVehicles" >> _x))
    }) < 0;
    private _sndsOk = (["MDU_Alarm_CRAM","MDU_Alarm_Radar","MDU_Alert_New","MDU_Beep_Far","MDU_Beep_Mid","MDU_Beep_Near","MDU_UI_Click","MDU_Scan_Lock","MDU_Jammer_On","MDU_Jammer_Off","MDU_Jammer_Hum","MDU_EMP_Pulse","MDU_Antenna_Swap","MDU_Battery_Empty","MDU_CUAS_Seek","MDU_CUAS_Lock","MDU_Hijack_OK","MDU_Hijack_Tx","MDU_Grenade_Drop"] findIf {
        !(isClass (configFile >> "CfgSounds" >> _x))
    }) < 0;
    private _reOk = (["MDU_fnc_refuelDroneLocal","MDU_fnc_damageEngineLocal","MDU_fnc_deleteGroupLocal","MDU_fnc_debugChat","MDU_fnc_updateScannerMarker","MDU_fnc_receiveSharedArTag","MDU_fnc_registerDroneAlarm","MDU_fnc_jamDroneLocal","MDU_fnc_jamDroneTumble","MDU_fnc_notifyJammedLink","MDU_fnc_registerStaticJammer","MDU_fnc_hijackDroneServer","MDU_fnc_onHijackComplete","MDU_fnc_startDroneAI","MDU_fnc_issueDroneOrder","MDU_fnc_startUAVOperator","MDU_fnc_startEwSpecialist","MDU_fnc_spawnDroneWave","MDU_fnc_startCramAI","MDU_fnc_applyUnitGear"] findIf {
        !(isClass (configFile >> "CfgRemoteExec" >> "Functions" >> _x))
    }) < 0;
    private _slot1 = getArray (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "WeaponSlotsInfo" >> "MuzzleSlot" >> "compatibleItems");
    private _slot2 = getArray (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "WeaponSlotsInfo" >> "MuzzleSlot2" >> "compatibleItems");
    private _slot3 = getArray (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "WeaponSlotsInfo" >> "MuzzleSlot3" >> "compatibleItems");
    private _slotsOk = ("MDU_Antenna_Scanner" in _slot1) && {"MDU_Antenna_Hijack" in _slot2} && {"MDU_Antenna_Jammer" in _slot3};
    private _glassesOk = (isClass (configFile >> "CfgGlasses" >> "MDU_Goggles_AR")) && {isClass (configFile >> "CfgGlasses" >> "MDU_Goggles_AR_Blk")};
    private _gridOk = isClass (configFile >> "CfgUIGrids" >> "IGUI" >> "Variables" >> "grid_MDU_HUD");
    private _bagLoadOk = ((getNumber (configFile >> "CfgVehicles" >> "MDU_Jammer_Bag_Black" >> "maximumLoad")) <= 100) &&
        {(getNumber (configFile >> "CfgVehicles" >> "MDU_Sensor_Bag_Black" >> "maximumLoad")) <= 100};
    private _esdCleanOk = ((getText (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "weaponInfoType")) == "RscWeaponEmpty") &&
        {(getNumber (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "optics")) == 0} &&
        {(getArray (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "discreteDistance")) isEqualTo []};
    private _cuasOptOk = ((getText (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "weaponInfoType")) == "RscOptics_MDU_CUAS") &&
        {((getText (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "modelOptics")) find "empty") >= 0} &&
        {isClass (configFile >> "RscInGameUI" >> "RscOptics_MDU_CUAS")} &&
        {(count (getArray (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "OpticsModes" >> "StepScope" >> "discretefov"))) == 3};
    ["T02_Config_Assets_And_RemoteExec", _wpnsOk && _magsOk && _vehsOk && _sndsOk && _reOk && _slotsOk && _glassesOk && _gridOk && _bagLoadOk && _esdCleanOk && _cuasOptOk, format ["wpns=%1 mags=%2 vehs=%3 snds=%4 remoteExec=%5 slots=%6 arGog=%7 grid=%8 bagLoad=%9 esdClean=%10 cuasOpt=%11", _wpnsOk, _magsOk, _vehsOk, _sndsOk, _reOk, _slotsOk, _glassesOk, _gridOk, _bagLoadOk, _esdCleanOk, _cuasOptOk]] call _assert;

    // -------------------------------------------------------------------------
    // TEST 3: Gun Power Profile (200/400/600m & 800/1600/2400m) + Swapped Antenna Roles
    // -------------------------------------------------------------------------
    mdu_jam_gunPowerIdx = 0; private _p0 = [] call MDU_fnc_getGunPowerProfile;
    mdu_jam_gunPowerIdx = 1; private _p1 = [] call MDU_fnc_getGunPowerProfile;
    mdu_jam_gunPowerIdx = 2; private _p2 = [] call MDU_fnc_getGunPowerProfile;
    private _pwrOk = (_p0 isEqualTo ["ECO", 0.5, 0.5, 0]) && {_p1 isEqualTo ["STD", 1, 1, 1]} && {_p2 isEqualTo ["BOOST", 1.5, 1.5, 2]};
    private _roleOk = (["MDU_Antenna_Scanner"] call MDU_fnc_getAntennaRole == "SCANNER") &&
        {(["muzzle_antenna_01_f"] call MDU_fnc_getAntennaRole == "SCANNER")} &&
        {(["MDU_Antenna_Jammer"] call MDU_fnc_getAntennaRole == "EMP_GUN")} &&
        {(["muzzle_antenna_03_f"] call MDU_fnc_getAntennaRole == "EMP_GUN")} &&
        {(["MDU_Antenna_Hijack"] call MDU_fnc_getAntennaRole == "HIJACKER")} &&
        {(["muzzle_antenna_02_f"] call MDU_fnc_getAntennaRole == "HIJACKER")} &&
        {(["MDU_EW_Gun"] call MDU_fnc_isEwGun)};
    ["T03_GunPower_And_Roles", _pwrOk && _roleOk, format ["pwr=%1 roles=%2", _pwrOk, _roleOk]] call _assert;

    // -------------------------------------------------------------------------
    // TEST 4: Live UAV/UGV Detection + Fiber-Optic Immunity
    // -------------------------------------------------------------------------
    private _obsGrp = createGroup [west, true];
    private _obs = _obsGrp createUnit ["B_Soldier_F", [2000, 2000, 0], [], 0, "NONE"];
    private _uav1 = createVehicle ["O_UAV_01_F", [2000, 2260, 45], [], 0, "FLY"];
    createVehicleCrew _uav1;
    _uav1 setPosATL [2000, 2260, 45];
    _uav1 engineOn true;

    private _ugv1 = createVehicle ["O_UGV_01_F", [2180, 2000, 0], [], 0, "NONE"];
    createVehicleCrew _ugv1;
    _ugv1 engineOn true;
    sleep 0.4;

    private _scan1 = [_obs, 1000, false] call MDU_fnc_scanDrones;
    private _foundUav = (_scan1 findIf {(_x select 0) isEqualTo _uav1}) >= 0;
    private _foundUgv = (_scan1 findIf {(_x select 0) isEqualTo _ugv1}) >= 0;
    private _catOk = ([_uav1] call MDU_fnc_getDroneCategory == "AIR_UAV") && {([_ugv1] call MDU_fnc_getDroneCategory == "UGV")};
    ([_uav1] call MDU_fnc_getDroneFrequency) params ["_freq", "_band"];
    private _freqOk = (_freq >= 390 && {_freq <= 500} && {_band != ""});

    _uav1 setVariable ["mdu_isFiberOptic", true, true];
    private _scan2 = [_obs, 1000, false] call MDU_fnc_scanDrones;
    private _fiberHidden = (_scan2 findIf {(_x select 0) isEqualTo _uav1}) < 0;

    ["T04_Detection_And_Fiber", _foundUav && _foundUgv && _catOk && _freqOk && _fiberHidden, format ["uav=%1 ugv=%2 cat=%3 freq=%4 fiberHidden=%5", _foundUav, _foundUgv, _catOk, _freq, _fiberHidden]] call _assert;
    {deleteVehicle _x;} forEach (crew _uav1 + [_uav1] + crew _ugv1 + [_ugv1]);

    // -------------------------------------------------------------------------
    // TEST 5: Jamming FALL (CRASH) + IMPACT (Fall & Ground-Impact Boom for FPVs ONLY!)
    // -------------------------------------------------------------------------
    private _dFall = createVehicle ["O_UAV_01_F", [2300, 2300, 60], [], 0, "FLY"];
    createVehicleCrew _dFall;
    _dFall setPosATL [2300, 2300, 60];
    _dFall engineOn true;
    [_dFall, _obs, "EMP_GUN", "CRASH"] call MDU_fnc_jamDroneLocal;

    // IMPACT mode: FPV-category drone falls & detonates on ground impact; normal recon UAV lands dead WITHOUT exploding!
    private _dImpFpv = createVehicle ["O_UAV_01_F", [2330, 2300, 12], [], 0, "FLY"];
    createVehicleCrew _dImpFpv;
    _dImpFpv setPosATL [2330, 2300, 12];
    _dImpFpv engineOn true;
    _dImpFpv setVariable ["mdu_category", "FPV", true];
    [_dImpFpv, _obs, "EMP_GUN", "IMPACT"] call MDU_fnc_jamDroneLocal;

    private _dImpUav = createVehicle ["O_UAV_01_F", [2360, 2300, 12], [], 0, "FLY"];
    createVehicleCrew _dImpUav;
    _dImpUav setPosATL [2360, 2300, 12];
    _dImpUav engineOn true;
    [_dImpUav, _obs, "EMP_GUN", "IMPACT"] call MDU_fnc_jamDroneLocal;

    private _tImpEnd = diag_tickTime + 4.5;
    waitUntil {sleep 0.1; (!alive _dImpFpv && {((getPosATL _dImpUav) select 2) < 1.2}) || {diag_tickTime > _tImpEnd}};
    sleep 0.25;
    private _fallOk = (_dFall getVariable ["mdu_jammed", false]) &&
        {(_dFall getVariable ["mdu_ai_stop", false])} &&
        {(_dFall getVariable ["FPV_AI_Drones_disabled", false])} &&
        {(_dFall getVariable ["DB_fpv_isDetonating", false])} &&
        {(fuel _dFall == 0)};
    private _impFpvBoom = (!alive _dImpFpv) && {(_dImpFpv getVariable ["mdu_jammed", false])} && {(_dImpFpv getVariable ["mdu_impactDetonated", false])};
    private _impUavSafe = !(_dImpUav getVariable ["mdu_impactDetonated", false]) && {(_dImpUav getVariable ["mdu_jammed", false])} && {(fuel _dImpUav == 0)};
    ["T05_Jam_FALL_And_IMPACT_Mode", _fallOk && _impFpvBoom && _impUavSafe, format ["fall=%1 impFpvBoom=%2 (alt=%3 dmg=%4 det=%5) impUavSafe=%6 (det=%7)", _fallOk, _impFpvBoom, round (((getPosATL _dImpFpv) select 2) * 10) / 10, round ((damage _dImpFpv) * 100) / 100, _dImpFpv getVariable ["mdu_impactDetonated", false], _impUavSafe, _dImpUav getVariable ["mdu_impactDetonated", false]]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _dFall + [_dFall] + crew _dImpFpv + [_dImpFpv] + crew _dImpUav + [_dImpUav]);

    // -------------------------------------------------------------------------
    // TEST 6: Straight Dumbfire Verification (No Unwanted Pop-Up) + 12GA Slug Penetration
    // -------------------------------------------------------------------------
    private _dumbProj = createVehicle ["MDU_Ammo_CUAS_Micro", [2400, 2400, 40], [], 0, "CAN_COLLIDE"];
    _dumbProj setPosASL [2400, 2400, 40];
    _dumbProj setVelocity [0, 72, 0];
    [_dumbProj, objNull] call MDU_fnc_guideCuasMissile;
    sleep 0.14;
    private _dumbVz = if (!isNull _dumbProj) then {(velocity _dumbProj) select 2} else {0};
    private _dumbStraightOk = (_dumbVz <= 1.5);
    private _slugOk = (getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_CUAS_Slug" >> "hit") >= 28) &&
        {(getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_CUAS_Slug" >> "caliber") >= 1.4)} &&
        {(getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_CUAS_Slug" >> "tracerScale") >= 2.5)} &&
        {(getNumber (configFile >> "CfgAmmo" >> "MDU_B_CUAS_Pellet_12GA" >> "tracerScale") >= 2.1)};
    ["T06_Straight_Dumbfire_And_Slug", _dumbStraightOk && _slugOk, format ["dumbVz=%1 slugOk=%2", round (_dumbVz * 10) / 10, _slugOk]] call _assert;
    if (!isNull _dumbProj) then {deleteVehicle _dumbProj;};

    // -------------------------------------------------------------------------
    // TEST 7: Server-Side Drone Hijack
    // -------------------------------------------------------------------------
    private _dHij = createVehicle ["O_UAV_01_F", [2100, 2100, 50], [], 0, "FLY"];
    createVehicleCrew _dHij;
    _dHij setPosATL [2100, 2100, 50];
    _dHij engineOn true;
    [_dHij, _obs] call MDU_fnc_hijackDroneServer;
    sleep 0.5;
    private _hijOk = (alive _dHij) && {(side group _dHij == west)} && {(_dHij getVariable ["mdu_hijacked", false])} && {(fuel _dHij >= 0.85)};
    ["T07_Hijack_Server", _hijOk, format ["alive=%1 side=%2 hijacked=%3 fuel=%4", alive _dHij, side group _dHij, _dHij getVariable ["mdu_hijacked", false], fuel _dHij]] call _assert;
    {deleteVehicle _x;} forEach (crew _dHij + [_dHij]);

    // -------------------------------------------------------------------------
    // TEST 8: All 7 Drone AI Playstyles + Varied Detect Range + INTERCEPTOR Air-to-Air
    // -------------------------------------------------------------------------
    private _aiDrones = [];
    private _detRanges = [];
    private _styles = ["DROPPER", "BLITZ", "STALKER", "SKIRMISH", "SCOUT", "INTERCEPTOR"];
    {
        private _pos = [2600 + (_forEachIndex * 40), 2600, 55];
        private _d = createVehicle ["O_UAV_01_F", _pos, [], 0, "FLY"];
        createVehicleCrew _d;
        _d setPosATL _pos;
        _d engineOn true;
        [_d, _x, [AGLToASL _pos, 180, 0, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        _aiDrones pushBack _d;
        _detRanges pushBack (_d getVariable ["mdu_ai_effDetectRange", 0]);
    } forEach _styles;

    private _dUgv = createVehicle ["O_UGV_01_F", [2600, 2700, 0], [], 0, "NONE"];
    createVehicleCrew _dUgv;
    [_dUgv, "UGV_HUNTER", [AGLToASL [2600, 2700, 0], 180, 0, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    _aiDrones pushBack _dUgv;
    sleep 0.4;

    private _allRunning = (_aiDrones findIf {!(_x getVariable ["mdu_ai_running", false])}) < 0;
    private _intDrone = _aiDrones select 5;
    private _fpvDrone = _aiDrones select 1;
    private _intDet = _intDrone getVariable ["mdu_ai_effDetectRange", 0];
    private _stdDet = _fpvDrone getVariable ["mdu_ai_effDetectRange", 0];
    private _detBoundsOk = (_stdDet >= 270 && {_stdDet <= 430}) && {_intDet >= 440 && {_intDet <= 690}};

    // Verify INTERCEPTOR locks onto hostile BLUFOR UAV while ground FPV ignores it
    private _bluTgtUav = createVehicle ["B_UAV_01_F", [2800, 2820, 95], [], 0, "FLY"];
    createVehicleCrew _bluTgtUav;
    _bluTgtUav setPosATL [2800, 2820, 95];
    _bluTgtUav engineOn true;
    sleep 0.25;
    private _intFound = [_intDrone, east, 600, "DRONES", false] call MDU_fnc_aiFindTarget;
    private _fpvFound = [_fpvDrone, east, 400, "ALL", false] call MDU_fnc_aiFindTarget;
    private _airLockOk = (_intFound isEqualTo _bluTgtUav) && {!(_fpvFound isEqualTo _bluTgtUav)};

    // Verify combat drone un-captive (defeats ArmaFPV FPV_isUavCaptive=true) + realistic close-range ground AI reveal!
    private _gndGrp = createGroup [west, true];
    private _gndUnit = _gndGrp createUnit ["B_Soldier_F", [2950, 2950, 0], [], 0, "NONE"];
    private _capDrn = createVehicle ["O_UAV_01_F", [2950, 3035, 35], [], 0, "FLY"];
    createVehicleCrew _capDrn;
    _capDrn setPosATL [2950, 3035, 35];
    _capDrn engineOn true;
    _capDrn setCaptive true;
    _capDrn setVariable ["mdu_ai_alwaysActive", true, true];
    [_capDrn, "BLITZ", [AGLToASL [2950, 3035, 35], 120, 300, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    // Training drone MUST stay untouched (not revealed to ground AI)
    private _trnDrn = createVehicle ["O_UAV_01_F", [2990, 3025, 35], [], 0, "FLY"];
    createVehicleCrew _trnDrn;
    _trnDrn setPosATL [2990, 3025, 35];
    _trnDrn engineOn true;
    _trnDrn setCaptive true;
    _trnDrn setVariable ["mdu_trainingSafe", true, true];
    _trnDrn setVariable ["mdu_ai_alwaysActive", true, true];
    [_trnDrn, "SCOUT", [AGLToASL [2990, 3025, 35], 120, 300, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    sleep 0.5;
    private _uncaptiveOk = !(captive _capDrn) && {captive _trnDrn};
    private _revealOk = ((_gndGrp knowsAbout _capDrn) >= 2.2) && {(_gndGrp knowsAbout _trnDrn) < 0.5};

    ["T08_DroneAI_And_Interceptor", _allRunning && _detBoundsOk && _airLockOk && _uncaptiveOk && _revealOk, format ["run=%1 dets=%2 intLock=%3 fpvIgnoresUav=%4 uncap=%5 rev=%6/%7", _allRunning, _detRanges, _intFound isEqualTo _bluTgtUav, !(_fpvFound isEqualTo _bluTgtUav), _uncaptiveOk, round ((_gndGrp knowsAbout _capDrn) * 10) / 10, round ((_gndGrp knowsAbout _trnDrn) * 10) / 10]] call _assert;
    {private _u = _x; {deleteVehicle _x;} forEach (crew _u + [_u]);} forEach (_aiDrones + [_bluTgtUav, _capDrn, _trnDrn]);
    deleteVehicle _gndUnit; deleteGroup _gndGrp;

    // -------------------------------------------------------------------------
    // TEST 9: Swarm (>= 1150m) & Safe Training Spawner
    // -------------------------------------------------------------------------
    private _beforeUavs = +allUnitsUAV;
    [[3500, 3500, 0], "TRAINING", east, "DARTER", "", "SCOUT", 1, 2, 30, 1150, "N", false] call MDU_fnc_spawnDroneWave;
    sleep 1.4;
    private _trainNew = (allUnitsUAV - _beforeUavs) select {alive _x && {_x getVariable ["mdu_trainingSafe", false]}};

    private _beforeSwarm = +allUnitsUAV;
    [[3500, 3500, 0], "SWARM", east, "DARTER", "", "BLITZ", 1, 2, 30, 1150, "N", false] call MDU_fnc_spawnDroneWave;
    sleep 3.0;
    private _swarmNew = (allUnitsUAV - _beforeSwarm) select {alive _x && {!(_x getVariable ["mdu_trainingSafe", false])}};
    private _swarmDistOk = (count _swarmNew >= 2) && {(_swarmNew findIf {(_x distance2D [3500, 3500]) < 1000}) < 0};
    ["T09_Swarm_And_Training_Spawner", (count _trainNew >= 2) && _swarmDistOk, format ["train=%1 swarm=%2 dists=%3", count _trainNew, count _swarmNew, _swarmNew apply {round (_x distance2D [3500, 3500])}]] call _assert;
    {private _u = _x; {deleteVehicle _x;} forEach (crew _u + [_u]);} forEach (_trainNew + _swarmNew);

    // -------------------------------------------------------------------------
    // TEST 10: fenAIS Spawn Callback + All-in-One Crate Contents
    // -------------------------------------------------------------------------
    private _fenDrone = createVehicle ["O_UAV_01_F", [2200, 2200, 40], [], 0, "CAN_COLLIDE"];
    createVehicleCrew _fenDrone;
    _fenDrone setPosATL [2200, 2200, 40];
    _fenDrone engineOn false;
    private _fenGrp = group driver _fenDrone;
    [_fenGrp, "DRONE_AI", ["INTERCEPTOR", 180, 0, 3, "G_40mm_HE", "DRONES"]] call MDU_fnc_fenAisOnSpawnGroup;
    sleep 0.35;
    private _fenOk = (_fenDrone getVariable ["mdu_ai_running", false]) && {(_fenDrone getVariable ["mdu_ai_style", ""] == "INTERCEPTOR")};

    private _box = createVehicle ["MDU_Box_EW", [2010, 2010, 0], [], 0, "NONE"];
    sleep 0.25;
    private _wCargo = (weaponCargo _box) apply {toLower _x};
    private _mCargo = (magazineCargo _box) apply {toLower _x};
    private _iCargo = (itemCargo _box) apply {toLower _x};
    private _bCargo = (backpackCargo _box) apply {toLower _x};
    private _crateOk = (({_x == "mdu_ew_gun"} count _wCargo) >= 50) &&
        {({_x == "mdu_launcher_cuas"} count _wCargo) >= 50} &&
        {({_x == "arifle_ak12_f"} count _wCargo) >= 50} &&
        {({_x == "arifle_aks_f"} count _wCargo) >= 50} &&
        {({_x == "arifle_spar_01_blk_f"} count _wCargo) >= 50} &&
        {({_x == "arifle_mx_black_f"} count _wCargo) >= 50} &&
        {!("sgun_huntershotgun_01_f" in _wCargo)} &&
        {({_x == "mdu_mag_cuas_micro"} count _mCargo) >= 100} &&
        {({_x == "mdu_mag_cuas_emp"} count _mCargo) >= 100} &&
        {({_x == "mdu_mag_cuas_swarm"} count _mCargo) >= 100} &&
        {({_x == "mdu_netlauncher_tube"} count _mCargo) >= 100} &&
        {({_x == "mdu_30rnd_762x39_cuas_shot"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_762x39_cuas_mix"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_545x39_cuas_shot"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_545x39_cuas_mix"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_556x45_cuas_shot"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_556x45_cuas_mix"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_65x39_cuas_shot"} count _mCargo) >= 500} &&
        {({_x == "mdu_30rnd_65x39_cuas_mix"} count _mCargo) >= 500} &&
        {({_x == "optic_aco_grn"} count _iCargo) >= 40} &&
        {({_x == "optic_holosight_blk_f"} count _iCargo) >= 40} &&
        {({_x == "optic_erco_blk_f"} count _iCargo) >= 40} &&
        {({_x == "mdu_dronedetector"} count _iCargo) >= 50} &&
        {({_x == "mdu_goggles_ar"} count _iCargo) >= 50} &&
        {({_x == "mdu_goggles_ar_blk"} count _iCargo) >= 50} &&
        {({_x == "mdu_battery"} count _iCargo) >= 1000} &&
        {({_x == "mdu_antenna_scanner"} count _iCargo) >= 50} &&
        {({_x == "mdu_antenna_jammer"} count _iCargo) >= 50} &&
        {({_x == "mdu_antenna_hijack"} count _iCargo) >= 50} &&
        {({_x == "b_uavterminal"} count _iCargo) >= 50} &&
        {({_x == "mdu_uavterminal_b"} count _iCargo) >= 50} &&
        {({_x == "mdu_uavterminal_o"} count _iCargo) >= 50} &&
        {({_x == "mdu_uavterminal_i"} count _iCargo) >= 50} &&
        {({_x == "mdu_jammer_bag_black"} count _bCargo) >= 5} &&
        {({_x == "mdu_jammer_bag_wdl"} count _bCargo) >= 5} &&
        {({_x == "mdu_jammer_bag_mtp"} count _bCargo) >= 5} &&
        {({_x == "mdu_jammer_bag_eaf"} count _bCargo) >= 5} &&
        {({_x == "mdu_sensor_bag_black"} count _bCargo) >= 5} &&
        {({_x == "mdu_sensor_bag_wdl"} count _bCargo) >= 5} &&
        {({_x == "mdu_sensor_bag_mtp"} count _bCargo) >= 5} &&
        {({_x == "mdu_sensor_bag_eaf"} count _bCargo) >= 5};

    ["T10_FenAIS_And_Crate", _fenOk && _crateOk, format ["fenOk=%1 crateOk=%2 w=%3 m=%4 i=%5 b=%6", _fenOk, _crateOk, count _wCargo, count _mCargo, count _iCargo, count _bCargo]] call _assert;
    {deleteVehicle _x;} forEach (crew _fenDrone + [_fenDrone, _box, _obs]);

    // -------------------------------------------------------------------------
    // TEST 11: Static Drone Alarm / FOB Siren (500m detect / 300m audible carry) + Fiber-Optic Immunity
    // -------------------------------------------------------------------------
    private _pole = createVehicle ["Land_Loudspeakers_F", [4500, 4500, 0], [], 0, "NONE"];
    [_pole, 500, "WEST", "CRAM", -1, true, false] call MDU_fnc_registerDroneAlarm;
    private _alarmRad = (_pole getVariable ["mdu_alarm_cfg", []]) param [0, 0];
    private _alarmAud = (_pole getVariable ["mdu_alarm_cfg", []]) param [3, 0];
    sleep 1.4;
    private _calmInit = !(_pole getVariable ["mdu_alarm_active", false]);

    private _alDrone = createVehicle ["O_UAV_01_F", [4500, 4740, 50], [], 0, "FLY"];
    createVehicleCrew _alDrone;
    _alDrone setPosATL [4500, 4740, 50];
    _alDrone engineOn true;
    sleep 1.6;
    private _triggeredOn = _pole getVariable ["mdu_alarm_active", false];

    // Fiber-optic drone should NOT keep RF-only alarm active once cleared
    _alDrone setVariable ["mdu_isFiberOptic", true, true];
    sleep 5.6;
    private _clearedFO = !(_pole getVariable ["mdu_alarm_active", false]);

    ["T11_Static_Drone_Alarm", _calmInit && _triggeredOn && _clearedFO && {_alarmRad == 500} && {_alarmAud == 300}, format ["calm=%1 triggered=%2 clearedFiber=%3 rad=%4m audible=%5m", _calmInit, _triggeredOn, _clearedFO, _alarmRad, _alarmAud]] call _assert;
    {deleteVehicle _x;} forEach (crew _alDrone + [_alDrone, _pole]);

    // -------------------------------------------------------------------------
    // TEST 12: Live Praetorian 1C + MRAP HMG (Fennek-style) C-RAM Anti-Drone Engagement
    // -------------------------------------------------------------------------
    private _cram = createVehicle ["B_AAA_System_01_F", [5500, 5500, 0], [], 0, "NONE"];
    createVehicleCrew _cram;
    private _cramWpn = ((_cram weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher"]) param [0, ""];
    private _ammoBefore = if (_cramWpn != "") then {_cram ammo _cramWpn} else {0};
    [_cram, 0, 5, true, true, true, "DRONES", false] call MDU_fnc_startCramAI;

    // Also test a manned HMG MRAP (same 12.7mm turret class as LAB 12 Fennek HMG) at 320m without airburst!
    private _hmgVeh = createVehicle ["B_MRAP_01_hmg_F", [5800, 5500, 0], [], 0, "NONE"];
    createVehicleCrew _hmgVeh;
    private _hmgWpn = ((_hmgVeh weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher", "SmokeLauncher"]) param [0, ""];
    private _hmgAmmo0 = if (_hmgWpn != "") then {_hmgVeh ammo _hmgWpn} else {0};
    [_hmgVeh, 320, 5, false, false, true, "DRONES", false] call MDU_fnc_startCramAI;

    // Spawn airborne OPFOR drone 260m away at 75m altitude (+16 deg elevation -> valid C-RAM air target!)
    private _cramTgt = createVehicle ["O_UAV_01_F", [5500, 5760, 75], [], 0, "FLY"];
    createVehicleCrew _cramTgt;
    _cramTgt setPosATL [5500, 5760, 75];
    _cramTgt engineOn true;

    private _hmgTgt = createVehicle ["O_UAV_01_F", [5800, 5660, 42], [], 0, "FLY"];
    createVehicleCrew _hmgTgt;
    _hmgTgt setPosATL [5800, 5660, 42];
    _hmgTgt engineOn true;

    private _tEnd = diag_tickTime + 11.0;
    waitUntil {sleep 0.25; (!alive _cramTgt && {(_hmgWpn != "" && {(_hmgVeh ammo _hmgWpn) < _hmgAmmo0})}) || {diag_tickTime > _tEnd}};
    private _ammoAfter = if (_cramWpn != "") then {_cram ammo _cramWpn} else {0};
    private _hmgAmmo1 = if (_hmgWpn != "") then {_hmgVeh ammo _hmgWpn} else {0};
    private _cramOk = (!alive _cramTgt) && {_ammoAfter < _ammoBefore} && {_hmgWpn != ""} && {_hmgAmmo1 < _hmgAmmo0};
    ["T12_CRAM_Praetorian_Live", _cramOk, format ["cramWpn=%1 ammo=%2->%3 tgtAlive=%4 | hmgWpn=%5 ammo=%6->%7", _cramWpn, _ammoBefore, _ammoAfter, alive _cramTgt, _hmgWpn, _hmgAmmo0, _hmgAmmo1]] call _assert;
    {deleteVehicle _x;} forEach (crew _cram + [_cram] + crew _cramTgt + [_cramTgt] + crew _hmgVeh + [_hmgVeh] + crew _hmgTgt + [_hmgTgt]);

    // -------------------------------------------------------------------------
    // TEST 13: Armed OPFOR Gun-Drone (MQ-12 Falcon + Dual Minigun Pods) Live SKIRMISH
    // -------------------------------------------------------------------------
    private _skTgtGrp = createGroup [west, true];
    private _skTgt = _skTgtGrp createUnit ["B_Soldier_F", [6200, 6200, 0], [], 0, "NONE"];
    _skTgt allowDamage false;

    private _falcon = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [6200, 6310, 45], [], 0, "FLY"];
    _falcon setPosATL [6200, 6310, 45];
    _falcon engineOn true;
    private _fGrp = createGroup [east, true];
    private _fDrv = _fGrp createUnit ["O_UAV_AI", [0, 0, 0], [], 0, "NONE"];
    _fDrv moveInDriver _falcon;
    private _fGun = _fGrp createUnit ["O_UAV_AI", [0, 0, 0], [], 0, "NONE"];
    _fGun moveInGunner _falcon;
    _falcon setPylonLoadout [1, "PylonWeapon_2000Rnd_65x39_belt", true, [0]];
    _falcon setPylonLoadout [2, "", true];
    _falcon setPylonLoadout [3, "", true];
    _falcon setPylonLoadout [4, "PylonWeapon_2000Rnd_65x39_belt", true, [0]];
    {_falcon removeWeaponTurret [_x, [0]]; _falcon removeWeaponTurret [_x, [-1]];} forEach ["missiles_DAR", "missiles_SCALPEL"];
    _falcon setVariable ["mdu_ai_alwaysActive", true, true];

    private _fWpnsT0 = ((_falcon weaponsTurret [0]) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"]) select {(_falcon ammo _x) > 0};
    private _fWpnsDrv = ((weapons _falcon) - ["Laserdesignator_mounted", "CMFlareLauncher", "Laserdesignator_pilotCamera"]) select {(_falcon ammo _x) > 0};
    private _fWpn = (_fWpnsT0 + _fWpnsDrv) param [0, ""];
    private _fAmmo0 = if (_fWpn != "") then {_falcon ammo _fWpn} else {0};

    [_falcon, "SKIRMISH", [AGLToASL [6200, 6200, 45], 160, 450, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    private _tSkEnd = diag_tickTime + 7.0;
    waitUntil {sleep 0.25; (_fWpn != "" && {(_falcon ammo _fWpn) < _fAmmo0}) || {diag_tickTime > _tSkEnd}};
    private _fAmmo1 = if (_fWpn != "") then {_falcon ammo _fWpn} else {0};
    private _skOk = (_fWpn != "") && {_fAmmo1 < _fAmmo0};
    ["T13_Armed_Skirmish_GunDrone_Live", _skOk, format ["wpnsT0=%1 wpnsDrv=%2 ammo=%3->%4 side=%5", _fWpnsT0, _fWpnsDrv, _fAmmo0, _fAmmo1, side group _falcon]] call _assert;
    {deleteVehicle _x;} forEach (crew _falcon + [_falcon, _skTgt]);

    // -------------------------------------------------------------------------
    // TEST 14: C-UAS Micro-Interceptor Live Homing & Pure-Config Tracer Buckshot / Mix / 12GA Flak
    // -------------------------------------------------------------------------
    private _akMags = compatibleMagazines "arifle_AKM_F";
    private _aksMags = compatibleMagazines "arifle_AKS_F";
    private _stanagMags = compatibleMagazines "arifle_SPAR_01_blk_F";
    private _mxMags = compatibleMagazines "arifle_MX_Black_F";
    private _sgMags = compatibleMagazines "sgun_HunterShotgun_01_F";
    private _wellsOk = ("MDU_30Rnd_762x39_CUAS_Shot" in _akMags) &&
        {"MDU_30Rnd_762x39_CUAS_Mix" in _akMags} &&
        {"MDU_30Rnd_545x39_CUAS_Shot" in _aksMags} &&
        {"MDU_30Rnd_545x39_CUAS_Mix" in _aksMags} &&
        {"MDU_30Rnd_556x45_CUAS_Shot" in _stanagMags} &&
        {"MDU_30Rnd_556x45_CUAS_Mix" in _stanagMags} &&
        {"MDU_30Rnd_65x39_CUAS_Shot" in _mxMags} &&
        {"MDU_30Rnd_65x39_CUAS_Mix" in _mxMags} &&
        {"MDU_2Rnd_12GA_CUAS_Tungsten" in _sgMags} &&
        {"MDU_2Rnd_12GA_CUAS_Flak" in _sgMags};

    // Verify native C++ submunition split (6 tungsten + green tracer pellets for Rifle Shot, 14 for 12GA Airburst Flak!)
    mdu_smoke_pellets = [];
    private _shotProj = createVehicle ["MDU_Ammo_762x39_CUAS_Shot", [6600, 6600, 30], [], 0, "CAN_COLLIDE"];
    _shotProj addEventHandler ["SubmunitionCreated", {
        params ["", "_sub"];
        mdu_smoke_pellets pushBack (typeOf _sub);
    }];
    _shotProj setVelocity [0, 630, 0];

    mdu_smoke_mixSubs = [];
    private _mixProj = createVehicle ["MDU_Ammo_65x39_CUAS_Mix", [6620, 6600, 30], [], 0, "CAN_COLLIDE"];
    _mixProj addEventHandler ["SubmunitionCreated", {
        params ["", "_sub"];
        mdu_smoke_mixSubs pushBack (typeOf _sub);
    }];
    _mixProj setVelocity [0, 710, 0];

    mdu_smoke_flakSubs = [];
    private _flakProj = createVehicle ["MDU_Ammo_12GA_CUAS_FlakLR", [6640, 6600, 35], [], 0, "CAN_COLLIDE"];
    _flakProj addEventHandler ["SubmunitionCreated", {
        params ["", "_sub"];
        mdu_smoke_flakSubs pushBack (typeOf _sub);
    }];
    _flakProj setVelocity [0, 560, 0];
    sleep 0.30;
    private _pelletOk = ({_x == "MDU_B_CUAS_Pellet_762"} count mdu_smoke_pellets) == 6;
    private _mixOk = (count mdu_smoke_mixSubs == 1) && {((mdu_smoke_mixSubs select 0) in ["MDU_B_CUAS_FMJ_65", "MDU_Ammo_65x39_CUAS_Shot"])};
    private _flakOk = ({_x == "MDU_B_CUAS_Pellet_12GA"} count mdu_smoke_flakSubs) == 16;
    private _mzfProxyOk = (getText (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_Tungsten" >> "modelSpecial")) == "";
    private _redTrOk = (((getText (configFile >> "CfgAmmo" >> "MDU_B_CUAS_Pellet_12GA" >> "model")) find "tracer_red") >= 0) &&
        {(getNumber (configFile >> "CfgMagazines" >> "MDU_30Rnd_556x45_CUAS_Shot" >> "tracersEvery")) == 1} &&
        {(getNumber (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_Tungsten" >> "tracersEvery")) == 1} &&
        {(getNumber (configFile >> "CfgMagazines" >> "MDU_7Rnd_12GA_CUAS_FlakLR" >> "tracersEvery")) == 1};

    // Live 3D optical guidance & proximity detonation for ALL 3 C-UAS Launcher Canisters!
    // (1) MICRO: 5.5m proximity airburst flak vs Fiber-Optic UAV
    private _cuasTgt = createVehicle ["O_UAV_01_F", [6800, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _cuasTgt;
    _cuasTgt setPosATL [6800, 6940, 65];
    _cuasTgt engineOn true;
    _cuasTgt setVariable ["mdu_isFiberOptic", true, true];

    private _cuasProj = createVehicle ["MDU_Ammo_CUAS_Micro", [6800, 6800, 15], [], 0, "CAN_COLLIDE"];
    _cuasProj setPosASL [6800, 6800, 15];
    _cuasProj setVelocity [0, 65, 25];
    [_cuasProj, _cuasTgt] call MDU_fnc_guideCuasMissile;

    // (2) EMP: Wide-area 100m non-lethal RF EMP pulse drops 2 spread-out RF UAVs (75m apart!) in FALL mode while sparing nearby Fiber-Optic UAV (>2.5m)!
    private _empTgt1 = createVehicle ["O_UAV_01_F", [6950, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _empTgt1;
    _empTgt1 setPosATL [6950, 6940, 65];
    _empTgt1 engineOn true;

    private _empTgt2 = createVehicle ["O_UAV_01_F", [7025, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _empTgt2;
    _empTgt2 setPosATL [7025, 6940, 65];
    _empTgt2 engineOn true;

    private _empFO = createVehicle ["O_UAV_01_F", [6940, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _empFO;
    _empFO setPosATL [6940, 6940, 65];
    _empFO engineOn true;
    _empFO setVariable ["mdu_isFiberOptic", true, true];

    private _empProj = createVehicle ["MDU_Ammo_CUAS_EMP", [6950, 6800, 15], [], 0, "CAN_COLLIDE"];
    _empProj setPosASL [6950, 6800, 15];
    _empProj setVelocity [0, 65, 25];
    [_empProj, _empTgt1] call MDU_fnc_guideCuasMissile;

    // (3) SWARM: 18m triple-burst anti-swarm flak destroys a 2-drone cluster (RF + Fiber-Optic!) with 1 shot
    private _swTgt1 = createVehicle ["O_UAV_01_F", [7200, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _swTgt1;
    _swTgt1 setPosATL [7200, 6940, 65];
    _swTgt1 engineOn true;

    private _swTgt2 = createVehicle ["O_UAV_01_F", [7212, 6940, 65], [], 0, "FLY"];
    createVehicleCrew _swTgt2;
    _swTgt2 setPosATL [7212, 6940, 65];
    _swTgt2 engineOn true;
    _swTgt2 setVariable ["mdu_isFiberOptic", true, true];

    private _swProj = createVehicle ["MDU_Ammo_CUAS_Swarm", [7200, 6800, 15], [], 0, "CAN_COLLIDE"];
    _swProj setPosASL [7200, 6800, 15];
    _swProj setVelocity [0, 65, 25];
    [_swProj, _swTgt1] call MDU_fnc_guideCuasMissile;

    private _tCuasEnd = diag_tickTime + 5.5;
    waitUntil {
        sleep 0.1;
        (!alive _cuasTgt &&
        {(_empTgt1 getVariable ["mdu_jammed", false])} &&
        {(_empTgt2 getVariable ["mdu_jammed", false])} &&
        {!alive _swTgt1} && {!alive _swTgt2}) || {diag_tickTime > _tCuasEnd}
    };
    private _cuasKillOk = !alive _cuasTgt;
    private _empOk = (_empTgt1 getVariable ["mdu_jammed", false]) && {fuel _empTgt1 == 0} && {alive _empTgt1} &&
        {(_empTgt2 getVariable ["mdu_jammed", false])} && {fuel _empTgt2 == 0} && {alive _empTgt2} &&
        {!(_empFO getVariable ["mdu_jammed", false])} && {alive _empFO};
    private _swarmOk = (!alive _swTgt1) && {!alive _swTgt2};
    ["T14_CUAS_Launcher_And_ShotMags_Live", _wellsOk && _pelletOk && _mixOk && _flakOk && _mzfProxyOk && _redTrOk && _cuasKillOk && _empOk && _swarmOk, format ["wells=%1 pellets=%2 mix=%3 flak16=%4 mzfClean=%5 redTr=%6 micro=%7 emp=%8 swarm=%9", _wellsOk, count mdu_smoke_pellets, mdu_smoke_mixSubs, count mdu_smoke_flakSubs, _mzfProxyOk, _redTrOk, _cuasKillOk, _empOk, _swarmOk]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _cuasTgt + [_cuasTgt, _cuasProj] + crew _empTgt1 + [_empTgt1] + crew _empTgt2 + [_empTgt2] + crew _empFO + [_empFO, _empProj] + crew _swTgt1 + [_swTgt1] + crew _swTgt2 + [_swTgt2, _swProj]);

    // -------------------------------------------------------------------------
    // TEST 15: MDU Drone Command Terminal & Live Swarm Orders (Hijack -> Escort -> Strike -> HoldFire -> Manual)
    // -------------------------------------------------------------------------
    private _cmdGrp = createGroup [west, true];
    private _cmdr = _cmdGrp createUnit ["B_Soldier_F", [7500, 7500, 0], [], 0, "NONE"];
    _cmdr linkItem "MDU_UavTerminal_B";
    private _termOk = ([_cmdr] call MDU_fnc_hasMduTerminal) && {[_cmdr] call MDU_fnc_hasUavTerminal};

    // Hijack an OPFOR drone and immediately send it on ESCORT, then STRIKE waypoint, then HOLD_FIRE, then MANUAL!
    private _ordDrone = createVehicle ["O_UAV_01_F", [7560, 7560, 50], [], 0, "FLY"];
    createVehicleCrew _ordDrone;
    _ordDrone setPosATL [7560, 7560, 50];
    _ordDrone engineOn true;
    [_ordDrone, _cmdr] call MDU_fnc_hijackDroneServer;
    sleep 0.35;

    [[_ordDrone], "ESCORT", _cmdr, objNull] call MDU_fnc_issueDroneOrder;
    sleep 0.35;
    ([_ordDrone, [0,0,0], 180] call MDU_fnc_aiGetAnchor) params ["_escAnch", "_escRad", "_escHf"];
    private _escOk = (_ordDrone getVariable ["mdu_ai_running", false]) &&
        {!(_ordDrone getVariable ["mdu_hijacked", true])} &&
        {(_ordDrone getVariable ["mdu_ai_order", ""]) == "ESCORT"} &&
        {(_escAnch distance2D (getPosASL _cmdr)) < 5} &&
        {_escRad <= 85} && {!_escHf};

    private _strikeGoal = [7750, 7750, 5];
    [[_ordDrone], "STRIKE", _cmdr, _strikeGoal] call MDU_fnc_issueDroneOrder;
    sleep 0.25;
    ([_ordDrone, [0,0,0], 180] call MDU_fnc_aiGetAnchor) params ["_strAnch"];
    private _strOk = ((_ordDrone getVariable ["mdu_ai_order", ""]) == "STRIKE") && {(_strAnch distance2D _strikeGoal) < 5};

    [[_ordDrone], "HOLD_FIRE", _cmdr, objNull] call MDU_fnc_issueDroneOrder;
    private _hfOk = _ordDrone getVariable ["mdu_ai_holdFire", false];

    [[_ordDrone], "MANUAL", _cmdr, objNull] call MDU_fnc_issueDroneOrder;
    sleep 0.2;
    private _manOk = !(_ordDrone getVariable ["mdu_ai_running", true]) && {(_ordDrone getVariable ["mdu_ai_order", ""]) == "MANUAL"};

    ["T15_MduTerminal_And_SwarmOrders", _termOk && _escOk && _strOk && _hfOk && _manOk, format ["term=%1 esc=%2 str=%3 hf=%4 man=%5", _termOk, _escOk, _strOk, _hfOk, _manOk]] call _assert;
    {deleteVehicle _x;} forEach (crew _ordDrone + [_ordDrone, _cmdr]);

    // -------------------------------------------------------------------------
    // TEST 16: Jammer ESM Detection (2.5x Radius) + Enemy AI EW Specialist Counter-EW Relay
    // -------------------------------------------------------------------------
    private _esmBluGrp = createGroup [west, true];
    private _esmBlu = _esmBluGrp createUnit ["B_Soldier_F", [8000, 8000, 0], [], 0, "NONE"];
    _esmBlu setVariable ["mdu_jammerState", [true, 200, 2], true]; // BLUFOR Overdrive 200m jammer!

    private _esmOpfJam = createVehicle ["O_MRAP_02_F", [8000, 8270, 0], [], 0, "NONE"];
    [_esmOpfJam, 120, true, east] call MDU_fnc_registerStaticJammer; // 120m jammer -> 300m ESM reach!
    sleep 0.2;
    private _jScan = [_esmBlu, 1000, true] call MDU_fnc_scanJammers;
    private _esmFoundOk = (_jScan findIf {(_x select 0) isEqualTo _esmOpfJam}) >= 0;

    // OPFOR AI EW Specialist at 520m (detects BLUFOR Overdrive jammer <= 650m & relays to OPFOR squad + OPFOR drone!)
    private _ewGrp = createGroup [east, true];
    private _ewSpec = _ewGrp createUnit ["O_Soldier_F", [8520, 8000, 0], [], 0, "NONE"];
    private _allyGrp = createGroup [east, true];
    private _allyUnit = _allyGrp createUnit ["O_Soldier_F", [8620, 8000, 0], [], 0, "NONE"];
    private _allyDrn = createVehicle ["O_UAV_01_F", [8600, 8040, 45], [], 0, "FLY"];
    createVehicleCrew _allyDrn;
    _allyDrn setPosATL [8600, 8040, 45];
    _allyDrn engineOn true;
    [_allyDrn, "BLITZ", [AGLToASL [8600, 8040, 45], 160, 350, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    [_ewSpec, 650, 900, false] call MDU_fnc_startEwSpecialist;
    sleep 1.4;
    private _ewActiveOk = _ewSpec getVariable ["mdu_ew_specActive", false];
    private _relayedToDrn = ((_allyDrn getVariable ["mdu_ai_relayedTarget", [objNull, -999]]) select 0) isEqualTo _esmBlu;
    private _relayedToSquad = (_allyGrp knowsAbout _esmBlu) > 0;
    _ewSpec setDamage 1;
    sleep 3.3;
    private _ewStoppedDead = !(_ewSpec getVariable ["mdu_ew_specActive", true]);

    ["T16_JammerEsm_And_EwSpecialist", _esmFoundOk && _ewActiveOk && _relayedToDrn && _relayedToSquad && _ewStoppedDead, format ["esm=%1 active=%2 drnRelay=%3 squadKnows=%4 deadStop=%5", _esmFoundOk, _ewActiveOk, _relayedToDrn, round ((_allyGrp knowsAbout _esmBlu) * 10) / 10, _ewStoppedDead]] call _assert;
    {deleteVehicle _x;} forEach (crew _allyDrn + [_allyDrn, _esmBlu, _esmOpfJam, _ewSpec, _allyUnit]);

    // -------------------------------------------------------------------------
    // TEST 17: Smart Swarm 34m Anti-Chain-Reaction Boids Separation + Scout Relay
    // -------------------------------------------------------------------------
    private _sw1 = createVehicle ["O_UAV_01_F", [9000, 9000, 50], [], 0, "FLY"];
    private _sw2 = createVehicle ["O_UAV_01_F", [9008, 9000, 50], [], 0, "FLY"];
    {
        createVehicleCrew _x;
        _x engineOn true;
        _x setVariable ["mdu_ai_side", east, true];
        _x setVariable ["mdu_ai_style", "BLITZ", true];
    } forEach [_sw1, _sw2];
    _sw1 setPosATL [9000, 9000, 50];
    _sw2 setPosATL [9008, 9000, 50];
    private _dStart = _sw1 distance2D _sw2;
    for "_k" from 1 to 16 do {
        [_sw1, [9004, 9200, 55], 18, 0.30, true] call MDU_fnc_aiSteerTo;
        [_sw2, [9004, 9200, 55], 18, 0.30, true] call MDU_fnc_aiSteerTo;
        sleep 0.08;
    };
    private _dEnd = _sw1 distance2D _sw2;
    private _sepOk = _dEnd > (_dStart + 4.0);
    ["T17_SmartSwarm_34m_Separation", _sepOk, format ["dStart=%1m -> dEnd=%2m", round (_dStart * 10) / 10, round (_dEnd * 10) / 10]] call _assert;
    {deleteVehicle _x;} forEach (crew _sw1 + [_sw1] + crew _sw2 + [_sw2]);

    // -------------------------------------------------------------------------
    // TEST 18: Realistic 12GA FRAG-12 HEDP Ballistics (Hurts UGV, NOT a Tank-Killer!)
    // -------------------------------------------------------------------------
    private _f12CfgOk = (getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_FRAG12" >> "explosive") >= 0.5) &&
        {(getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_FRAG12" >> "hit") >= 45)} &&
        {(getNumber (configFile >> "CfgAmmo" >> "MDU_Ammo_12GA_FRAG12" >> "hit") <= 70)} &&
        {("MDU_7Rnd_12GA_CUAS_FRAG12" in (getArray (configFile >> "CfgMagazineWells" >> "gm_magazineWell_12ga_7rnd" >> "MDU_Magazines")))} &&
        {("MDU_20Rnd_12GA_CUAS_FRAG12" in (getArray (configFile >> "CfgMagazineWells" >> "AA40_12Gauge" >> "MDU_Magazines")))};

    // Fire 2 live FRAG-12 slugs into an unarmored UGV vs an MBT hull (T-100 Varsuk)
    private _testUgv = createVehicle ["O_UGV_01_F", [9500, 9500, 0], [], 0, "NONE"];
    private _testMbt = createVehicle ["O_MBT_02_cannon_F", [9560, 9500, 0], [], 0, "NONE"];
    sleep 0.25;
    for "_shot" from 1 to 2 do {
        private _pU = createVehicle ["MDU_Ammo_12GA_FRAG12", [9500, 9485, 1.3], [], 0, "CAN_COLLIDE"];
        _pU setPosASL ((getPosASL _testUgv) vectorAdd [0, -10, 1.1]);
        _pU setVelocity [0, 480, 0];
        private _pM = createVehicle ["MDU_Ammo_12GA_FRAG12", [9560, 9485, 1.3], [], 0, "CAN_COLLIDE"];
        _pM setPosASL ((getPosASL _testMbt) vectorAdd [0, -10, 1.3]);
        _pM setVelocity [0, 480, 0];
        sleep 0.25;
    };
    private _ugvDmg = damage _testUgv;
    private _mbtHull = _testMbt getHitPointDamage "HitHull";
    private _mbtSafe = (alive _testMbt) && {_mbtHull < 0.25};
    private _ugvHitOk = (_ugvDmg > 0.10) || {(_testUgv getHitPointDamage "HitEngine") > 0.10} || {(_testUgv getHitPointDamage "HitHull") > 0.10};
    ["T18_Frag12_Realistic_Ballistics", _f12CfgOk && _ugvHitOk && _mbtSafe, format ["cfg=%1 ugvDmg=%2 mbtAlive=%3 mbtHull=%4", _f12CfgOk, round (_ugvDmg * 100) / 100, alive _testMbt, round (_mbtHull * 100) / 100]] call _assert;
    {deleteVehicle _x;} forEach [_testUgv, _testMbt];

    // -------------------------------------------------------------------------
    // TEST 19: 5-Category Target Filter Mask, Hard Strike Transit/Hover, EW Gun ESM & Custom Textures
    // -------------------------------------------------------------------------
    private _cmdUnit = (createGroup west) createUnit ["B_Soldier_F", [10000, 10000, 0], [], 0, "CAN_COLLIDE"];
    private _bluD = createVehicle ["B_UAV_01_F", [10000, 10020, 45], [], 0, "FLY"];
    createVehicleCrew _bluD;
    _bluD setPosATL [10000, 10020, 45];
    _bluD engineOn true;

    private _opInf = (createGroup east) createUnit ["O_Soldier_F", [10000, 10110, 0], [], 0, "CAN_COLLIDE"];
    private _opCar = createVehicle ["O_MRAP_02_F", [10040, 10110, 0], [], 0, "NONE"];
    createVehicleCrew _opCar;
    private _opTnk = createVehicle ["O_MBT_02_cannon_F", [10080, 10110, 0], [], 0, "NONE"];
    createVehicleCrew _opTnk;
    sleep 0.25;

    // 1) Infantry ONLY mask -> must pick _opInf
    [_bluD, "SET_MASK", _cmdUnit, [true, false, false, false, false]] call MDU_fnc_issueDroneOrder;
    private _pickInf = [_bluD, west, 400, "ALL", false] call MDU_fnc_aiFindTarget;

    // 2) Heavy Armor ONLY mask -> must pick _opTnk (not _opCar or _opInf!)
    [_bluD, "SET_MASK", _cmdUnit, [false, false, true, false, false]] call MDU_fnc_issueDroneOrder;
    private _pickArmor = [_bluD, west, 400, "ALL", false] call MDU_fnc_aiFindTarget;

    // 3) Light Vehicles ONLY mask -> must pick _opCar (not _opTnk or _opInf!)
    [_bluD, "SET_MASK", _cmdUnit, [false, true, false, false, false]] call MDU_fnc_issueDroneOrder;
    private _pickLight = [_bluD, west, 400, "ALL", false] call MDU_fnc_aiFindTarget;

    private _maskOk = (_pickInf isEqualTo _opInf) && {_pickArmor isEqualTo _opTnk} && {_pickLight isEqualTo _opCar};

    // 4) Hard Strike: inbound >110m sets _transitOnly=true; arriving at coordinate flips _transitOnly=false with tight 24m hover!
    private _emptyCoord = [10450, 10450, getTerrainHeightASL [10450, 10450]];
    [_bluD, "STRIKE_HARD", _cmdUnit, _emptyCoord] call MDU_fnc_issueDroneOrder;
    private _ancFar = [_bluD, [10000, 10000, 0], 180] call MDU_fnc_aiGetAnchor;
    private _farTransit = (_ancFar param [4, false]);
    _bluD setPosASL [_emptyCoord select 0, _emptyCoord select 1, (_emptyCoord select 2) + 35];
    private _ancNear = [_bluD, [10000, 10000, 0], 180] call MDU_fnc_aiGetAnchor;
    private _arrivedHover = (!(_ancNear param [4, true])) && {(_ancNear param [1, 999]) <= 30};

    // 5) Active EW Gun TX beacon detected by hostile ESM scanner (MDU_fnc_scanJammers)
    _opInf setVariable ["mdu_ew_txActive", [true, 180, 1], true];
    mdu_esm_aiJamCacheT = -10;
    private _gunEsm = [_cmdUnit, 600, true] call MDU_fnc_scanJammers;
    private _gunEsmOk = (_gunEsm findIf {(_x select 0) isEqualTo _opInf}) >= 0;

    // 6) Custom .paa texture configs live on Launcher, Backpacks, Rifle Mags & Terminal
    private _texCfgOk =
        ((toLower (getText (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "picture"))) find "mdu_cuas_launcher_ca" >= 0) &&
        {(count (getArray (configFile >> "CfgWeapons" >> "MDU_Launcher_CUAS" >> "hiddenSelectionsTextures"))) == 2} &&
        {(toLower (getText (configFile >> "CfgWeapons" >> "MDU_UavTerminal_B" >> "picture"))) find "mdu_terminal_ca" >= 0} &&
        {(toLower (getText (configFile >> "CfgMagazines" >> "MDU_30Rnd_556x45_CUAS_Shot" >> "picture"))) find "mdu_mag_stanag_shot_ca" >= 0};

    ["T19_TargetMask_HardStrike_PvpEsm_Tex", _maskOk && _farTransit && _arrivedHover && _gunEsmOk && _texCfgOk, format ["mask=%1 farTrans=%2 arrHov=%3 gunEsm=%4 tex=%5", _maskOk, _farTransit, _arrivedHover, _gunEsmOk, _texCfgOk]] call _assert;
    {deleteVehicle _x;} forEach (crew _bluD + [_bluD] + crew _opCar + [_opCar] + crew _opTnk + [_opTnk, _opInf, _cmdUnit]);

    // -------------------------------------------------------------------------
    // TEST 20: Optical Laser Dazzler (AI Blind + Fiber-Optic) & Automated HEL Laser Turret Kill
    // -------------------------------------------------------------------------
    private _dazCfgOk = (isClass (configFile >> "CfgWeapons" >> "MDU_Antenna_Dazzler")) &&
        {("MDU_Antenna_Dazzler" in (getArray (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "WeaponSlotsInfo" >> "MuzzleSlot3" >> "compatibleItems")))} &&
        {((["MDU_Antenna_Dazzler"] call MDU_fnc_getAntennaRole) == "DAZZLER")} &&
        {(isClass (configFile >> "CfgVehicles" >> "MDU_Module_LaserTurret"))};

    // Verify Optical Dazzler blinds an AI drone (causes fn_aiFindTarget to return objNull for 6.5s!)
    private _dazTgt = createVehicle ["O_UAV_01_F", [10800, 10800, 45], [], 0, "FLY"];
    createVehicleCrew _dazTgt;
    _dazTgt setPosATL [10800, 10800, 45];
    _dazTgt engineOn true;
    _dazTgt setVariable ["mdu_isFiberOptic", true, true];
    private _bluSpot = (createGroup west) createUnit ["B_Soldier_F", [10800, 10860, 0], [], 0, "CAN_COLLIDE"];
    sleep 0.25;
    private _seesBefore = !isNull ([_dazTgt, east, 300, "ALL", false] call MDU_fnc_aiFindTarget);
    [_dazTgt, _bluSpot, 6.5, false] call MDU_fnc_dazzleDroneLocal;
    private _blindedAfter = isNull ([_dazTgt, east, 300, "ALL", false] call MDU_fnc_aiFindTarget);

    // Regression guard: dazzling a parked grounded drone must NEVER rocket-lift it into the sky!
    private _gndDaz = createVehicle ["O_UAV_01_F", [10820, 10800, 0], [], 0, "CAN_COLLIDE"];
    createVehicleCrew _gndDaz;
    _gndDaz setPosATL [10820, 10800, 0];
    _gndDaz engineOn false;
    [_gndDaz, _bluSpot, 6.5, false] call MDU_fnc_dazzleDroneLocal;
    private _gndNoLift = ((velocity _gndDaz) select 2) < 0.5 && {((getPosATL _gndDaz) select 2) < 0.8};

    // Verify Automated HEL Laser Turret tracks & thermally kills an RF-immune FIBER-OPTIC UAV with 0 ammo!
    private _helVeh = createVehicle ["B_APC_Tracked_01_AA_F", [11200, 11200, 0], [], 0, "NONE"];
    createVehicleCrew _helVeh;
    [_helVeh, 700, 4, 1.4, "DRONES"] call MDU_fnc_startLaserTurret;

    private _foHelTgt = createVehicle ["O_UAV_01_F", [11200, 11340, 65], [], 0, "FLY"];
    createVehicleCrew _foHelTgt;
    _foHelTgt setPosATL [11200, 11340, 65];
    _foHelTgt engineOn true;
    _foHelTgt setVariable ["mdu_isFiberOptic", true, true];

    private _helStart = diag_tickTime;
    private _beamSeen = false;
    waitUntil {
        sleep 0.25;
        if (((_helVeh getVariable ["mdu_laser_beam", []]) param [0, false])) then {_beamSeen = true;};
        (_foHelTgt getVariable ["mdu_jammed", false]) || {!alive _foHelTgt} || {(diag_tickTime - _helStart) > 8.0}
    };
    private _helKilledFo = (_foHelTgt getVariable ["mdu_jammed", false]) || {!alive _foHelTgt};

    ["T20_Laser_Dazzler_And_HEL_Turret", _dazCfgOk && _seesBefore && _blindedAfter && _gndNoLift && _beamSeen && _helKilledFo, format ["cfg=%1 sees=%2 blind=%3 gndNoLift=%4 beam=%5 foBurn=%6", _dazCfgOk, _seesBefore, _blindedAfter, _gndNoLift, _beamSeen, _helKilledFo]] call _assert;
    {deleteVehicle _x;} forEach (crew _dazTgt + [_dazTgt, _bluSpot] + crew _gndDaz + [_gndDaz] + crew _helVeh + [_helVeh] + crew _foHelTgt + [_foHelTgt]);

    // -------------------------------------------------------------------------
    // TEST 21: Disposable Anti-Drone Net Tube (35m Throw Config + Fiber-Optic Catch + Range Limit!)
    // -------------------------------------------------------------------------
    private _netCfgOk = isClass (configFile >> "CfgMagazines" >> "MDU_NetLauncher_Tube") &&
        {isClass (configFile >> "CfgAmmo" >> "MDU_Ammo_NetLauncher")} &&
        {((toLower (getText (configFile >> "CfgAmmo" >> "MDU_Ammo_NetLauncher" >> "model"))) find "flare_yellow") >= 0} &&
        {((toLower (getText (configFile >> "CfgMagazines" >> "MDU_NetLauncher_Tube" >> "model"))) find "flare_yellow") >= 0} &&
        {"MDU_NetLauncher_Muzzle" in (getArray (configFile >> "CfgWeapons" >> "Throw" >> "muzzles"))} &&
        {isClass (configFile >> "CfgRemoteExec" >> "Functions" >> "MDU_fnc_netVisualSync")};

    private _netGrp = createGroup [west, true];
    private _netShooter = _netGrp createUnit ["B_Soldier_F", [11600, 11600, 0], [], 0, "NONE"];
    _netShooter addMagazine "MDU_NetLauncher_Tube";

    // Target 1: RF-immune Fiber-Optic UAV 22m north, 5m up -> MUST be caught by weighted Kevlar net!
    private _netFo = createVehicle ["O_UAV_01_F", [11600, 11622, 6], [], 0, "FLY"];
    createVehicleCrew _netFo;
    _netFo setPosASL [11600, 11622, (getTerrainHeightASL [11600, 11622]) + 5];
    _netFo engineOn true;
    _netFo setVariable ["mdu_isFiberOptic", true, true];

    // Target 2: Out-of-range UAV 58m east (beyond 35m max net range) -> MUST stay unjammed!
    private _netFar = createVehicle ["O_UAV_01_F", [11658, 11600, 8], [], 0, "FLY"];
    createVehicleCrew _netFar;
    _netFar setPosASL [11658, 11600, (getTerrainHeightASL [11658, 11600]) + 7];
    _netFar engineOn true;

    private _o1 = (eyePos _netShooter) vectorAdd [0, 0.5, 0];
    private _d1 = vectorNormalized ((getPosASL _netFo) vectorDiff _o1);
    [_netShooter, _o1, _d1, objNull] call MDU_fnc_fireNetLauncher;

    private _d2 = vectorNormalized ((getPosASL _netFar) vectorDiff _o1);
    [_netShooter, _o1, _d2, objNull] call MDU_fnc_fireNetLauncher;

    private _netEnd = diag_tickTime + 2.4;
    waitUntil {sleep 0.1; (_netFo getVariable ["mdu_jammed", false]) || {diag_tickTime > _netEnd}};
    sleep 0.4;
    private _netCaughtFo = (_netFo getVariable ["mdu_jammed", false]) && {(fuel _netFo == 0) || {!alive _netFo}};
    private _netFarSafe  = !(_netFar getVariable ["mdu_jammed", false]);
    ["T21_NetLauncher_FiberOptic_Catch", _netCfgOk && _netCaughtFo && _netFarSafe, format ["cfg=%1 foCaught=%2 farSafe=%3", _netCfgOk, _netCaughtFo, _netFarSafe]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _netFo + [_netFo] + crew _netFar + [_netFar, _netShooter]);
    deleteGroup _netGrp;

    // -------------------------------------------------------------------------
    // TEST 22: Roadside AMBUSH Sleeper Drone (0 RF Silence -> Enemy Enters -> Vertical Pop-Up!)
    // -------------------------------------------------------------------------
    private _ambObsGrp = createGroup [west, true];
    private _ambObs = _ambObsGrp createUnit ["B_Soldier_F", [12000, 11780, 0], [], 0, "NONE"];
    private _ambDrn = createVehicle ["O_UAV_01_F", [12000, 12000, 0.08], [], 0, "NONE"];
    createVehicleCrew _ambDrn;
    _ambDrn setPosATL [12000, 12000, 0.08];
    _ambDrn engineOn false;
    _ambDrn setVariable ["mdu_ai_alwaysActive", true, true];
    [_ambDrn, "AMBUSH", [AGLToASL [12000, 12000, 0], 115, 320, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    sleep 0.8;
    mdu_core_cacheTime = -10;
    private _ambScanWhileSleep = [_ambObs, 500, false] call MDU_fnc_scanDrones;
    private _ambSilentOk = (_ambDrn getVariable ["mdu_ai_sleeping", false]) && {!(isEngineOn _ambDrn)} && {(_ambScanWhileSleep findIf {(_x select 0) isEqualTo _ambDrn}) < 0};

    // Move BLUFOR scout into the 115m ambush zone (75m away, clear VR LOS) -> sleeper MUST wake up & pop up!
    _ambObs setPosATL [12000, 11925, 0];
    private _ambWakeEnd = diag_tickTime + 5.0;
    waitUntil {sleep 0.15; (!(_ambDrn getVariable ["mdu_ai_sleeping", true]) && {((getPosATL _ambDrn) select 2) > 4.0}) || {diag_tickTime > _ambWakeEnd}};
    private _ambWokeOk = !(_ambDrn getVariable ["mdu_ai_sleeping", true]) && {isEngineOn _ambDrn} && {((getPosATL _ambDrn) select 2) > 4.0};
    ["T22_Ambush_Sleeper_Stealth_And_Wakeup", _ambSilentOk && _ambWokeOk, format ["silent=%1 woke=%2 alt=%3m", _ambSilentOk, _ambWokeOk, round ((getPosATL _ambDrn) select 2)]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _ambDrn + [_ambDrn, _ambObs]);
    deleteGroup _ambObsGrp;

    // -------------------------------------------------------------------------
    // TEST 23: High-Altitude RELAY Swarm Coordinator (1.45x Spot Boost + Degrades on Kill!)
    // -------------------------------------------------------------------------
    private _relTgtGrp = createGroup [west, true];
    private _relTgt = _relTgtGrp createUnit ["B_Soldier_F", [12400, 12800, 0], [], 0, "NONE"];
    private _relNode = createVehicle ["O_UAV_01_F", [12400, 12450, 160], [], 0, "FLY"];
    createVehicleCrew _relNode;
    _relNode setPosATL [12400, 12450, 160];
    _relNode engineOn true;
    _relNode setVariable ["mdu_ai_alwaysActive", true, true];
    [_relNode, "RELAY", [AGLToASL [12400, 12600, 160], 220, 600, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    private _relSlave = createVehicle ["O_UAV_01_F", [12400, 12550, 50], [], 0, "FLY"];
    createVehicleCrew _relSlave;
    _relSlave setPosATL [12400, 12550, 50];
    _relSlave engineOn true;
    _relSlave setVariable ["mdu_ai_alwaysActive", true, true];
    [_relSlave, "STALKER", [AGLToASL [12400, 12600, 50], 140, 200, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

    private _relEnd = diag_tickTime + 4.5;
    waitUntil {sleep 0.2; (time < (_relSlave getVariable ["mdu_ai_relayBoostUntil", -999])) || {diag_tickTime > _relEnd}};
    private _relFlagOk = _relNode getVariable ["mdu_ai_isRelay", false];
    private _relBoosted = time < (_relSlave getVariable ["mdu_ai_relayBoostUntil", -999]);
    // 250m target is beyond base 200m range, ONLY spottable because Relay grants 1.45x (290m) boost!
    private _relSpot250 = ([_relSlave, east, 200, "ALL", false] call MDU_fnc_aiFindTarget) isEqualTo _relTgt;
    _relNode setDamage 1;
    sleep 0.45;
    private _relCleared = !(_relNode getVariable ["mdu_ai_isRelay", true]);
    ["T23_Relay_Coordinator_Boost_And_Degrade", _relFlagOk && _relBoosted && _relSpot250 && _relCleared, format ["flag=%1 boost=%2 spot250=%3 cleared=%4", _relFlagOk, _relBoosted, _relSpot250, _relCleared]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _relNode + [_relNode] + crew _relSlave + [_relSlave, _relTgt]);
    deleteGroup _relTgtGrp;

    // -------------------------------------------------------------------------
    // TEST 24: Heavy 14 kg "Baba Yaga" Bunker-Buster + Building-Hunter Roof Demolition!
    // -------------------------------------------------------------------------
    private _bHouse = createVehicle ["Land_Cargo_House_V1_F", [12800, 12800, 0], [], 0, "NONE"];
    _bHouse setPosATL [12800, 12800, 0];
    private _bPosAll = _bHouse buildingPos -1;
    private _inHousePos = if !(_bPosAll isEqualTo []) then {_bPosAll select 0} else {[12800, 12800, 0.4]};
    private _bGrp = createGroup [west, true];
    private _bMan = _bGrp createUnit ["B_Soldier_F", _inHousePos, [], 0, "CAN_COLLIDE"];
    _bMan setPosATL _inHousePos;
    doStop _bMan;

    private _baba = createVehicle ["O_UAV_01_F", [12800, 12804, 56], [], 0, "FLY"];
    createVehicleCrew _baba;
    _baba setPosATL [12800, 12804, 56];
    _baba engineOn true;
    _baba setVariable ["mdu_ai_alwaysActive", true, true];
    [_baba, "DROPPER", [AGLToASL [12800, 12800, 56], 120, 380, 1, "MDU_BUNKER_14KG", "ALL"]] call MDU_fnc_startDroneAI;

    private _bEnd = diag_tickTime + 14.0;
    waitUntil {sleep 0.25; ((_baba getVariable ["mdu_dropper_bunkerHits", 0]) >= 1) || {diag_tickTime > _bEnd}};
    sleep 0.45;
    private _bFlag = _baba getVariable ["mdu_ai_bunkerBuster", false];
    private _bDrops = _baba getVariable ["mdu_dropper_drops", 0];
    private _bHits  = _baba getVariable ["mdu_dropper_bunkerHits", 0];
    private _bHouseDmg = damage _bHouse;
    ["T24_BabaYaga_14kg_BuildingHunter", _bFlag && {_bDrops >= 1} && {_bHits >= 1} && {_bHouseDmg > 0.25}, format ["flag=%1 drops=%2 hits=%3 houseDmg=%4", _bFlag, _bDrops, _bHits, round (_bHouseDmg * 100) / 100]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _baba + [_baba, _bMan, _bHouse]);
    deleteGroup _bGrp;

    // -------------------------------------------------------------------------
    // TEST 25: 40mm UGL Drone40 Suite (UGL MagWells + Recon / HE / 65m Airborne Jammer Unfold!)
    // -------------------------------------------------------------------------
    private _glMuz = (getArray (configFile >> "CfgWeapons" >> "arifle_SPAR_01_GL_blk_F" >> "muzzles")) param [1, "EGLM"];
    private _glCompat = (compatibleMagazines ["arifle_SPAR_01_GL_blk_F", _glMuz]) apply {toLower _x};
    private _glWellsOk = (["mdu_1rnd_40mm_drone40_recon","mdu_1rnd_40mm_drone40_he","mdu_1rnd_40mm_drone40_jammer","mdu_1rnd_40mm_pike_sal"] findIf {!(_x in _glCompat)}) < 0;
    private _glGrp = createGroup [west, true];
    private _glMan = _glGrp createUnit ["B_Soldier_F", [13000, 13000, 0], [], 0, "NONE"];

    private _uavsPre40 = +allUnitsUAV;
    [_glMan, "RECON",  [13000, 13060, (getTerrainHeightASL [13000, 13060]) + 45], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    [_glMan, "HE",     [13050, 13060, (getTerrainHeightASL [13050, 13060]) + 45], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    [_glMan, "JAMMER", [13100, 13060, (getTerrainHeightASL [13100, 13060]) + 45], [0, 1, 0], []] call MDU_fnc_deployDrone40Server;
    sleep 0.7;
    private _d40New = (allUnitsUAV - _uavsPre40) select {alive _x && {_x getVariable ["mdu_isDrone40", false]}};
    private _d40Rec = (_d40New findIf {(_x getVariable ["mdu_drone40Variant", ""]) == "RECON" && {_x getVariable ["mdu_ai_running", false]}}) >= 0;
    private _d40He  = (_d40New findIf {(_x getVariable ["mdu_drone40Variant", ""]) == "HE" && {_x getVariable ["mdu_ai_running", false]}}) >= 0;
    private _d40Jam = (_d40New findIf {(_x getVariable ["mdu_drone40Variant", ""]) == "JAMMER" && {((_x getVariable ["mdu_jammerState", [false]]) param [0, false])}}) >= 0;
    ["T25_40mm_Drone40_All3Variants", _glWellsOk && _d40Rec && _d40He && _d40Jam, format ["wells=%1 spawned=%2 rec=%3 he=%4 jam65=%5", _glWellsOk, count _d40New, _d40Rec, _d40He, _d40Jam]] call _assert;
    {private _u = _x; {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _u + [_u]);} forEach _d40New;

    // -------------------------------------------------------------------------
    // TEST 26: 40mm Pike SAL Laser-Guided Mini-Missile (Soft-Launch -> Ignite -> Curve 35m onto Laser!)
    // -------------------------------------------------------------------------
    // Target MRAP is 230m north AND 35m EAST of straight aim line -> ONLY hits if Pike SAL laser guidance curves onto LaserTargetW!
    private _pkMrap = createVehicle ["O_MRAP_02_F", [13235, 13430, 0], [], 0, "NONE"];
    _pkMrap setPosATL [13235, 13430, 0];
    private _pkLaser = createVehicle ["LaserTargetW", [13235, 13430, 0.8], [], 0, "CAN_COLLIDE"];
    _pkLaser setPosASL ((getPosASL _pkMrap) vectorAdd [0, 0, 0.65]);

    private _pkShell = createVehicle ["MDU_Ammo_40mm_Pike_Launch", [13200, 13204, 2.0], [], 0, "CAN_COLLIDE"];
    _pkShell setPosASL [13200, 13204, (getTerrainHeightASL [13200, 13204]) + 2.5];
    _pkShell setVelocity [0, 52, 2.5]; // Fired straight NORTH (35m left of target!)
    [_glMan, _pkShell] call MDU_fnc_launchPikeMissile;

    private _pkEnd = diag_tickTime + 5.5;
    waitUntil {sleep 0.15; ((damage _pkMrap) > 0.10) || {diag_tickTime > _pkEnd}};
    sleep 0.25;
    private _pkGuided = (_glMan getVariable ["mdu_pike_lastGuided", [false]]) param [0, false];
    private _pkDmg = damage _pkMrap;
    private _pkHits = (getAllHitPointsDamage _pkMrap) param [2, [0]];
    private _pkMaxHit = if !(_pkHits isEqualTo []) then {selectMax _pkHits} else {0};
    ["T26_40mm_Pike_SAL_LaserGuided", _pkGuided && {_pkDmg > 0.10} && {_pkMaxHit >= 0.40}, format ["salLocked=%1 mrapDmg=%2 maxHitPt=%3 (35m off-axis curve!)", _pkGuided, round (_pkDmg * 100) / 100, round (_pkMaxHit * 100) / 100]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach [_pkMrap, _pkLaser, _glMan];
    deleteGroup _glGrp;

    // -------------------------------------------------------------------------
    // TEST 27: Connected Swarm Orders, Rapid Order Spam Token Safety & Dropper Air-Filter Safety
    // -------------------------------------------------------------------------
    private _ordGrp = createGroup [west, true];
    private _ordCmd = _ordGrp createUnit ["B_Soldier_F", [13300, 13300, 0], [], 0, "NONE"];
    private _ordFpv = createVehicle ["B_UAV_01_F", [13300, 13330, 40], [], 0, "FLY"];
    createVehicleCrew _ordFpv;
    _ordFpv setPosATL [13300, 13330, 40];
    _ordFpv engineOn true;
    _ordFpv setVariable ["mdu_hijacked", true, true];
    _ordFpv setVariable ["mdu_ai_stop", true, true];
    // Rapid order spam (must NEVER leave mdu_ai_running=false or orphan loops!)
    [_ordFpv, "ESCORT",        _ordCmd, objNull] call MDU_fnc_issueDroneOrder;
    [_ordFpv, "INTERCEPT_AIR", _ordCmd, objNull] call MDU_fnc_issueDroneOrder;
    [_ordFpv, "STRIKE_HARD",   _ordCmd, AGLToASL [13700, 13700, 0]] call MDU_fnc_issueDroneOrder;
    [_ordFpv, "GUARD",         _ordCmd, objNull] call MDU_fnc_issueDroneOrder;
    [_ordFpv, "ESCORT",        _ordCmd, objNull] call MDU_fnc_issueDroneOrder;
    sleep 0.45;
    private _spamOk = (_ordFpv getVariable ["mdu_ai_running", false]) && {!(_ordFpv getVariable ["mdu_hijacked", true])} && {(_ordFpv getVariable ["mdu_ai_order", ""]) == "ESCORT"} && {(_ordFpv getVariable ["mdu_ai_orderGen", 0]) >= 5};
    ([_ordFpv, getPosASL _ordFpv, 180] call MDU_fnc_aiGetAnchor) params ["", "", "", "", "", ["_escCap", 0]];

    // Dropper role-safety: even with DRONES ticked in targetMask, Dropper MUST NOT bomb flying Air targets!
    private _ordDrop = createVehicle ["B_UAV_01_F", [13320, 13330, 50], [], 0, "FLY"];
    createVehicleCrew _ordDrop;
    _ordDrop setVariable ["mdu_ai_style", "DROPPER", true];
    _ordDrop setVariable ["mdu_ai_targetMask", [false, false, false, false, true], true];
    private _ordAirE = createVehicle ["O_UAV_01_F", [13320, 13410, 55], [], 0, "FLY"];
    createVehicleCrew _ordAirE;
    _ordAirE setPosATL [13320, 13410, 55];
    private _dropPicksAir = [_ordDrop, west, 350, "ALL", false] call MDU_fnc_aiFindTarget;
    _ordDrop setVariable ["mdu_ai_style", "INTERCEPTOR", true];
    private _intPicksAir = [_ordDrop, west, 350, "ALL", false] call MDU_fnc_aiFindTarget;
    ["T27_SwarmOrders_TokenSpam_And_DropperSafe", _spamOk && {_escCap == 200} && {isNull _dropPicksAir} && {_intPicksAir isEqualTo _ordAirE}, format ["spamOk=%1 escCap=%2 dropAir=%3 intAir=%4", _spamOk, _escCap, isNull _dropPicksAir, _intPicksAir isEqualTo _ordAirE]] call _assert;
    {private _u = _x; {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _u + [_u]);} forEach [_ordFpv, _ordDrop, _ordAirE];
    deleteVehicle _ordCmd;
    deleteGroup _ordGrp;

    // -------------------------------------------------------------------------
    // TEST 28: Anti-Drone Net Physics (CamoNet + Wire Fence Catch, Tear & Smart Gap Find!)
    // -------------------------------------------------------------------------
    private _nCtr = [13500, 13500, 0];
    private _cNet = createVehicle ["CamoNet_BLUFOR_big_F", _nCtr, [], 0, "CAN_COLLIDE"];
    _cNet setPosATL _nCtr;
    private _fN = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fN setDir 0;  _fN setPosATL (_nCtr getPos [4.0, 0]);
    private _fE = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fE setDir 90; _fE setPosATL (_nCtr getPos [4.0, 90]);
    private _fW = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fW setDir 90; _fW setPosATL (_nCtr getPos [4.0, 270]);
    private _fS = createVehicle ["Land_Net_Fence_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fS setDir 0;  _fS setPosATL (_nCtr getPos [4.0, 180]);
    private _fBroken = createVehicle ["Land_Net_FenceD_8m_F", [0,0,0], [], 0, "CAN_COLLIDE"]; _fBroken setPosATL (_nCtr getPos [18, 90]);

    private _nGrp = createGroup [west, true];
    private _nMan = _nGrp createUnit ["B_Soldier_F", _nCtr, [], 0, "CAN_COLLIDE"];
    _nMan setPosATL _nCtr;
    private _nFpv1 = createVehicle ["O_Crocus_AP", _nCtr vectorAdd [0, 0, 12], [], 0, "FLY"];
    if (isNull _nFpv1) then {_nFpv1 = createVehicle ["O_UAV_01_F", _nCtr vectorAdd [0, 0, 12], [], 0, "FLY"];};
    createVehicleCrew _nFpv1;
    _nFpv1 setPosATL (_nCtr vectorAdd [0, 0, 12]);

    private _isNetOk = (["IS_NET", [_cNet]] call MDU_fnc_aiCheckDroneNet) && {!(["IS_NET", [_fBroken]] call MDU_fnc_aiCheckDroneNet)};
    (["FIND_GAP", [_nFpv1, _nMan, (getPosASL _nMan) vectorAdd [0, 0, 1.1]]] call MDU_fnc_aiCheckDroneNet) params ["_blkSeal", "", "_gapSeal"];
    // Tear South fence panel -> smart FPV MUST now detect the open South gap!
    _fS setVariable ["mdu_net_torn", true, true];
    (["FIND_GAP", [_nFpv1, _nMan, (getPosASL _nMan) vectorAdd [0, 0, 1.1]]] call MDU_fnc_aiCheckDroneNet) params ["_blkGap", "", "_gapOpen"];

    // Test physical entanglement (low speed, forceTear=false) then breach tear (forceTear=true) through CamoNet canopy!
    private _cASL = getPosASL _cNet;
    _nFpv1 setVelocity [0, 0, -5];
    private _caughtOk = ["CHECK_HIT", [_nFpv1, _cASL vectorAdd [0, 0, 6.0], _cASL vectorAdd [0, 0, 0.5], "DemoCharge_Remote_Ammo", false]] call MDU_fnc_aiCheckDroneNet;
    private _nFpv2 = createVehicle ["O_UAV_01_F", _nCtr vectorAdd [0, 0, 12], [], 0, "FLY"];
    createVehicleCrew _nFpv2;
    private _tornHitOk = ["CHECK_HIT", [_nFpv2, _cASL vectorAdd [0, 0, 6.0], _cASL vectorAdd [0, 0, 0.5], "DemoCharge_Remote_Ammo", true]] call MDU_fnc_aiCheckDroneNet;
    private _netTornNow = (_cNet getVariable ["mdu_net_torn", false]) && {!(["IS_NET", [_cNet]] call MDU_fnc_aiCheckDroneNet)};
    ["T28_AntiDroneNet_Catch_Tear_And_GapFind", _isNetOk && {_blkSeal} && {_gapSeal isEqualTo []} && {_blkGap} && {!(_gapOpen isEqualTo [])} && {_caughtOk} && {_tornHitOk} && {_netTornNow}, format ["isNet=%1 sealBlk=%2/%3 gapFound=%4 caught=%5 tore=%6", _isNetOk, _blkSeal, count _gapSeal, count _gapOpen, _caughtOk, _netTornNow]] call _assert;
    {private _u = _x; {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _u + [_u]);} forEach [_nFpv1, _nFpv2];
    {if (!isNull _x) then {deleteVehicle _x;};} forEach [_cNet, _fN, _fE, _fW, _fS, _fBroken, _nMan];
    deleteGroup _nGrp;

    // -------------------------------------------------------------------------
    // TEST 29: Baba Yaga 1x Clamped Bomb + Zero Orphan Satchel on Kill + Module #12 DroneNet
    // -------------------------------------------------------------------------
    private _byCls = if (isClass (configFile >> "CfgVehicles" >> "O_UAV_06_F")) then {"O_UAV_06_F"} else {"O_UAV_01_F"};
    private _byDrn = createVehicle [_byCls, [13700, 13700, 55], [], 0, "FLY"];
    createVehicleCrew _byDrn;
    _byDrn setPosATL [13700, 13700, 55];
    _byDrn engineOn true;
    [_byDrn, "DROPPER", [AGLToASL [13700, 13700, 55], 120, 320, 4, "MDU_BUNKER_14KG", "ALL"]] call MDU_fnc_startDroneAI;
    sleep 0.35;
    private _byBomb = _byDrn getVariable ["mdu_dropper_carriedBomb", objNull];
    private _hadBomb = (!isNull _byBomb) && {(_byBomb distance _byDrn) < 1.5};
    _byDrn setDamage 1;
    sleep 0.25;
    private _noOrphan = isNull _byBomb;

    // Verify Module #12 MDU_Module_DroneNet (INTACT + TORN modes)
    private _modNetCfg = isClass (configFile >> "CfgVehicles" >> "MDU_Module_DroneNet");
    private _dnLgG = createGroup sideLogic;
    private _dnLg = _dnLgG createUnit ["Logic", [13710, 13700, 0], [], 0, "NONE"];
    private _dnProp = createVehicle ["Land_HBarrier_3_F", [13715, 13700, 0], [], 0, "NONE"];
    _dnLg setVariable ["NetState", "INTACT"];
    [_dnLg, [_dnProp], true] call MDU_fnc_moduleDroneNet;
    private _modIntact = _dnProp getVariable ["mdu_isDroneNet", false];
    _dnLg setVariable ["NetState", "TORN"];
    [_dnLg, [_dnProp], true] call MDU_fnc_moduleDroneNet;
    private _modTorn = _dnProp getVariable ["mdu_net_torn", false];
    ["T29_BabaYaga_NoOrphan_And_ModuleDroneNet", _hadBomb && {_noOrphan} && {_modNetCfg} && {_modIntact} && {_modTorn}, format ["hadBomb=%1 noOrphan=%2 modCfg=%3 intact=%4 torn=%5", _hadBomb, _noOrphan, _modNetCfg, _modIntact, _modTorn]] call _assert;
    {if (!isNull _x) then {deleteVehicle _x;};} forEach (crew _byDrn + [_byDrn, _dnLg, _dnProp]);
    deleteGroup _dnLgG;

    // -------------------------------------------------------------------------
    // TEST 30: Optical Laser Dazzler 100m Infantry Blinding + Clean Skill Restore!
    // -------------------------------------------------------------------------
    private _dzGrp = createGroup [east, true];
    private _dzSol = _dzGrp createUnit ["O_Soldier_F", [13800, 13800, 0], [], 0, "NONE"];
    _dzSol setSkill ["aimingAccuracy", 0.65];
    private _acc0 = _dzSol skill "aimingAccuracy";
    [_dzSol, objNull, 2.2] call MDU_fnc_dazzleUnitLocal;
    private _accDaz = _dzSol skill "aimingAccuracy";
    private _supDaz = getSuppression _dzSol;
    sleep 2.8;
    private _accRest = _dzSol skill "aimingAccuracy";
    ["T30_Dazzler_InfantryBlind_And_Restore", (_accDaz < (_acc0 * 0.45)) && {_supDaz > 0.3} && {(abs (_accRest - _acc0)) < 0.05}, format ["acc0=%1 accDaz=%2 sup=%3 accRest=%4", round (_acc0 * 100) / 100, round (_accDaz * 100) / 100, round (_supDaz * 100) / 100, round (_accRest * 100) / 100]] call _assert;
    deleteVehicle _dzSol;
    deleteGroup _dzGrp;

    // -------------------------------------------------------------------------
    // TEST 31: Platform-Specific AI (Fixed-Wing / Heavy Heli / ED-1E Safe) & 450nm Violet Dazzler CBA!
    // -------------------------------------------------------------------------
    private _vColOk = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", ""]) == "VIOLET";
    private _pFw = createVehicle ["B_UAV_02_dynamicLoadout_F", [14500, 14500, 300], [], 0, "FLY"];
    createVehicleCrew _pFw; _pFw setPosASL [14500, 14500, 300]; _pFw setVelocity [0, 70, 0]; _pFw engineOn true;
    private _pFal = createVehicle ["B_T_UAV_03_dynamicLoadout_F", [14600, 14600, 110], [], 0, "FLY"];
    createVehicleCrew _pFal; _pFal setPosASL [14600, 14600, 110]; _pFal engineOn true;
    private _pEd = createVehicle ["B_UGV_02_Science_F", [14400, 14400, 0], [], 0, "NONE"];
    createVehicleCrew _pEd;
    sleep 0.25;
    [_pFw, "AUTO", [AGLToASL [14500, 14800, 300], 600, 1600, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [_pFal, "AUTO", [AGLToASL [14600, 14800, 110], 280, 950, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    [_pEd, "AUTO", [AGLToASL [14400, 14400, 0], 100, 260, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    sleep 0.6;
    private _fwSt = _pFw getVariable ["mdu_ai_style", ""];
    private _falSt = _pFal getVariable ["mdu_ai_style", ""];
    private _edSt = _pEd getVariable ["mdu_ai_style", ""];
    private _edCombatCnt = count (([_pEd] call MDU_fnc_aiClassifyWeapons) select 0);
    ["T31_PlatformAI_And_VioletLaser", _vColOk && {_fwSt == "FIXED_WING"} && {_falSt == "HEAVY_HELI"} && {_edSt == "UGV_HUNTER"} && {_edCombatCnt == 0},
        format ["dazCol=%1 fw=%2 fal=%3 ed=%4 edWpn=%5", missionNamespace getVariable ["mdu_jammer_dazzlerColor", ""], _fwSt, _falSt, _edSt, _edCombatCnt]] call _assert;
    {
        _x setVariable ["mdu_ai_stop", true, true];
        {deleteVehicle _x;} forEach (crew _x);
        deleteVehicle _x;
    } forEach [_pFw, _pFal, _pEd];

    // -------------------------------------------------------------------------
    // TEST 32: Dedicated Server Stability & Performance Benchmark (FPS + Cleanup)
    // -------------------------------------------------------------------------
    sleep 1.2;
    private _fpsEnd = diag_fps;
    private _fpsOk = _fpsEnd >= 25;
    ["T32_Server_FPS_Stability", _fpsOk, format ["fpsStart=%1 fpsEnd=%2 groups=%3", round _fpsStart, round _fpsEnd, count allGroups]] call _assert;

    diag_log format ["[MDU_SMOKE] SUMMARY | PASS=%1 | FAIL=%2", _passCount, _failCount];
    diag_log "[MDU_SMOKE] ALL_DONE";
};
"""


def build_smoke_addon() -> Path:
    if TMP_DIR.exists():
        shutil.rmtree(TMP_DIR, ignore_errors=True)
    TMP_DIR.mkdir(parents=True, exist_ok=True)

    src_smoke = TMP_DIR / "smoke_src"
    src_smoke.mkdir(parents=True, exist_ok=True)
    (src_smoke / "$PBOPREFIX$").write_text("mdu_smoketest\n", encoding="utf-8")
    (src_smoke / "config.cpp").write_text(SMOKE_CONFIG_CPP.strip() + "\n", encoding="utf-8")
    (src_smoke / "runSmoke.sqf").write_text(RUN_SMOKE_SQF.strip() + "\n", encoding="utf-8")

    mod_dir = TMP_DIR / "@MDU_SmokeTest"
    addons_dir = mod_dir / "addons"
    addons_dir.mkdir(parents=True, exist_ok=True)
    build.pack_pbo(src_smoke, addons_dir / "mdu_smoketest.pbo")
    return mod_dir


def main() -> int:
    if not SERVER_EXE.exists():
        print(f"ERROR: Arma 3 server binary not found at {SERVER_EXE}")
        return 1
    if not CBA_DIR.exists():
        print(f"ERROR: CBA mod not found at {CBA_DIR}")
        return 1

    print("=== MDU Real Arma 3 Dedicated Server VR Smoke Test ===")
    smoke_mod = build_smoke_addon()
    prof_dir = TMP_DIR / "profile"
    prof_dir.mkdir(parents=True, exist_ok=True)

    server_cfg = TMP_DIR / "server.cfg"
    server_cfg.write_text(
        'hostname = "MDU Smoke Test";\n'
        'maxPlayers = 2;\n'
        'persistent = 1;\n'
        'verifySignatures = 0;\n'
        'class Missions {\n'
        '    class MDU_Test {\n'
        '        template = "MP_ZGM_m13.VR";\n'
        '        difficulty = "Regular";\n'
        '    };\n'
        '};\n',
        encoding="utf-8",
    )

    built_mod = ROOT / "build" / "@MaxwasDroneUtilities"
    mdu_mod_dir = built_mod if (built_mod / "addons").exists() else ROOT
    mod_arg = f"{CBA_DIR};{mdu_mod_dir};{smoke_mod}"
    cmd = [
        str(SERVER_EXE),
        "-port=2399",
        f"-config={server_cfg}",
        f"-profiles={prof_dir}",
        "-name=mdu_test",
        f"-mod={mod_arg}",
        "-autoInit",
        "-nosound",
        "-noSplash",
    ]

    print(f"Launching headless arma3server_x64.exe on MP_ZGM_m13.VR (isolated profile: {prof_dir})...")
    proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    rpt_file: Path | None = None
    finished = False
    t0 = time.time()
    timeout_s = 125.0

    try:
        while (time.time() - t0) < timeout_s:
            rpts = sorted(prof_dir.glob("*.rpt"), key=lambda p: p.stat().st_mtime, reverse=True)
            if rpts:
                rpt_file = rpts[0]
                txt = rpt_file.read_text(encoding="utf-8", errors="ignore")
                if "[MDU_SMOKE] ALL_DONE" in txt:
                    finished = True
                    break
            if proc.poll() is not None:
                break
            time.sleep(1.0)
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=8)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait(timeout=5)
        print(f"Server stopped cleanly after {time.time() - t0:.1f}s.")

    if not rpt_file or not rpt_file.exists():
        print("ERROR: No RPT log generated by arma3server_x64.exe!")
        return 1

    txt = rpt_file.read_text(encoding="utf-8", errors="ignore")
    lines = txt.splitlines()

    smoke_lines = [l for l in lines if "[MDU_SMOKE]" in l]
    print("\n--- In-Engine VR Smoke Test Output ---")
    for l in smoke_lines:
        print(" ", l)

    # Audit RPT for ANY MDU warnings, XML errors, or SQF errors!
    mdu_warnings = []
    mdu_errors = []
    for i, l in enumerate(lines):
        ll = l.lower()
        if "updating base class" in ll and ("mdu_" in ll or "maxwasdroneutilities" in ll):
            mdu_warnings.append(l)
        if ("xml parsing error" in ll or "wrong text element" in ll) and "mdu" in ll:
            mdu_errors.append(l)
        if ("error in expression" in ll or "undefined variable" in ll or ("script " in ll and "not found" in ll)):
            ctx = "\n".join(lines[max(0, i - 1):min(len(lines), i + 4)])
            if "mdu" in ctx.lower():
                mdu_errors.append(ctx)

    print("\n--- RPT Hygiene Audit ---")
    print(f"MDU Config Warnings: {len(mdu_warnings)}")
    for w in mdu_warnings:
        print("  WARN:", w)
    print(f"MDU SQF/XML Errors:  {len(mdu_errors)}")
    for e in mdu_errors:
        print("  ERR:\n", e)

    passes = sum(1 for l in smoke_lines if "[MDU_SMOKE] PASS |" in l)
    fails = sum(1 for l in smoke_lines if "[MDU_SMOKE] FAIL |" in l)
    print(f"\n=== Smoke Test Result: {passes} PASS, {fails} FAIL, finished={finished} ===")

    if not finished or fails > 0 or passes < 32 or mdu_warnings or mdu_errors:
        return 1
    shutil.rmtree(TMP_DIR, ignore_errors=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
