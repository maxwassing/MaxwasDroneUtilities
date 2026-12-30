/*
 * Author: Maxwa
 * Registers clean scroll-wheel actions for MDU EW Spectrum Gun (Swap Antenna with hand gesture,
 * Jam Effect Fall/Air-Explode) + ACE3 Self-Interactions (or vanilla fallback).
 */

if (!hasInterface) exitWith {};

MDU_fnc_addScrollJamEffectAction = {
    params [["_unit", objNull, [objNull]]];
    if (isNull _unit) exitWith {};
    if (_unit getVariable ["mdu_scrollJamEffectAdded", false]) exitWith {};
    _unit setVariable ["mdu_scrollJamEffectAdded", true];

    _unit setVariable ["mdu_jammerEffect", missionNamespace getVariable ["mdu_jam_effectMode", "CRASH"], true];

    // 1) Quick scroll-wheel antenna swap (visible ONLY when holding MDU EW Gun + carrying another antenna)
    _unit addAction [
        "<t color='#55DDFF'>MDU Gun | Swap Antenna</t>",
        {[] call MDU_fnc_swapAntenna;},
        nil,
        0.50,
        false,
        true,
        "",
        "!(missionNamespace getVariable ['mdu_jam_swappingAntenna', false]) && {[currentWeapon player] call MDU_fnc_isEwGun} && {(items player) findIf {(toLower _x) in ['mdu_antenna_scanner','mdu_antenna_jammer','mdu_antenna_hijack','muzzle_antenna_01_f','muzzle_antenna_02_f','muzzle_antenna_03_f'] && {(toLower _x) != (toLower ((handgunItems player) param [0, '']))}} >= 0}"
    ];

    // 2) Quick scroll-wheel Jam Effect cycle (FALL / IMPACT-BOOM / AIR-EXPLODE)
    _unit addAction [
        "<t color='#FF8844'>MDU EW | Jam Mode: Fall / Impact / Air-Boom</t>",
        {[] call MDU_fnc_toggleJamEffect;},
        nil,
        0.48,
        false,
        true,
        "",
        "missionNamespace getVariable ['mdu_jammer_allowOverloadToggle', true] && {([player] call MDU_fnc_hasJammerBag) || {[currentWeapon player] call MDU_fnc_isEwGun}}"
    ];

    // 3) Quick scroll-wheel C-UAS Launcher CLU Battery load (visible when holding launcher below reload threshold!)
    _unit addAction [
        "<t color='#55EE99'>MDU Launcher | Load CLU Battery (RCtrl+T)</t>",
        {["CLU"] call MDU_fnc_reloadJammer;},
        nil,
        0.49,
        false,
        true,
        "",
        "(currentWeapon player) == 'MDU_Launcher_CUAS' && {!(missionNamespace getVariable ['mdu_jammer_cuasUnlimitedBattery', false])} && {(missionNamespace getVariable ['mdu_cuas_cluCharge', 0]) < (missionNamespace getVariable ['mdu_jammer_reloadThreshold', 50])}"
    ];
};

MDU_fnc_addVanillaJammerActions = {
    params [["_unit", objNull, [objNull]]];
    if (isNull _unit) exitWith {};
    if (_unit getVariable ["mdu_vanillaJammerAdded", false]) exitWith {};
    _unit setVariable ["mdu_vanillaJammerAdded", true];

    _unit addAction [
        "<t color='#FFBB44'>MDU RF Jammer | Toggle ON/OFF</t>",
        {[] call MDU_fnc_toggleJammerBag;},
        nil, 0.45, false, true, "",
        "[player] call MDU_fnc_hasJammerBag"
    ];
    _unit addAction [
        "<t color='#FFBB44'>MDU RF Jammer | Cycle Power (LOW/MED/HIGH)</t>",
        {[] call MDU_fnc_cycleJammerPower;},
        nil, 0.44, false, true, "",
        "[player] call MDU_fnc_hasJammerBag"
    ];
    _unit addAction [
        "<t color='#55EE99'>MDU Jammer | Swap Backpack Battery (RCtrl+R)</t>",
        {["BAG"] call MDU_fnc_reloadJammer;},
        nil, 0.43, false, true, "",
        "[player] call MDU_fnc_hasJammerBag"
    ];
};

[
    "unit",
    {
        params ["_newUnit", "_oldUnit"];
        if (!isNull _oldUnit) then {
            _oldUnit setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        };
        mdu_jam_active = false;
        mdu_jam_esdFireDown = false;
        mdu_jam_swappingAntenna = false;
        [_newUnit] call MDU_fnc_addScrollJamEffectAction;
    },
    true
] call CBA_fnc_addPlayerEventHandler;

if (isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) then {
    private _root = [
        "MDU_Jammer_Root",
        "RF Jammer / EW",
        "\A3\Weapons_F\Data\UI\gear_item_gps_ca.paa",
        {[] call MDU_fnc_checkJammerStatus;},
        {[player] call MDU_fnc_hasJammerBag || {[player] call MDU_fnc_hasEwGun} || {(secondaryWeapon player) == "MDU_Launcher_CUAS"}}
    ] call ace_interact_menu_fnc_createAction;

    ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment"], _root, true] call ace_interact_menu_fnc_addActionToClass;

    private _actions = [
        ["MDU_Jam_Toggle",    "Toggle Jammer ON / OFF",         {[] call MDU_fnc_toggleJammerBag;},        {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_Low",       "Power: LOW (50m - Eco)",         {[0] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_Med",       "Power: MED (100m - Std)",        {[1] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_High",      "Power: HIGH (200m - Overdrive)", {[2] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_Effect",    "Cycle Fall / Impact / Air-Boom", {[] call MDU_fnc_toggleJamEffect;},        {missionNamespace getVariable ["mdu_jammer_allowOverloadToggle", true] && {([player] call MDU_fnc_hasJammerBag) || {[player] call MDU_fnc_hasEwGun}}}],
        ["MDU_Jam_SwapAnt",   "MDU Gun: Swap Antenna",          {[] call MDU_fnc_swapAntenna;},            {[currentWeapon player] call MDU_fnc_isEwGun}],
        ["MDU_Jam_GunPwr",    "MDU Gun: Range / Power (PgUp/Dn)", {[0] call MDU_fnc_cycleGunPower;},       {[currentWeapon player] call MDU_fnc_isEwGun}],
        ["MDU_Jam_ReloadBag", "Swap Battery: Jammer Backpack",  {["BAG"] call MDU_fnc_reloadJammer;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_ReloadGun", "Swap Battery: MDU EW Gun",       {["GUN"] call MDU_fnc_reloadJammer;},      {[player] call MDU_fnc_hasEwGun}],
        ["MDU_Jam_ReloadClu", "Load Battery: C-UAS Launcher CLU", {["CLU"] call MDU_fnc_reloadJammer;},    {(secondaryWeapon player) == "MDU_Launcher_CUAS"}],
        ["MDU_Jam_Status",    "Check Battery Status",           {[] call MDU_fnc_checkJammerStatus;},      {[player] call MDU_fnc_hasJammerBag || {[player] call MDU_fnc_hasEwGun} || {(secondaryWeapon player) == "MDU_Launcher_CUAS"}}]
    ];

    {
        _x params ["_id", "_title", "_code", "_cond"];
        private _act = [_id, _title, "", _code, _cond] call ace_interact_menu_fnc_createAction;
        ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment", "MDU_Jammer_Root"], _act, true] call ace_interact_menu_fnc_addActionToClass;
    } forEach _actions;
} else {
    [
        "unit",
        {
            params ["_newUnit"];
            [_newUnit] call MDU_fnc_addVanillaJammerActions;
        },
        true
    ] call CBA_fnc_addPlayerEventHandler;
};
