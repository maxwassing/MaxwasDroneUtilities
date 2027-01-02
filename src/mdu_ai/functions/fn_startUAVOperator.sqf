/*
 * Author: Maxwa
 * AI UAV Operator loop: turns any AI soldier into a dedicated drone operator
 * who hunkers down in cover and periodically launches drones (Crocus FPV, Tura Dropper,
 * Darter Scout, or custom class) toward enemy positions until killed or incapacitated!
 *
 * Arguments:
 * 0: Operator Unit <OBJECT>
 * 1: Drone Classname <STRING> (e.g. "O_Crocus_AP", "O_Tura_UAV_02_IED_lxWS", "O_UAV_01_F")
 * 2: AI Playstyle <STRING> ("AUTO", "BLITZ", "STALKER", "DROPPER", "SCOUT")
 * 3: Total Drones in Stock <NUMBER> (-1 = unlimited)
 * 4: Max Simultaneous Active Drones <NUMBER>
 * 5: Launch Interval (seconds) <NUMBER>
 * 6: Activation / Threat Range (meters) <NUMBER>
 * 7: Cut Drone Link on Operator Death <BOOL>
 */

params [
    ["_op", objNull, [objNull]],
    ["_droneClass", "O_Crocus_AP", [""]],
    ["_style", "AUTO", [""]],
    ["_stock", 4, [0]],
    ["_maxActive", 2, [0]],
    ["_interval", 35, [0]],
    ["_actRange", 700, [0]],
    ["_cutOnDeath", false, [false]],
    ["_isHandoff", false, [false]]
];

if (isNull _op || {!alive _op} || {isPlayer _op}) exitWith {};
if (!local _op) exitWith {
    [_op, _droneClass, _style, _stock, _maxActive, _interval, _actRange, _cutOnDeath, _isHandoff] remoteExecCall ["MDU_fnc_startUAVOperator", _op];
};
if (!_isHandoff && {_op getVariable ["mdu_op_active", false]} && {!(scriptDone (_op getVariable ["mdu_op_localScript", scriptNull]))}) exitWith {};

// Safe fallback if requested mod drone class is not loaded in current modset
if (!isClass (configFile >> "CfgVehicles" >> _droneClass)) then {
    private _side = side group _op;
    _droneClass = switch (_side) do {
        case west:        {"B_UAV_01_F"};
        case independent: {"I_UAV_01_F"};
        default           {"O_UAV_01_F"};
    };
};

private _opGen = (_op getVariable ["mdu_op_gen", 0]) + 1;
_op setVariable ["mdu_op_gen", _opGen, false];
_op setVariable ["mdu_op_active", true, true];
_op setVariable ["mdu_op_args", [_droneClass, _style, _stock, _maxActive, _interval max 8, _actRange max 100, _cutOnDeath], true];
_op setUnitPos "MIDDLE";
_op disableAI "PATH";
_op setBehaviour "AWARE";

private _opHdl = [_op, _droneClass, _style, _stock, _maxActive, _interval max 8, _actRange max 100, _cutOnDeath, _opGen] spawn {
    params ["_op", "_droneClass", "_style", "_stock", "_maxActive", "_interval", "_actRange", "_cutOnDeath", "_myOpGen"];

    private _opSide = side group _op;
    private _launched = [];
    private _remaining = _stock;
    private _handedOff = false;

    while {
        !isNull _op &&
        {alive _op} &&
        {(_op getVariable ["mdu_op_gen", _myOpGen]) == _myOpGen} &&
        {lifeState _op != "INCAPACITATED"} &&
        {!(_op getVariable ["ACE_isUnconscious", false])} &&
        {_remaining != 0}
    } do {
        if (!local _op) exitWith {
            _handedOff = true;
            _op setVariable ["mdu_op_args", [_droneClass, _style, _remaining, _maxActive, _interval, _actRange, _cutOnDeath], true];
            [_op, _droneClass, _style, _remaining, _maxActive, _interval, _actRange, _cutOnDeath, true] remoteExecCall ["MDU_fnc_startUAVOperator", _op];
        };

        // Prune dead / jammed / hijacked drones
        _launched = _launched select {
            !isNull _x && {alive _x} && {!(_x getVariable ["mdu_jammed", false])} && {!(_x getVariable ["mdu_hijacked", false])}
        };

        // Check for nearby enemies or target relayed by a friendly Scout drone (uses synced time across Server/HC)
        private _targetPos = [];
        private _relayed = _op getVariable ["mdu_op_relayedTarget", [objNull, -999]];
        if (!isNull (_relayed select 0) && {alive (_relayed select 0)} && {(time - (_relayed select 1)) < 40}) then {
            _targetPos = getPosASL (_relayed select 0);
        } else {
            private _effActRange = if (time < (_op getVariable ["mdu_op_relayBoostUntil", -999])) then {_actRange * 1.45} else {_actRange};
            private _nearHostiles = (getPosATL _op) nearEntities [["CAManBase", "LandVehicle"], _effActRange];
            private _idx = _nearHostiles findIf {
                alive _x && {!(_x isKindOf "HeadlessClient_F")} && {[_opSide, side group _x] call BIS_fnc_sideIsEnemy}
            };
            if (_idx >= 0) then {
                _targetPos = getPosASL (_nearHostiles select _idx);
            };
        };

        if (!(_targetPos isEqualTo []) && {(count _launched) < _maxActive}) then {
            // Launch drone cleanly ~2.5m ahead and ~2.8m above operator
            private _spawnAGL = _op modelToWorld [0, 2.5, 2.8];
            private _drone = createVehicle [_droneClass, _spawnAGL, [], 0, "FLY"];
            if (!isNull _drone) then {
                _drone setDir (_op getDir (ASLToAGL _targetPos));
                _drone setPosATL [_spawnAGL select 0, _spawnAGL select 1, (_spawnAGL select 2) max 2.5];

                // Create native UAV crew via createVehicleCrew + joinSilent (preserves C++ flight controller!)
                private _aiCrewClass = switch (_opSide) do {
                    case west:        {"B_UAV_AI"};
                    case independent: {"I_UAV_AI"};
                    default           {"O_UAV_AI"};
                };
                private _grp = createGroup [_opSide, true];
                createVehicleCrew _drone;
                private _tmpGrp = group driver _drone;
                if (count (crew _drone) > 0) then {
                    (crew _drone) joinSilent _grp;
                };
                if (!isNull _tmpGrp && {_tmpGrp != _grp} && {count (units _tmpGrp) == 0}) then {
                    deleteGroup _tmpGrp;
                };
                if (isNull (driver _drone)) then {
                    private _drv = _grp createUnit [_aiCrewClass, [0, 0, 0], [], 0, "NONE"];
                    _drv moveInDriver _drone;
                };
                if ((count (allTurrets _drone)) > 0 && {isNull (gunner _drone)}) then {
                    private _gun = _grp createUnit [_aiCrewClass, [0, 0, 0], [], 0, "NONE"];
                    _gun moveInGunner _drone;
                    if (vehicle _gun != _drone) then {deleteVehicle _gun;};
                };
                if (_drone isKindOf "Plane") then {
                    private _pDir = getDir _drone;
                    _drone setVelocity [(sin _pDir) * 68, (cos _pDir) * 68, 0];
                };
                _drone engineOn true;

                // Pick random exciting style if "RANDOM"
                private _useStyle = if (toUpper _style == "RANDOM") then {
                    selectRandom ["BLITZ", "STALKER", "DROPPER"]
                } else {
                    _style
                };

                if (_op getVariable ["mdu_ai_alwaysActive", false]) then {
                    _drone setVariable ["mdu_ai_alwaysActive", true, true];
                };
                [_drone, _useStyle, [_targetPos, 150, 360, 3, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;

                _launched pushBack _drone;
                if (_remaining > 0) then {_remaining = _remaining - 1;};

                if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                    [format ["[MDU Operator] Launched %1 (%2) -> %3 left", _droneClass, _useStyle, _remaining]] remoteExecCall ["MDU_fnc_debugChat", 0];
                };
            };
            // Responsive interval wait: wakes within 0.5s if operator is killed/incapacitated so cutOnDeath fires immediately!
            private _waitEnd = diag_tickTime + _interval;
            waitUntil {
                sleep 0.5;
                diag_tickTime >= _waitEnd ||
                {isNull _op} ||
                {!alive _op} ||
                {lifeState _op == "INCAPACITATED"} ||
                {_op getVariable ["ACE_isUnconscious", false]} ||
                {!local _op}
            };
        } else {
            private _idleEnd = diag_tickTime + 3.0;
            waitUntil {
                sleep 0.5;
                diag_tickTime >= _idleEnd ||
                {isNull _op} ||
                {!alive _op} ||
                {lifeState _op == "INCAPACITATED"} ||
                {_op getVariable ["ACE_isUnconscious", false]} ||
                {!local _op}
            };
        };
    };

    if (!isNull _op && {!_handedOff} && {(_op getVariable ["mdu_op_gen", _myOpGen]) == _myOpGen}) then {
        _op setVariable ["mdu_op_active", false, true];
    };

    // Optional realism: if operator is eliminated or incapacitated while piloting drones, cut their RF link!
    if (!_handedOff && {_cutOnDeath} && {isNull _op || {!alive _op} || {lifeState _op == "INCAPACITATED"} || {_op getVariable ["ACE_isUnconscious", false]}}) then {
        {
            if (!isNull _x && {alive _x} && {!(_x getVariable ["mdu_hijacked", false])}) then {
                if (!isNil "MDU_fnc_jamDroneLocal") then {
                    [_x, _op, "OPERATOR_KILLED"] remoteExecCall ["MDU_fnc_jamDroneLocal", _x];
                } else {
                    _x setVariable ["mdu_ai_stop", true, true];
                    [_x, 0] remoteExecCall ["MDU_fnc_refuelDroneLocal", _x];
                };
            };
        } forEach _launched;
    };
};
_op setVariable ["mdu_op_localScript", _opHdl, false];
