/*
 * Author: Maxwa
 * Manually overrides the Contact Spectrum Device active role between
 * EMP_GUN, HIJACKER, and SCANNER (default role is auto-selected by attached antenna).
 */

if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {
    systemChat "[MDU Hijack] Drone hijacking is disabled in server/mission settings.";
};

private _cur = missionNamespace getVariable ["mdu_esd_activeRole", "SCANNER"];
private _next = switch (_cur) do {
    case "EMP_GUN":  {"HIJACKER"};
    case "HIJACKER": {"SCANNER"};
    default          {"EMP_GUN"};
};

missionNamespace setVariable ["mdu_esd_manualRole", _next];
missionNamespace setVariable ["mdu_esd_activeRole", _next];
missionNamespace setVariable ["#EM_Progress", 0];
mdu_hijack_esdProgress = 0;
mdu_hijack_esdTarget = objNull;
playSound "MDU_UI_Click";

private _col = switch (_next) do {
    case "HIJACKER": {"#55DDFF"};
    case "EMP_GUN":  {"#FFBB44"};
    default          {"#55EE99"};
};

hintSilent parseText format [
    "<t color='%1' size='1.1'>SPECTRUM OVERRIDE: %2</t><br/>Tip: Antenna 01 = Hijack | 02 = Scanner | 03 = EMP Gun",
    _col, _next
];
