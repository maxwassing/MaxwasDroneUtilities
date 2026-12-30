/*
 * Author: Maxwa
 * Displays current Jammer Backpack & Anti-Drone Gun battery status.
 */

private _bagObj = backpackContainer player;
private _bagCharge = if ([player] call MDU_fnc_hasJammerBag && {!isNull _bagObj}) then {
    round (_bagObj getVariable ["mdu_jammerCharge", 100])
} else {-1};

private _ranges = [
    missionNamespace getVariable ["mdu_jammer_lowRange", 50],
    missionNamespace getVariable ["mdu_jammer_medRange", 100],
    missionNamespace getVariable ["mdu_jammer_highRange", 200]
];
private _labels = ["LOW", "MED", "HIGH"];
private _spares = {_x in ["ACE_UAVBattery", "MDU_Battery"]} count ((items player) + (magazines player));

private _lines = ["<t color='#55EE99' size='1.1'>MDU EW POWER STATUS</t>"];
if (_bagCharge >= 0) then {
    private _isSmart = missionNamespace getVariable ["mdu_jam_smartMode", false];
    private _smartTx = _isSmart && {diag_tickTime < (missionNamespace getVariable ["mdu_jam_smartTxUntil", 0])};
    private _stCol = if (mdu_jam_active) then {"#55EE99"} else {if (_smartTx) then {"#FFAA33"} else {if (_isSmart) then {"#55DDFF"} else {"#EE6655"}}};
    private _stTxt = if (mdu_jam_active) then {"ACTIVE"} else {if (_smartTx) then {"SMART AUTO-TX"} else {if (_isSmart) then {"SMART STBY"} else {"OFF"}}};
    _lines pushBack format [
        "Jammer Bag: <t color='%1'>%2</t> (%3 - %4m) | <t color='#FFCC44'>%5%%</t>",
        _stCol,
        _stTxt,
        _labels select mdu_jam_powerIdx,
        round (_ranges select mdu_jam_powerIdx),
        _bagCharge
    ];
};
if ([player] call MDU_fnc_hasEwGun) then {
    _lines pushBack format ["MDU EW Gun: <t color='#55DDFF'>%1%%</t> (Role: %2)", round mdu_jam_esdCharge, missionNamespace getVariable ["mdu_esd_activeRole", "SCANNER"]];
};
if ((secondaryWeapon player) == "MDU_Launcher_CUAS") then {
    private _cluTxt = if (missionNamespace getVariable ["mdu_jammer_cuasUnlimitedBattery", false]) then {"INF"} else {format ["%1%%", round (missionNamespace getVariable ["mdu_cuas_cluCharge", 0])]};
    _lines pushBack format ["C-UAS Launcher CLU: <t color='#55EE99'>%1</t>", _cluTxt];
};
_lines pushBack format ["Spare UAV/EW Batteries: %1", _spares];

hintSilent parseText (_lines joinString "<br/>");
