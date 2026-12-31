/*
 * Author: Maxwa
 * Swaps a fresh ACE_UAVBattery or MDU_Battery into either the Jammer Backpack ("BAG")
 * or Contact Spectrum Gun ("GUN"). Prevents wasting batteries above the configured
 * reload threshold (default 50%).
 *
 * Arguments:
 * 0: Target Device <STRING> ("BAG" | "GUN" | "AUTO")
 */

params [["_target", "AUTO", [""]]];

private _hasBag = [player] call MDU_fnc_hasJammerBag;
private _hasGun = [player] call MDU_fnc_hasEwGun;
private _hasClu = ((secondaryWeapon player) == "MDU_Launcher_CUAS");
private _holdingGun = [currentWeapon player] call MDU_fnc_isEwGun;
private _holdingClu = ((currentWeapon player) == "MDU_Launcher_CUAS");
private _threshold = missionNamespace getVariable ["mdu_jammer_reloadThreshold", 50];

private _bagObj = backpackContainer player;
private _bagCharge = if (_hasBag && {!isNull _bagObj}) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};
private _gunCharge = missionNamespace getVariable ["mdu_jam_esdCharge", 100];
private _cluCharge = missionNamespace getVariable ["mdu_cuas_cluCharge", 0];

private _chosen = switch (toUpper _target) do {
    case "GUN": {if (_hasGun) then {"GUN"} else {""}};
    case "BAG": {if (_hasBag) then {"BAG"} else {""}};
    case "CLU": {if (_hasClu) then {"CLU"} else {""}};
    default {
        if (_holdingClu) then {
            "CLU"
        } else {
            if (_holdingGun && {_gunCharge < _threshold}) then {
                "GUN"
            } else {
                if (_hasBag && {_bagCharge < _threshold}) then {
                    "BAG"
                } else {
                    if (_holdingGun) then {"GUN"} else {if (_hasBag) then {"BAG"} else {if (_hasClu) then {"CLU"} else {""}}}
                }
            }
        }
    };
};

if (_chosen == "") exitWith {};

private _curCharge = switch (_chosen) do {
    case "GUN": {_gunCharge};
    case "CLU": {_cluCharge};
    default     {_bagCharge};
};
private _devName = switch (_chosen) do {
    case "GUN": {"EW Spectrum Gun"};
    case "CLU": {"C-UAS Launcher CLU"};
    default     {"Jammer Backpack"};
};

if (_curCharge >= _threshold) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText format [
        "<t color='#55EE99'>%1 battery is still at %2%%</t><br/><t size='0.9' color='#CCCCCC'>Reloading is allowed below %3%% (no battery wasted).</t>",
        _devName, round _curCharge, round _threshold
    ];
};

private _bat = [player] call MDU_fnc_getBatteryItem;
if (_bat == "") exitWith {
    playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.25], 1.5, 1.0, 16];
    hintSilent parseText "<t color='#EE4433' size='1.05'>NO SPARE BATTERY!</t><br/>Carry an MDU EW Power Cell or ACE_UAVBattery.";
};

// Consume 1 battery item
if (_bat in (items player)) then {
    player removeItem _bat;
} else {
    player removeMagazine _bat;
};

switch (_chosen) do {
    case "GUN": {
        mdu_jam_esdCharge = 100;
        mdu_det_lcdFlashVal = 100.0;
        mdu_det_lcdFlashUntil = diag_tickTime + 1.15;
        playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.20], 1.1, 1.15, 12];
        hintSilent parseText "<t color='#55DDFF' size='1.05'>EW SPECTRUM GUN RELOADED (100%)</t>";
    };
    case "CLU": {
        mdu_cuas_cluCharge = 100;
        private _shots = round ((missionNamespace getVariable ["mdu_jammer_cuasShotsPerBattery", 5]) max 1);
        playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.18], 1.15, 1.25, 12];
        hintSilent parseText format ["<t color='#55EE99' size='1.05'>C-UAS CLU BATTERY LOADED (100%%)</t><br/><t size='0.9' color='#CCCCCC'>Optical seeker online (%1 guided shots).</t>", _shots];
    };
    default {
        if (!isNull _bagObj) then {
            _bagObj setVariable ["mdu_jammerCharge", 100, true];
        };
        playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.1, 1.0, 12];
        hintSilent parseText "<t color='#55EE99' size='1.05'>JAMMER BACKPACK RELOADED (100%)</t>";
    };
};
