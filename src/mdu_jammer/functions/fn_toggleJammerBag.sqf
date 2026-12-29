/*
 * Author: Maxwa
 * Toggles the equipped MDU RF Jammer Backpack ON or OFF.
 */

if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {
    systemChat "[MDU Jammer] Jammer system is disabled in server/mission settings.";
};

if !([player] call MDU_fnc_hasJammerBag) exitWith {
    systemChat "[MDU Jammer] You must wear an MDU RF Jammer Backpack.";
};

private _bagObj = backpackContainer player;
private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};

if (!mdu_jam_active && {_charge <= 0.1}) exitWith {
    playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.6, 1.0, 18];
    hintSilent parseText "<t color='#EE4433' size='1.1'>JAMMER BACKPACK BATTERY EMPTY (0%)!</t><br/>Reload with RCtrl+R or ACE Self-Interact (ACE_UAVBattery / MDU Power Cell).";
};

mdu_jam_active = !mdu_jam_active;

private _ranges = [
    missionNamespace getVariable ["mdu_jammer_lowRange", 50],
    missionNamespace getVariable ["mdu_jammer_medRange", 100],
    missionNamespace getVariable ["mdu_jammer_highRange", 200]
];
private _labels = ["LOW", "MED", "HIGH"];
private _rad = _ranges select mdu_jam_powerIdx;
private _lbl = _labels select mdu_jam_powerIdx;

player setVariable ["mdu_jammerState", [mdu_jam_active, _rad, mdu_jam_powerIdx], true];

private _pos = (eyePos player) vectorAdd [0, 0, -0.35];
if (mdu_jam_active) then {
    playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, _pos, 1.4, 1, 16];
    hintSilent parseText format [
        "<t color='#55EE99' size='1.1'>MDU RF JAMMER: ACTIVE</t><br/>Power: <t color='#FFCC44'>%1 (%2m)</t><br/>Battery: %3%%",
        _lbl, round _rad, round _charge
    ];
} else {
    playSound3D ["mdu_jammer\sounds\mdu_jammer_off.wav", player, false, _pos, 1.4, 1, 16];
    hintSilent parseText format [
        "<t color='#EE6655' size='1.1'>MDU RF JAMMER: STANDBY</t><br/>Battery: %1%%",
        round _charge
    ];
};
