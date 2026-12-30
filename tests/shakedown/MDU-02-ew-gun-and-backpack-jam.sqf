// @check MDU-02 EW Spectrum Gun antenna swap, power profile & Jammer Backpack 200m Overdrive bubble
// @tags smoke jammer ew
// @timeout 100

private _lib = call skd_lib_mdu;
private _p1 = ["p1"] call skd_fnc_player;
private _p1Pos = AGLToASL [2100, 2000, 0];

["place p1 and equip MDU Jammer Backpack + MDU EW Spectrum Gun + antennas", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        removeBackpack player;
        player removeItem "MDU_DroneDetector";
        player addBackpack "MDU_Jammer_Bag_Black";
        player addWeapon "MDU_EW_Gun";
        player addHandgunItem "MDU_Antenna_Jammer";
        player addItem "MDU_Antenna_Scanner";
        player addItem "MDU_Battery";
        player selectWeapon "MDU_EW_Gun";
        mdu_jam_active = false;
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        mdu_jam_powerIdx = 0;
        mdu_jam_battery = 100;
        true
    }] call skd_fnc_on;
    ["p1", { [currentWeapon player] call MDU_fnc_isEwGun }, "==", true, "p1 holds MDU_EW_Gun", 8] call skd_fnc_expectOn;
}] call skd_fnc_step;

["verify EW Gun BOOST factor is 1.5x and optics=0 prevents Contact floating screen", {
    ["p1", {
        mdu_jam_gunPowerIdx = 2;
        private _p = [] call MDU_fnc_getGunPowerProfile;
        mdu_jam_gunPowerIdx = 1;
        (_p isEqualTo ["BOOST", 1.5, 1.5, 2]) && {(getNumber (configFile >> "CfgWeapons" >> "MDU_EW_Gun" >> "optics")) == 0}
    }, "==", true, "EW Gun BOOST is 1.5x drain and optics=0", 5] call skd_fnc_expectOn;
}] call skd_fnc_step;

["swap MDU EW Gun antenna via scroll-wheel action", {
    ["p1", _p1, "MDU Gun | Swap Antenna"] call skd_fnc_useAction;
    ["p1", { toLower ((handgunItems player) param [0, ""]) }, "==", "mdu_antenna_scanner", "EW Gun swapped to Scanner antenna", 8] call skd_fnc_expectOn;
}] call skd_fnc_step;

["activate Jammer Backpack & cycle power to HIGH (200m Overdrive) via CBA keybinds", {
    ["p1", "Maxwa's Drone Utilities", "mdu_jammer_toggle"] call skd_fnc_pressKey;
    ["p1", { mdu_jam_active }, "==", true, "Jammer Backpack is ON", 5] call skd_fnc_expectOn;

    ["p1", "Maxwa's Drone Utilities", "mdu_jammer_power"] call skd_fnc_pressKey;
    ["p1", { mdu_jam_powerIdx }, "==", 1, "Jammer Backpack at MED (100m)", 5] call skd_fnc_expectOn;

    ["p1", "Maxwa's Drone Utilities", "mdu_jammer_power"] call skd_fnc_pressKey;
    ["p1", { mdu_jam_powerIdx }, "==", 2, "Jammer Backpack at HIGH Overdrive (200m)", 5] call skd_fnc_expectOn;

    // If @LT_TRE is loaded, verify native TRE jammer registered cleanly at 180W!
    private _hasTre = ["p1", { !isNil "tre_api_fnc_addJammer" }] call skd_fnc_on;
    ["tre_loaded", _hasTre] call skd_fnc_evidence;
    if (_hasTre) then {
        ["p1", { (missionNamespace getVariable ["mdu_tre_bagJamId", ""]) != "" && {(missionNamespace getVariable ["mdu_tre_bagWatts", 0]) == 180} }, "==", true, "@LT_TRE native jammer active at 180W during HIGH Overdrive", 6] call skd_fnc_expectOn;
    };
}] call skd_fnc_step;

["verify RF drone at 150m is jammed across every machine while Fiber-Optic at 120m stays immune", {
    private _rf = ["O_UAV_01_F", AGLToASL [2100, 2150, 45], east, false] call (_lib get "spawnAirDrone");
    private _fo = ["O_UAV_01_F", AGLToASL [2220, 2000, 45], east, true] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_rf, _fo]]] call skd_fnc_cleanup;

    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "every machine sees RF drone jammed inside 200m bubble", 10, [_rf]] call skd_fnc_expectEach;
    ["server", { fuel (_this select 0) }, "==", 0, "jammed RF drone fuel zeroed", 6, [_rf]] call skd_fnc_expectOn;
    ["server", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", false, "Fiber-Optic drone remains unjammed inside bubble", 5, [_fo]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["verify SMART Auto-Reactive Jammer Mode with RD-1 Detector (0.10x standby + auto-TX on threat)", {
    ["p1", {
        ["OFF"] call MDU_fnc_toggleJammerBag;
        player addItem "MDU_DroneDetector";
        mdu_det_powerOn = true;
        mdu_jam_powerIdx = 1; // MED 100m -> triggers <= 120m
        true
    }] call skd_fnc_on;
    ["p1", "Maxwa's Drone Utilities", "mdu_jammer_toggle"] call skd_fnc_pressKey;
    ["p1", { (missionNamespace getVariable ["mdu_jam_smartMode", false]) && {!mdu_jam_active} }, "==", true, "1st toggle with RD-1 arms SMART standby mode", 5] call skd_fnc_expectOn;
    if (["p1", { !isNil "tre_api_fnc_addJammer" }] call skd_fnc_on) then {
        ["p1", { (missionNamespace getVariable ["mdu_tre_bagJamId", ""]) == "" }, "==", true, "@LT_TRE jammer stays silent/OFF during SMART standby", 5] call skd_fnc_expectOn;
    };

    private _rf2 = ["O_UAV_01_F", AGLToASL [2100, 2090, 35], east, false] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_rf2]]] call skd_fnc_cleanup;

    ["p1", { diag_tickTime < (missionNamespace getVariable ["mdu_jam_smartTxUntil", 0]) }, "==", true, "SMART jammer auto-triggered TX on hostile drone within 120m", 8] call skd_fnc_expectOn;
    ["all", { (_this select 0) getVariable ["mdu_jammed", false] }, "==", true, "every machine sees RF drone jammed by SMART reactive burst", 10, [_rf2]] call skd_fnc_expectEach;
}] call skd_fnc_step;

[{
    ["OFF"] call MDU_fnc_toggleJammerBag;
    ["BAG", false] call MDU_fnc_syncTreJammer;
    ["GUN", false] call MDU_fnc_syncTreJammer;
    removeBackpack player;
    player removeItem "MDU_DroneDetector";
    player removeWeapon "MDU_EW_Gun";
    player removeItem "MDU_Antenna_Jammer";
    player removeItem "MDU_Antenna_Scanner";
    player removeItem "MDU_Battery";
}, [], "p1"] call skd_fnc_cleanup;
