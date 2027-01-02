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

    // 1) Quick scroll-wheel antenna swap (visible ONLY when holding MDU EW Gun + carrying another antenna)
    _unit addAction [
        "<t color='#55DDFF'>MDU Gun | Swap Antenna</t>",
        {[] call MDU_fnc_swapAntenna;},
        nil,
        0.50,
        false,
        true,
        "",
        "!(missionNamespace getVariable ['mdu_jam_swappingAntenna', false]) && {[currentWeapon player] call MDU_fnc_isEwGun} && {(items player) findIf {(toLower _x) in ['mdu_antenna_scanner','mdu_antenna_jammer','mdu_antenna_hijack','mdu_antenna_dazzler','muzzle_antenna_01_f','muzzle_antenna_02_f','muzzle_antenna_03_f'] && {(toLower _x) != (toLower ((handgunItems player) param [0, '']))}} >= 0}"
    ];

    // 2) Quick scroll-wheel C-UAS Launcher CLU Battery load (visible when holding launcher below reload threshold!)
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
        "<t color='#FFBB44'>MDU RF Jammer | Cycle Mode (OFF/SMART/ON)</t>",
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
    _unit addAction [
        "<t color='#55EE99'>MDU Drone Terminal | Open Command Panel (RCtrl+O)</t>",
        {[] call MDU_fnc_openDroneCommand;},
        nil, 0.425, false, true, "",
        "[player] call MDU_fnc_hasMduTerminal"
    ];
    _unit addAction [
        "<t color='#55DDFF'>MDU Drone Terminal | Swarm Escort Me</t>",
        {["ESCORT", true] call MDU_fnc_orderFriendlyDrones;},
        nil, 0.42, false, true, "",
        "[player] call MDU_fnc_hasMduTerminal"
    ];
    _unit addAction [
        "<t color='#55DDFF'>MDU Drone Terminal | Swarm Hard Strike (Click Map)</t>",
        {["STRIKE_HARD", true] call MDU_fnc_orderFriendlyDrones;},
        nil, 0.41, false, true, "",
        "[player] call MDU_fnc_hasMduTerminal"
    ];
    _unit addAction [
        "<t color='#55DDFF'>MDU Drone Terminal | Intercept LPDA Tag</t>",
        {["INTERCEPT_TAG", false] call MDU_fnc_orderFriendlyDrones;},
        nil, 0.40, false, true, "",
        "[player] call MDU_fnc_hasMduTerminal"
    ];
    _unit addAction [
        "<t color='#66EEFF'>MDU Drone40 | Arm/Disarm Launch-Tube Cam</t>",
        {[] call MDU_fnc_toggleDrone40CamLink;},
        nil, 0.39, false, true, "",
        "[player] call MDU_fnc_hasMduTerminal || {(assignedItems player) findIf {(toLower _x) find 'uavterminal' >= 0} >= 0}"
    ];
};

[
    "unit",
    {
        params ["_newUnit", "_oldUnit"];
        if (!isNull _oldUnit) then {
            _oldUnit setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
            _oldUnit setVariable ["mdu_ew_txActive", [false, 0, 0], true];
            _oldUnit setVariable ["mdu_laser_beam", [false], true];
        };
        mdu_laser_localOn = false;
        mdu_ew_txSyncedEmp = [false, 0];
        mdu_ew_txSyncedHij = [false, 0];
        mdu_jam_active = false;
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        mdu_jam_esdFireDown = false;
        mdu_jam_swappingAntenna = false;
        ["BAG", false] call MDU_fnc_syncTreJammer;
        ["GUN", false] call MDU_fnc_syncTreJammer;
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
        ["MDU_Jam_Toggle",    "Cycle Jammer (OFF / SMART / ON)", {[] call MDU_fnc_toggleJammerBag;},        {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_Smart",     "Mode: SMART Auto-Reactive (RD-1)", {["SMART"] call MDU_fnc_toggleJammerBag;}, {[player] call MDU_fnc_hasJammerBag && {!isNil "MDU_fnc_hasDetector"} && {[] call MDU_fnc_hasDetector}}],
        ["MDU_Jam_Low",       "Power: LOW (50m - Eco)",         {[0] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_Med",       "Power: MED (100m - Std)",        {[1] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
        ["MDU_Jam_High",      "Power: HIGH (200m - Overdrive)", {[2] call MDU_fnc_cycleJammerPower;},      {[player] call MDU_fnc_hasJammerBag}],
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

    // Dedicated MDU Drone Command Terminal ACE Self-Interaction Tree (visible when carrying MDU_UavTerminal_B/O/I!)
    private _cmdRoot = [
        "MDU_DroneCmd_Root",
        "MDU Drone Command",
        "\mdu_jammer\data\mdu_terminal_ca.paa",
        {[] call MDU_fnc_openDroneCommand;},
        {[player] call MDU_fnc_hasMduTerminal}
    ] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment"], _cmdRoot, true] call ace_interact_menu_fnc_addActionToClass;

    private _cmdActions = [
        ["MDU_Cmd_Panel",       "Open Swarm Command Panel (RCtrl+O)",   {[] call MDU_fnc_openDroneCommand;},                          {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneEscort",   "Drone: Escort Me (Follow)",            {["ESCORT", false] call MDU_fnc_orderFriendlyDrones;},        {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneAirCap",   "Drone: Air-Defense Escort (Anti-UAV)", {["INTERCEPT_AIR", false] call MDU_fnc_orderFriendlyDrones;}, {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneHard",     "Drone: Hard Strike (Map -> Hover)",    {["STRIKE_HARD", false] call MDU_fnc_orderFriendlyDrones;},   {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneTag",      "Drone: Intercept Active LPDA Tag",     {["INTERCEPT_TAG", false] call MDU_fnc_orderFriendlyDrones;}, {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneGuard",    "Drone: Guard Current Area",            {["GUARD", false] call MDU_fnc_orderFriendlyDrones;},         {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneHold",     "Drone: Toggle Hold Fire",              {["HOLD_FIRE", false] call MDU_fnc_orderFriendlyDrones;},     {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_OneManual",   "Drone: Release to Manual Control",     {["MANUAL", false] call MDU_fnc_orderFriendlyDrones;},        {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmEscort", "ALL SWARM: Escort Squad",              {["ESCORT", true] call MDU_fnc_orderFriendlyDrones;},         {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmAir",    "ALL SWARM: Air-Defense CAP",           {["INTERCEPT_AIR", true] call MDU_fnc_orderFriendlyDrones;},  {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmHard",   "ALL SWARM: Hard Strike (Map -> Hover)",{["STRIKE_HARD", true] call MDU_fnc_orderFriendlyDrones;},    {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmCam",    "ALL SWARM: Strike Scout Cam Crosshair",{["STRIKE_CAM", true] call MDU_fnc_orderFriendlyDrones;},     {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmTag",    "ALL SWARM: Intercept LPDA Tag",        {["INTERCEPT_TAG", true] call MDU_fnc_orderFriendlyDrones;},  {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_SwarmHold",   "ALL SWARM: Toggle Hold Fire",          {["HOLD_FIRE", true] call MDU_fnc_orderFriendlyDrones;},      {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_Drone40Cam",  "Drone40: Arm/Disarm Launch-Tube Cam",  {[] call MDU_fnc_toggleDrone40CamLink;},                      {[player] call MDU_fnc_hasMduTerminal}],
        ["MDU_Cmd_Status",      "Quick Swarm Status Hint",              {[] call MDU_fnc_checkSwarmStatus;},                          {[player] call MDU_fnc_hasMduTerminal}]
    ];

    {
        _x params ["_id", "_title", "_code", "_cond"];
        private _act = [_id, _title, "", _code, _cond] call ace_interact_menu_fnc_createAction;
        ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment", "MDU_DroneCmd_Root"], _act, true] call ace_interact_menu_fnc_addActionToClass;
    } forEach _cmdActions;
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
