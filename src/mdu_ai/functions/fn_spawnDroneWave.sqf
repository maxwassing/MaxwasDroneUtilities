/*
 * Author: Maxwa
 * Server-side Drone Swarm & Safe Training Drone Spawner (ideal for Kleinvos scenarios!).
 *
 * Modes:
 *   - "SWARM"    : spawns waves of attack/dropper/skirmish drones at >= 1150m (outside 1km radar)
 *                  from chosen compass bearing(s) inbound toward the target zone.
 *   - "TRAINING" : spawns safe non-lethal practice drones orbiting the training area (optional auto-respawn
 *                  after being jammed, hijacked, or shot down so squads can practice EW endlessly!).
 */

params [
    ["_centerPos", [0, 0, 0], [[]]],
    ["_mode", "SWARM", [""]],
    ["_side", east, [east]],
    ["_dronePreset", "MIX", [""]],
    ["_customClass", "", [""]],
    ["_aiStyle", "AUTO", [""]],
    ["_waveCount", 2, [0]],
    ["_dronesPerWave", 4, [0]],
    ["_waveInterval", 45, [0]],
    ["_spawnDist", 1150, [0]],
    ["_approachDir", "RANDOM", [""]],
    ["_respawnTraining", true, [true]]
];

if (!isServer) exitWith {
    _this remoteExecCall ["MDU_fnc_spawnDroneWave", 2];
};

// Helper to resolve safe valid classname in current modset
private _pickDroneClass = {
    params ["_preset", "_custom", "_s"];
    if (_preset == "CUSTOM" && {_custom != ""} && {isClass (configFile >> "CfgVehicles" >> _custom)}) exitWith {_custom};

    private _pool = switch (_preset) do {
        case "CROCUS_AP":    {["O_Crocus_AP"]};
        case "CROCUS_AT":    {["O_Crocus_AT"]};
        case "CROCUS_EMBER": {["O_Crocus_Ember"]};
        case "TURA":         {["O_Tura_UAV_02_IED_lxWS", "I_Tura_UAV_02_IED_lxWS", "O_UAV_01_F"]};
        case "GUN_BUSTARD":  {
            if (_s == west) then {
                ["B_UAV_02_lxWS", "ION_UAV_02_lxWS", "B_T_UAV_03_dynamicLoadout_F", "B_UAV_01_F"]
            } else {
                if (_s == independent) then {
                    ["I_UAV_02_lxWS", "O_UAV_02_lxWS", "I_UAV_01_F"]
                } else {
                    ["O_UAV_02_lxWS", "I_UAV_02_lxWS", "B_T_UAV_03_dynamicLoadout_F", "O_UAV_01_F"]
                }
            }
        };
        case "DARTER":       {if (_s == west) then {["B_UAV_01_F"]} else {["O_UAV_01_F"]}};
        default              {["O_Crocus_AP", "O_Crocus_AT", "O_Crocus_Ember", "O_Tura_UAV_02_IED_lxWS", "O_UAV_01_F"]};
    };

    private _valid = _pool select {isClass (configFile >> "CfgVehicles" >> _x)};
    if (_valid isEqualTo []) exitWith {
        if (_s == west) then {"B_UAV_01_F"} else {"O_UAV_01_F"}
    };
    selectRandom _valid
};

private _spawnOne = {
    params ["_cls", "_posATL", "_dir", "_s", "_style", "_tgtCenter", "_isTraining", ["_presetTag", ""]];
    private _isSurf = (_cls isKindOf "LandVehicle") || {_cls isKindOf "Ship"};
    private _spPos = if (_isSurf) then {[_posATL select 0, _posATL select 1, 0]} else {_posATL};
    private _d = createVehicle [_cls, _spPos, [], 0, if (_isSurf) then {"NONE"} else {"FLY"}];
    if (isNull _d) exitWith {objNull};
    _d setDir _dir;
    _d setPosATL _spPos;
    if (_d isKindOf "Plane") then {
        _d setVelocity [(sin _dir) * 68, (cos _dir) * 68, 0];
    };

    private _aiCrew = switch (_s) do {
        case west:        {"B_UAV_AI"};
        case independent: {"I_UAV_AI"};
        default           {"O_UAV_AI"};
    };
    private _grp = createGroup [_s, true];
    createVehicleCrew _d;
    private _tmpGrp = group driver _d;
    if (count (crew _d) > 0) then {
        (crew _d) joinSilent _grp;
    };
    if (!isNull _tmpGrp && {_tmpGrp != _grp} && {count (units _tmpGrp) == 0}) then {
        deleteGroup _tmpGrp;
    };
    if (isNull (driver _d)) then {
        private _drv = _grp createUnit [_aiCrew, [0, 0, 0], [], 0, "NONE"];
        _drv moveInDriver _d;
    };
    if ((count (allTurrets _d)) > 0 && {isNull (gunner _d)}) then {
        private _gun = _grp createUnit [_aiCrew, [0, 0, 0], [], 0, "NONE"];
        _gun moveInGunner _d;
        if (vehicle _gun != _d) then {deleteVehicle _gun;};
    };
    // Only swap Falcon pylons to Minigun pods when falling back from GUN_BUSTARD (preserve DAR/Scalpel on explicit CustomClass!)
    if (_presetTag == "GUN_BUSTARD" && {(toLower _cls) find "uav_03" >= 0} && {isClass (configFile >> "CfgMagazines" >> "PylonWeapon_2000Rnd_65x39_belt")}) then {
        _d setPylonLoadout [1, "PylonWeapon_2000Rnd_65x39_belt", true, [0]];
        _d setPylonLoadout [2, "", true];
        _d setPylonLoadout [3, "", true];
        _d setPylonLoadout [4, "PylonWeapon_2000Rnd_65x39_belt", true, [0]];
        {_d removeWeaponTurret [_x, [0]]; _d removeWeaponTurret [_x, [-1]];} forEach ["missiles_DAR", "missiles_SCALPEL"];
    };
    _d engineOn true;

    if (_isTraining) then {
        _d setVariable ["mdu_trainingSafe", true, true];
    };

    private _useStyle = if (toUpper _style == "RANDOM") then {
        selectRandom ["BLITZ", "STALKER", "DROPPER", "SCOUT"]
    } else {
        _style
    };
    if (_isTraining && {_useStyle == "AUTO"}) then {_useStyle = "SCOUT";};

    private _cASL = AGLToASL [_tgtCenter select 0, _tgtCenter select 1, 0];
    private _baseDet = missionNamespace getVariable ["mdu_ai_detectRangeBase", 350];
    [_d, _useStyle, [_cASL, if (_isTraining) then {160} else {180}, if (_isTraining) then {260} else {_baseDet}, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
    _d
};

// ============================================================================
// TRAINING MODE (Safe orbiting practice drones + optional auto-respawn!)
// ============================================================================
if (toUpper _mode == "TRAINING") exitWith {
    [_centerPos, _side, _dronePreset, _customClass, _aiStyle, _dronesPerWave max 1, _respawnTraining, _pickDroneClass, _spawnOne] spawn {
        params ["_cPos", "_s", "_preset", "_custom", "_style", "_count", "_respawn", "_fnPick", "_fnSpawn"];

        private _active = [];
        for "_i" from 0 to (_count - 1) do {
            private _ang = (_i * (360 / _count)) + (random 20);
            private _rad = 110 + (random 120);
            private _alt = 35 + ((_i mod 3) * 18);
            private _p = [(_cPos select 0) + (sin _ang) * _rad, (_cPos select 1) + (cos _ang) * _rad, _alt];
            private _cls = [_preset, _custom, _s] call _fnPick;
            private _d = [_cls, _p, (_ang + 90) mod 360, _s, _style, _cPos, true, _preset] call _fnSpawn;
            if (!isNull _d) then {_active pushBack _d;};
            sleep 0.4;
        };

        if (!_respawn) exitWith {};

        // Keep replenishing training drones 15s after they get jammed, hijacked, or destroyed
        // (pauses automatically when no players are within 1500m to save persistent server resources!)
        while {true} do {
            sleep 15;
            if ((allPlayers findIf {alive _x && {(_x distance2D _cPos) <= 1500}}) >= 0) then {
                _active = _active select {
                    !isNull _x && {alive _x} && {!(_x getVariable ["mdu_jammed", false])} && {!(_x getVariable ["mdu_hijacked", false])}
                };
                while {(count _active) < _count} do {
                    private _ang = random 360;
                    private _rad = 150 + (random 130);
                    private _alt = 40 + (random 35);
                    private _p = [(_cPos select 0) + (sin _ang) * _rad, (_cPos select 1) + (cos _ang) * _rad, _alt];
                    private _cls = [_preset, _custom, _s] call _fnPick;
                    private _d = [_cls, _p, (_ang + 90) mod 360, _s, _style, _cPos, true, _preset] call _fnSpawn;
                    if (isNull _d) exitWith {};
                    _active pushBack _d;
                    sleep 1.0;
                };
            };
        };
    };
};

// ============================================================================
// SWARM MODE (Waves spawning >= 1150m out so they enter radar naturally!)
// ============================================================================
[_centerPos, _side, _dronePreset, _customClass, _aiStyle, _waveCount max 1, _dronesPerWave max 1, _waveInterval max 10, _spawnDist max 400, _approachDir, _pickDroneClass, _spawnOne] spawn {
    params ["_cPos", "_s", "_preset", "_custom", "_style", "_waves", "_perWave", "_interval", "_dist", "_dirStr", "_fnPick", "_fnSpawn"];

    private _dirMap = createHashMapFromArray [
        ["N", 0], ["NE", 45], ["E", 90], ["SE", 135],
        ["S", 180], ["SW", 225], ["W", 270], ["NW", 315]
    ];

    for "_w" from 1 to _waves do {
        private _baseAz = if (toUpper _dirStr in _dirMap) then {
            _dirMap get (toUpper _dirStr)
        } else {
            random 360
        };

        for "_i" from 0 to (_perWave - 1) do {
            private _spread = if (_perWave > 1) then {((_i / (_perWave - 1)) - 0.5) * 44} else {0};
            private _az = _baseAz + _spread;
            private _alt = 55 + ((_i mod 4) * 16);
            private _p = [
                (_cPos select 0) + (sin _az) * (_dist + (random 80)),
                (_cPos select 1) + (cos _az) * (_dist + (random 80)),
                _alt
            ];
            private _cls = [_preset, _custom, _s] call _fnPick;
            [_cls, _p, (_az + 180) mod 360, _s, _style, _cPos, false, _preset] call _fnSpawn;
            sleep 1.2;
        };

        if (_w < _waves) then {
            sleep _interval;
        };
    };
};
