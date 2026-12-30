/*
 * Author: Maxwa
 * Cycles jammed drone behavior across all 3 realistic modes:
 *   - "CRASH"    (FALL)      : disarms warhead & drops dead to the ground silently
 *   - "IMPACT"   (FALL+BOOM) : tumbles down; armed FPVs detonate on ground impact (normal UAVs land dead!)
 *   - "OVERLOAD" (BOOM)      : overloads drone electronics/warhead so it explodes mid-air!
 */

if !(missionNamespace getVariable ["mdu_jammer_allowOverloadToggle", true]) exitWith {
    mdu_jam_effectMode = missionNamespace getVariable ["mdu_jammer_defaultEffect", "CRASH"];
    systemChat "[MDU EW] Jam effect toggle is locked by server/mission settings.";
};

mdu_jam_effectMode = switch (missionNamespace getVariable ["mdu_jam_effectMode", "CRASH"]) do {
    case "CRASH":    {"IMPACT"};
    case "IMPACT":   {"OVERLOAD"};
    default          {"CRASH"};
};

player setVariable ["mdu_jammerEffect", mdu_jam_effectMode, true];
playSound "MDU_UI_Click";

switch (mdu_jam_effectMode) do {
    case "IMPACT": {
        hintSilent parseText "<t color='#FFBB33' size='1.1'>JAM EFFECT: FALL + IMPACT BOOM (FPVs)</t><br/>Jammed FPVs tumble down and detonate on ground impact; normal UAVs crash safely.";
    };
    case "OVERLOAD": {
        hintSilent parseText "<t color='#FF6633' size='1.1'>JAM EFFECT: AIR-EXPLODE (OVERLOAD)</t><br/>Jammed drones detonate immediately mid-air!";
    };
    default {
        hintSilent parseText "<t color='#55EE99' size='1.1'>JAM EFFECT: FALL ONLY (SAFE DISARM)</t><br/>Jammed drones lose control and drop cleanly without exploding.";
    };
};
