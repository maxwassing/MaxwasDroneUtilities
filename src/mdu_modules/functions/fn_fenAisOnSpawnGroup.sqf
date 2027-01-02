/*
 * Author: Maxwa
 * Callback executed automatically by fenAIS_fnc_spawnGroup (via "exec:") whenever a
 * fenAIS location spawns or respawns a group hooked to an MDU module.
 *
 * Works seamlessly on Singleplayer, Hosted MP, Dedicated Server, and Headless Client!
 */

params [
    ["_grp", grpNull, [grpNull]],
    ["_actionType", "", [""]],
    ["_payload", [], [[]]]
];

if (isNull _grp) exitWith {};

// Collect unique vehicles and infantry units inside the freshly spawned fenAIS group
private _vehs = [];
private _men = [];
{
    if (!isNull _x && {alive _x}) then {
        private _v = vehicle _x;
        if (_v != _x) then {
            _vehs pushBackUnique _v;
        } else {
            if (_x isKindOf "CAManBase" && {!isPlayer _x}) then {
                _men pushBackUnique _x;
            };
        };
    };
} forEach (units _grp);

// Ensure fenAIS-spawned airborne UAVs/drones immediately engage rotors/engines & cruise velocity (Planes!)
{
    if (_x isKindOf "Air") then {
        _x engineOn true;
        if (_x isKindOf "Plane" && {((getPosATL _x) select 2) > 20} && {(vectorMagnitude (velocity _x)) < 25}) then {
            private _d = getDir _x;
            _x setVelocity [(sin _d) * 68, (cos _d) * 68, 0];
        };
    };
} forEach _vehs;

switch (_actionType) do {
    case "DRONE_AI": {
        if (!isNil "MDU_fnc_startDroneAI") then {
            _payload params [
                ["_style", "AUTO"],
                ["_patrolRad", 180],
                ["_detRange", 350],
                ["_load", 3],
                ["_dropAmmo", "G_40mm_HE"],
                ["_filter", "ALL"]
            ];
            {
                [_x, _style, [getPosASL _x, _patrolRad, _detRange, _load, _dropAmmo, _filter]] call MDU_fnc_startDroneAI;
            } forEach _vehs;
        };
    };

    case "UAV_OP": {
        if (!isNil "MDU_fnc_startUAVOperator") then {
            _payload params [
                ["_droneClass", "O_Crocus_AP"],
                ["_style", "AUTO"],
                ["_stock", 4],
                ["_maxSim", 2],
                ["_interval", 35],
                ["_range", 700],
                ["_cutOnDeath", true]
            ];
            {
                [_x, _droneClass, _style, _stock, _maxSim, _interval, _range, _cutOnDeath] call MDU_fnc_startUAVOperator;
            } forEach _men;
        };
    };

    case "FIBER_OPTIC": {
        _payload params [["_mode", "ENABLE"]];
        {
            private _newState = switch (_mode) do {
                case "DISABLE": {false};
                case "TOGGLE":  {!(_x getVariable ["mdu_isFiberOptic", false])};
                default         {true};
            };
            _x setVariable ["mdu_isFiberOptic", _newState, true];
        } forEach _vehs;
    };

    case "REGISTER_DRONE": {
        _payload params [["_cat", "AUTO"], ["_freq", 0], ["_forceActive", false]];
        {
            _x setVariable ["mdu_isDrone", true, true];
            _x setVariable ["mdu_ignoreDrone", false, true];
            if (_cat != "AUTO") then {
                _x setVariable ["mdu_category", _cat, true];
            };
            if (_freq >= 390 && {_freq <= 500}) then {
                _x setVariable ["mdu_rfFreq", _freq, true];
                _x setVariable ["mdu_rfData", nil, true];
            };
            if (_forceActive) then {
                _x setVariable ["mdu_forceActive", true, true];
            };
        } forEach _vehs;
    };

    case "STATIC_JAMMER": {
        if (!isNil "MDU_fnc_registerStaticJammer") then {
            _payload params [["_radius", 120], ["_active", true]];
            private _jamTargets = if (count _vehs > 0) then {_vehs} else {[leader _grp]};
            {
                if (!isNull _x) then {
                    [_x, _radius, _active] remoteExecCall ["MDU_fnc_registerStaticJammer", 2];
                };
            } forEach _jamTargets;
        };
    };

    case "DRONE_ALARM": {
        if (!isNil "MDU_fnc_registerDroneAlarm") then {
            _payload params [["_rad", 500], ["_sideStr", "AUTO"], ["_style", "CRAM"], ["_aud", 300], ["_light", true], ["_fo", false]];
            private _alarmTargets = if (count _vehs > 0) then {_vehs} else {[leader _grp]};
            {
                if (!isNull _x) then {
                    [_x, _rad, _sideStr, _style, _aud, _light, _fo] remoteExecCall ["MDU_fnc_registerDroneAlarm", 2];
                };
            } forEach _alarmTargets;
        };
    };

    case "CRAM_AI": {
        if (!isNil "MDU_fnc_startCramAI") then {
            _payload params [["_rng", 500], ["_elev", 5], ["_flak", true], ["_siren", true], ["_fo", true], ["_flt", "DRONES"], ["_unlim", false]];
            {
                if (!isNull _x && {alive _x}) then {
                    [_x, _rng, _elev, _flak, _siren, _fo, _flt, _unlim] call MDU_fnc_startCramAI;
                };
            } forEach _vehs;
        };
    };

    case "EW_SPEC": {
        if (!isNil "MDU_fnc_startEwSpecialist") then {
            _payload params [["_detR", 650], ["_relR", 900], ["_arty", true]];
            private _ewTargets = if (count _vehs > 0) then {_vehs} else {_men};
            {
                if (!isNull _x && {alive _x} && {!isPlayer _x}) then {
                    [_x, _detR, _relR, _arty] call MDU_fnc_startEwSpecialist;
                };
            } forEach _ewTargets;
        };
    };

    case "HEL_TURRET": {
        if (!isNil "MDU_fnc_startLaserTurret") then {
            _payload params [["_rng", 700], ["_elev", 4], ["_burn", 2.6], ["_flt", "DRONES"]];
            {
                if (!isNull _x && {alive _x}) then {
                    [_x, _rng, _elev, _burn, _flt] call MDU_fnc_startLaserTurret;
                };
            } forEach _vehs;
        };
    };
};
