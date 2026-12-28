/*
 * Author: Maxwa
 * Toggles jammed drone behavior between:
 *   - "CRASH"    : drone loses control & falls/tumbles down to the ground
 *   - "OVERLOAD" : overloads drone electronics/warhead so it explodes mid-air!
 */

if !(missionNamespace getVariable ["mdu_jammer_allowOverloadToggle", true]) exitWith {
    mdu_jam_effectMode = missionNamespace getVariable ["mdu_jammer_defaultEffect", "CRASH"];
    systemChat "[MDU EW] Jam effect toggle is locked by server/mission settings.";
};

mdu_jam_effectMode = if ((missionNamespace getVariable ["mdu_jam_effectMode", "CRASH"]) == "CRASH") then {
    "OVERLOAD"
} else {
    "CRASH"
};

player setVariable ["mdu_jammerEffect", mdu_jam_effectMode, true];
playSound "MDU_UI_Click";

if (mdu_jam_effectMode == "OVERLOAD") then {
    hintSilent parseText "<t color='#FF6633' size='1.1'>JAM EFFECT: AIR-EXPLODE (OVERLOAD)</t><br/>Jammed drones will detonate mid-air!";
} else {
    hintSilent parseText "<t color='#55EE99' size='1.1'>JAM EFFECT: FALL / CRASH</t><br/>Jammed drones lose control and drop to the ground.";
};
