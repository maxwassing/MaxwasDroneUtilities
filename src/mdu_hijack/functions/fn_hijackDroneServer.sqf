/*
 * Author: Maxwa
 * Server-side MP/HC-safe drone/UGV hijacking handler.
 * Cleanly terminates enemy AI scripts (FPV_AI_Drones & MDU_AI), strips enemy crew,
 * safely waits for async setOwner 2 locality transfer before running AL commands,
 * spawns matching friendly UAV AI crew, preserves flight state, and hands control
 * to the hijacker (manual flight + map waypoints via UAV Terminal).
 *
 * Arguments:
 * 0: Target Drone/UGV <OBJECT>
 * 1: Hijacker Unit <OBJECT>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_hijacker", objNull, [objNull]]
];

if (!isServer) exitWith {
    [_drone, _hijacker] remoteExecCall ["MDU_fnc_hijackDroneServer", 2];
};

if (isNull _drone || {!alive _drone} || {isNull _hijacker} || {!alive _hijacker}) exitWith {};
if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {};
if ([_drone] call MDU_fnc_isFiberOptic) exitWith {};
if (_drone getVariable ["mdu_jammed", false]) exitWith {};
if (_drone getVariable ["mdu_hijack_inProgress", false]) exitWith {};

private _newSide = side group _hijacker;
if !(_newSide in [west, east, independent]) exitWith {};

_drone setVariable ["mdu_hijack_inProgress", true, false];

// 1) Terminate enemy AI scripts cleanly (FPV_AI_Drones + MDU_AI)
_drone setVariable ["FPV_AI_Drones_disabled", true, true];
_drone setVariable ["FPV_AI_Drones_disabledWhy", "hijacked by MDU", true];
_drone setVariable ["mdu_ai_stop", true, true];
_drone setVariable ["mdu_hijacked", true, true];
_drone setVariable ["mdu_jammed", false, true];
_drone setVariable ["mdu_jamMeter", 0];
private _oldLtObj = _drone getVariable ["mdu_ai_laserTargetObj", objNull];
if (!isNull _oldLtObj && {_oldLtObj isKindOf "LaserTarget"}) then {
    detach _oldLtObj;
    deleteVehicle _oldLtObj;
};
_drone setVariable ["mdu_ai_laserTargetObj", objNull, true];
_drone setVariable ["mdu_ai_laserTarget", objNull, true];

// Preserve altitude/velocity/fuel so airborne drones don't drop during crew swap
private _vel = velocity _drone;
private _posASL = getPosASL _drone;
private _dir = getDir _drone;
private _hadGunner = (count (allTurrets _drone)) > 0;

// 2) Disconnect ALL enemy human operators (piloting OR terminal-linked!) & strip old enemy AI crew FIRST
{
    if (_x != _hijacker) then {
        [_drone, false] remoteExecCall ["MDU_fnc_onHijackComplete", _x];
    };
} forEach ([_drone] call MDU_fnc_getUavOperators);

// Pull enemy crew group to server first (required on HC-owned UAVs so deleteVehicleCrew & setOwner succeed!)
private _oldGroup = group driver _drone;
if (!isNull _oldGroup && {groupOwner _oldGroup != 2}) then {
    _oldGroup setGroupOwner 2;
};
{
    if (!isPlayer _x) then {
        _drone deleteVehicleCrew _x;
        if (!isNull _x) then {deleteVehicle _x;};
    };
} forEach +(crew _drone);
if (!isNull _oldGroup && {count units _oldGroup == 0}) then {
    [_oldGroup] remoteExecCall ["MDU_fnc_deleteGroupLocal", groupOwner _oldGroup];
};

private _finishHijack = {
    params ["_drone", "_hijacker", "_newSide", "_vel", "_posASL", "_dir", "_hadGunner"];
    if (isNull _drone) exitWith {};
    _drone setVariable ["mdu_hijack_inProgress", false, false];
    if (!alive _drone || {_drone getVariable ["mdu_jammed", false]}) exitWith {};

    // Ensure no residual non-player crew remains before inserting friendly UAV AI
    {
        if (!isPlayer _x) then {
            _drone deleteVehicleCrew _x;
            if (!isNull _x) then {deleteVehicle _x;};
        };
    } forEach +(crew _drone);

    // Create native UAV crew via createVehicleCrew + joinSilent (preserves C++ flight controller on Heavy Heli UAVs
    // like MQ-12 Falcon & AH-6X while cleanly switching side & terminal linkability!)
    private _newGroup = createGroup [_newSide, true];
    private _aiClass = switch (_newSide) do {
        case west:        {"B_UAV_AI"};
        case east:        {"O_UAV_AI"};
        case independent: {"I_UAV_AI"};
        default           {"B_UAV_AI"};
    };

    if (unitIsUAV _drone) then {
        createVehicleCrew _drone;
        private _tmpGrp = group driver _drone;
        if (count (crew _drone) > 0) then {
            (crew _drone) joinSilent _newGroup;
        };
        if (!isNull _tmpGrp && {_tmpGrp != _newGroup} && {count (units _tmpGrp) == 0}) then {
            deleteGroup _tmpGrp;
        };
    };

    if (isNull (driver _drone)) then {
        private _drv = _newGroup createUnit [_aiClass, [0, 0, 0], [], 0, "NONE"];
        _drv moveInDriver _drone;
        if (isNull driver _drone) then {
            _drv moveInAny _drone;
        };
    };

    if (_hadGunner && {isNull (gunner _drone)}) then {
        private _gun = _newGroup createUnit [_aiClass, [0, 0, 0], [], 0, "NONE"];
        _gun moveInGunner _drone;
        if (vehicle _gun != _drone) then {
            deleteVehicle _gun;
        };
    };

    // Restore flight momentum, engine & fuel (guaranteed local to server here!)
    if (local _drone) then {
        _drone setHitPointDamage ["HitEngine", 0];
        _drone setFuel ((fuel _drone) max 0.85);
        _drone engineOn true;
        _drone setAutonomous true;
        if (_drone isKindOf "Air" && {((getPosATL _drone) select 2) > 2}) then {
            _drone setPosASL _posASL;
            _drone setDir _dir;
            if (_drone isKindOf "Plane") then {
                // Fixed-Wing Plane UAV: NEVER brake to 35% speed or it stalls! Preserve full cruise airspeed (>= 62 m/s)!
                private _pSpd = (vectorMagnitude _vel) max 65;
                _drone setVelocity [(sin _dir) * _pSpd, (cos _dir) * _pSpd, (_vel select 2) max 0];
                _drone flyInHeight (((getPosATL _drone) select 2) max 220);
            } else {
                _drone setVelocity [(_vel select 0) * 0.35, (_vel select 1) * 0.35, (_vel select 2) max 0];
                private _isHeavyH = (_drone isKindOf "Helicopter") && {(sizeOf (typeOf _drone)) >= 8};
                _drone flyInHeight (((getPosATL _drone) select 2) max (if (_isHeavyH) then {85} else {25}));
                if (_isHeavyH) then {
                    [_drone] spawn {
                        params ["_h"];
                        private _tEnd = diag_tickTime + 5.5;
                        while {!isNull _h && {alive _h} && {local _h} && {diag_tickTime < _tEnd} && {!(_h getVariable ["mdu_jammed", false])}} do {
                            private _v = velocity _h;
                            if (((getPosATL _h) select 2) > 3 && {(_v select 2) < -2.0}) then {
                                _h engineOn true;
                                _h setVelocity [_v select 0, _v select 1, 1.8];
                            };
                            sleep 0.12;
                        };
                    };
                };
            };
        };
    } else {
        // Fallback if ownership stayed on a client despite setOwner
        [_drone, 0] remoteExecCall ["MDU_fnc_damageEngineLocal", _drone];
        [_drone, (fuel _drone) max 0.85] remoteExecCall ["MDU_fnc_refuelDroneLocal", _drone];
    };

    _newGroup setBehaviour "AWARE";
    _newGroup setCombatMode "YELLOW";
    _drone setVariable ["mdu_ai_side", _newSide, true];
    _drone setVariable ["mdu_ai_running", false, true];

    while {(count (waypoints _newGroup)) > 0} do {
        deleteWaypoint [_newGroup, 0];
    };

    // Short delay so new friendly UAV crew syncs to the hijacker's client before terminal auto-connect
    [
        {
            params ["_uav", "_unit"];
            if (!isNull _uav && {alive _uav} && {!isNull _unit} && {alive _unit}) then {
                [_uav, true] remoteExecCall ["MDU_fnc_onHijackComplete", _unit];
            };
        },
        [_drone, _hijacker],
        0.20
    ] call CBA_fnc_waitAndExecute;
};

// 3) Stage A -> Wait until old HC/remote crew is fully stripped (setOwner 2 fails on occupied vehicles!)
//    Stage B -> Request server locality (setOwner 2) and wait until `local _drone`, then insert new crew!
[
    {
        params ["_drone"];
        if (isNull _drone || {!alive _drone}) exitWith {true};
        private _nonPlayers = (crew _drone) select {!isPlayer _x};
        if !(_nonPlayers isEqualTo []) then {
            {_drone deleteVehicleCrew _x; if (!isNull _x) then {deleteVehicle _x;};} forEach _nonPlayers;
            false
        } else {
            true
        }
    },
    {
        params ["_drone", "_hijacker", "_newSide", "_vel", "_posASL", "_dir", "_hadGunner", "_fnFinish"];
        if (isNull _drone || {!alive _drone}) exitWith {};
        if (!local _drone) then {
            _drone setOwner 2;
        };
        // Wait at least 0.15s after deleteVehicleCrew before createVehicleCrew to prevent Arma 3 engine C++ crew-slot races!
        private _readyAt = diag_tickTime + 0.15;
        [
            {
                params ["_d", "", "", "", "", "", "", "_rAt"];
                isNull _d || {!alive _d} || {local _d && {diag_tickTime >= _rAt}}
            },
            _fnFinish,
            [_drone, _hijacker, _newSide, _vel, _posASL, _dir, _hadGunner, _readyAt],
            1.5,
            _fnFinish
        ] call CBA_fnc_waitUntilAndExecute;
    },
    [_drone, _hijacker, _newSide, _vel, _posASL, _dir, _hadGunner, _finishHijack],
    1.5,
    {
        params ["_drone", "_hijacker", "_newSide", "_vel", "_posASL", "_dir", "_hadGunner", "_fnFinish"];
        if (!isNull _drone && {alive _drone} && {!local _drone}) then {_drone setOwner 2;};
        [_drone, _hijacker, _newSide, _vel, _posASL, _dir, _hadGunner] call _fnFinish;
    }
] call CBA_fnc_waitUntilAndExecute;
