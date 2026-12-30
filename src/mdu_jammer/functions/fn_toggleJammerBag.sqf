/*
 * Author: Maxwa
 * Cycles or sets the equipped MDU RF Jammer Backpack mode:
 * - When carrying an MDU Drone Detector (RD-1): OFF -> SMART (Auto-Reactive) -> ON (Manual) -> OFF
 * - Without RD-1: OFF <-> ON (Manual)
 *
 * Arguments:
 * 0: Optional explicit mode ("", "OFF", "SMART", "ON") <STRING>
 */

params [["_forceMode", "", [""]]];

if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {
    systemChat "[MDU Jammer] Jammer system is disabled in server/mission settings.";
};

if !([player] call MDU_fnc_hasJammerBag) exitWith {
    systemChat "[MDU Jammer] You must wear an MDU RF Jammer Backpack.";
};

private _hasRd1 = (!isNil "MDU_fnc_hasDetector") && {[] call MDU_fnc_hasDetector};
private _bagObj = backpackContainer player;
private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};
private _unlimBag = missionNamespace getVariable ["mdu_jammer_bagUnlimitedBattery", false];

private _targetMode = toUpper _forceMode;
if (_targetMode == "") then {
    if (_hasRd1) then {
        if (!mdu_jam_active && {!mdu_jam_smartMode}) then {
            _targetMode = "SMART";
        } else {
            if (mdu_jam_smartMode) then {
                _targetMode = "ON";
            } else {
                _targetMode = "OFF";
            };
        };
    } else {
        _targetMode = if (mdu_jam_active) then {"OFF"} else {"ON"};
    };
};

if (_targetMode == "SMART" && {!_hasRd1}) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText "<t color='#FFAA33' size='1.05'>SMART MODE REQUIRES RD-1!</t><br/>Carry an MDU Drone Detector (RD-1) to link reactive auto-jamming.";
};

if (_targetMode != "OFF" && {!_unlimBag} && {_charge <= 0.1}) exitWith {
    playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.6, 1.0, 18];
    hintSilent parseText "<t color='#EE4433' size='1.1'>JAMMER BACKPACK BATTERY EMPTY (0%)!</t><br/>Reload with RCtrl+R or ACE Self-Interact (ACE_UAVBattery / MDU Power Cell).";
};

private _ranges = [
    missionNamespace getVariable ["mdu_jammer_lowRange", 50],
    missionNamespace getVariable ["mdu_jammer_medRange", 100],
    missionNamespace getVariable ["mdu_jammer_highRange", 200]
];
private _labels = ["LOW", "MED", "HIGH"];
private _watts  = [12, 45, 180] select mdu_jam_powerIdx;
private _rad    = _ranges select mdu_jam_powerIdx;
private _lbl    = _labels select mdu_jam_powerIdx;
private _pos    = (eyePos player) vectorAdd [0, 0, -0.35];

switch (_targetMode) do {
    case "SMART": {
        mdu_jam_active = false;
        mdu_jam_smartMode = true;
        mdu_jam_smartTxUntil = 0;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        ["BAG", false] call MDU_fnc_syncTreJammer;
        playSound "MDU_UI_Click";
        hintSilent parseText format [
            "<t color='#55DDFF' size='1.1'>MDU RF JAMMER: SMART (REACTIVE)</t><br/>Power: <t color='#FFCC44'>%1 (%2m)</t> | Trigger: <=%3m<br/>Standby Drain: <t color='#55EE99'>0.10x</t> (Silent) | Battery: %4%%",
            _lbl, round _rad, round (_rad + 20), round _charge
        ];
    };
    case "ON": {
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        mdu_jam_active = true;
        player setVariable ["mdu_jammerState", [true, _rad, mdu_jam_powerIdx], true];
        ["BAG", true, _watts] call MDU_fnc_syncTreJammer;
        playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, _pos, 1.4, 1, 16];
        hintSilent parseText format [
            "<t color='#55EE99' size='1.1'>MDU RF JAMMER: ACTIVE (MANUAL)</t><br/>Power: <t color='#FFCC44'>%1 (%2m)</t><br/>Battery: %3%%",
            _lbl, round _rad, round _charge
        ];
    };
    default {
        mdu_jam_active = false;
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        ["BAG", false] call MDU_fnc_syncTreJammer;
        playSound3D ["mdu_jammer\sounds\mdu_jammer_off.wav", player, false, _pos, 1.4, 1, 16];
        hintSilent parseText format [
            "<t color='#EE6655' size='1.1'>MDU RF JAMMER: OFF</t><br/>Battery: %1%%",
            round _charge
        ];
    };
};
