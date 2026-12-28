/*
 * Author: Maxwa
 * Registers ACE3 Self-Interaction actions (or vanilla fallback) for MDU Drone Hijacking.
 */

if (!hasInterface) exitWith {};

if (isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) then {
    private _actHij = [
        "MDU_Hijack_Start",
        "Hijack Nearest Enemy Drone",
        "",
        {[] call MDU_fnc_startTerminalHijack;},
        {missionNamespace getVariable ["mdu_hijack_enabled", true] && {([] call MDU_fnc_hasDetector) || {[player] call MDU_fnc_hasUavTerminal}}}
    ] call ace_interact_menu_fnc_createAction;

    private _actEsd = [
        "MDU_Hijack_EsdMode",
        "Override MDU Gun Mode (EMP/HIJACK/SCAN)",
        "",
        {[] call MDU_fnc_toggleEsdHijackMode;},
        {missionNamespace getVariable ["mdu_hijack_enabled", true] && {((weapons player) findIf {[_x] call MDU_fnc_isEwGun}) >= 0}}
    ] call ace_interact_menu_fnc_createAction;

    ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment"], _actHij, true] call ace_interact_menu_fnc_addActionToClass;
    ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment"], _actEsd, true] call ace_interact_menu_fnc_addActionToClass;
};
