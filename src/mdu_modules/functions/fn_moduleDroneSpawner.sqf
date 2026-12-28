/*
 * Author: Maxwa
 * Eden & Zeus Module: Drone Swarm Waves (>= 1150m) & Safe Training Drone Spawner (Kleinvos drills).
 *
 * Native fenAIS Integration:
 *   If synced to one or more fenAIS_moduleCreateLocation modules in Eden, waits automatically until
 *   that AIS Location activates (player enters radius or its trigger fires) before launching the swarm!
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_activated", true, [true]]
];

if (!_activated || {isNull _logic} || {!isServer}) exitWith {};
if (isNil "MDU_fnc_spawnDroneWave") exitWith {
    diag_log "[MDU] MDU_Module_DroneSpawner requires mdu_ai.pbo to be loaded.";
};

private _centerPos       = getPosATL _logic;
private _mode            = _logic getVariable ["SpawnerMode", "SWARM"];
private _sideStr         = _logic getVariable ["SpawnerSide", "EAST"];
private _preset          = _logic getVariable ["DronePreset", "MIX"];
private _customClass     = _logic getVariable ["CustomClass", ""];
private _aiStyle         = _logic getVariable ["AIStyle", "AUTO"];
private _waveCount       = (_logic getVariable ["WaveCount", 2]) max 1;
private _dronesPerWave   = (_logic getVariable ["DronesPerWave", 4]) max 1;
private _waveInterval    = (_logic getVariable ["WaveInterval", 45]) max 10;
private _spawnDist       = (_logic getVariable ["SpawnDistance", 1150]) max 400;
private _approachDir     = _logic getVariable ["ApproachDir", "RANDOM"];
private _respawnTraining = _logic getVariable ["RespawnTraining", true];

private _side = switch (toUpper _sideStr) do {
    case "WEST": {west};
    case "GUER": {independent};
    default      {east};
};

private _spawnArgs = [
    _centerPos,
    _mode,
    _side,
    _preset,
    _customClass,
    _aiStyle,
    _waveCount,
    _dronesPerWave,
    _waveInterval,
    _spawnDist,
    _approachDir,
    _respawnTraining
];

// Check if synced to any fenAIS_moduleCreateLocation (AIS Location)
private _aisLocs = (synchronizedObjects _logic) select {
    (toLower (typeOf _x)) == "fenais_modulecreatelocation" || {!isNil {_x getVariable "fen_ais_location"}}
};

if !(_aisLocs isEqualTo []) exitWith {
    [_aisLocs, _spawnArgs] spawn {
        params ["_locs", "_args"];

        // Small initial grace period so fenAIS_moduleCreateLocation finishes setting fen_ais_location variables
        sleep 2.0;

        private _triggered = false;
        while {!_triggered} do {
            {
                private _loc = _x;
                if (!isNull _loc) then {
                    if (_loc getVariable ["fen_ais_locationTriggered", false]) then {
                        _triggered = true;
                    } else {
                        // Headless Client fallback: fenAIS marks fen_ais_locationTriggered local to HC when useHC=true
                        if (count (entities "HeadlessClient_F") > 0) then {
                            private _rad = _loc getVariable ["fen_ais_location", _loc getVariable ["radius", 1500]];
                            private _locPos = getPosATL _loc;
                            if ((allPlayers findIf {alive _x && {(_x distance2D _locPos) <= _rad}}) >= 0) then {
                                _triggered = true;
                            };
                        };
                    };
                };
            } forEach _locs;

            if (!_triggered) then {sleep 1.5;};
        };

        _args call MDU_fnc_spawnDroneWave;
    };
};

_spawnArgs call MDU_fnc_spawnDroneWave;
