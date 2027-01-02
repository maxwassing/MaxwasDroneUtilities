/*
 * Author: Maxwa
 * Client callback fired when a friendly 40mm Drone40 unfolds in mid-air.
 * Records the live UAV for optional Launch-Tube Cam handoff and auto-links the player's
 * UAV Terminal if they are not currently flying another drone.
 */

if (!hasInterface) exitWith {};

params [
    ["_uav", objNull, [objNull]],
    ["_variant", "RECON", [""]]
];

if (isNull _uav || {!alive _uav}) exitWith {};

mdu_gl_lastDrone40 = _uav;
mdu_gl_lastDrone40Time = diag_tickTime;

// Auto-link UAV Terminal if player carries one and isn't already controlling another drone
private _hasTerm = ([player] call MDU_fnc_hasMduTerminal) ||
    {(assignedItems player) findIf {(toLower _x) find "uavterminal" >= 0} >= 0};

if (_hasTerm && {isNull (getConnectedUAV player)}) then {
    player connectTerminalToUAV _uav;
};

private _agl = round ((getPosATL _uav) select 2);
private _msg = switch (toUpper _variant) do {
    case "HE":     {format ["[MDU Drone40] HE Loitering FPV unfolded at %1m AGL — hunting forward (RCtrl+O to redirect).", _agl]};
    case "JAMMER": {format ["[MDU Drone40] Airborne 65m RF Jammer deployed at %1m AGL (~%2s endurance).", _agl, round (missionNamespace getVariable ["mdu_jammer_drone40JamDuration", 95])]};
    default        {format ["[MDU Drone40] Recon/Laser UAV unfolded at %1m AGL — linked to UAV Terminal & AR Visor.", _agl]};
};
systemChat _msg;
