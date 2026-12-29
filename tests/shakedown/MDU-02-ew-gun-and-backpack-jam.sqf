// @check MDU-02 EW Spectrum Gun antenna swap, jam mode toggle & Jammer Backpack 200m Overdrive bubble
// @tags smoke jammer ew
// @timeout 100

private _lib = call skd_lib_mdu;
private _p1 = ["p1"] call skd_fnc_player;
private _p1Pos = AGLToASL [2100, 2000, 0];

["place p1 and equip MDU Jammer Backpack + MDU EW Spectrum Gun + antennas", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        removeBackpack player;
        player addBackpack "MDU_Jammer_Bag_Black";
        player addWeapon "MDU_EW_Gun";
        player addHandgunItem "MDU_Antenna_Jammer";
        player addItem "MDU_Antenna_Scanner";
        player addItem "MDU_Battery";
        player selectWeapon "MDU_EW_Gun";
        mdu_jam_active = false;
        mdu_jam_powerIdx = 0;
        mdu_jam_battery = 100;
        mdu_jam_effectMode = "CRASH";
        player setVariable ["mdu_jammerEffect", "CRASH", true];
        true
    }] call skd_fnc_on;
    ["p1", { [currentWeapon player] call MDU_fnc_isEwGun }, "==", true, "p1 holds MDU_EW_Gun", 8] call skd_fnc_expectOn;
}] call skd_fnc_step;

["toggle Jam Mode (Fall / Air-Explode) via scroll-wheel action", {
    ["p1", _p1, "MDU EW | Jam Mode: Fall / Air-Explode"] call skd_fnc_useAction;
    ["p1", { mdu_jam_effectMode }, "==", "OVERLOAD", "jam mode switched to OVERLOAD", 5] call skd_fnc_expectOn;

    ["p1", _p1, "MDU EW | Jam Mode: Fall / Air-Explode"] call skd_fnc_useAction;
    ["p1", { mdu_jam_effectMode }, "==", "CRASH", "jam mode switched back to CRASH", 5] call skd_fnc_expectOn;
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

[{
    if (mdu_jam_active) then { [] call MDU_fnc_toggleJammerBag; };
    removeBackpack player;
    player removeWeapon "MDU_EW_Gun";
    player removeItem "MDU_Antenna_Jammer";
    player removeItem "MDU_Antenna_Scanner";
    player removeItem "MDU_Battery";
}, [], "p1"] call skd_fnc_cleanup;
