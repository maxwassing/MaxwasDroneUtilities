/*
 * Author: Maxwa
 * Entry point for MDU Drone AI across all supported drone/UGV types and playstyles.
 * Cleanly stops if the drone is destroyed, jammed, hijacked, or manually flagged.
 *
 * Arguments:
 * 0: Drone / UGV <OBJECT>
 * 1: Playstyle <STRING> ("AUTO", "DROPPER", "BLITZ", "STALKER", "SKIRMISH", "INTERCEPTOR", "SCOUT", "UGV_HUNTER")
 * 2: Parameters Array [_patrolCenter, _patrolRadius, _detectRange, _payloadCount, _dropAmmo, _targetFilter]
 */

params [
    ["_drone", objNull, [objNull]],
    ["_style", "AUTO", [""]],
    ["_opts", [], [[]]],
    ["_isHandoff", false, [false]]
];

if (isNull _drone || {!alive _drone}) exitWith {};
if (!local _drone) exitWith {
    [_drone, _style, _opts, _isHandoff] remoteExecCall ["MDU_fnc_startDroneAI", _drone];
};
if (!_isHandoff && {_drone getVariable ["mdu_ai_running", false]}) exitWith {};

// Ensure the drone has an active AI crew so Arma flight physics & side work
if (count crew _drone == 0) then {
    createVehicleCrew _drone;
};

// Clear ArmaFPV's delayed `setCaptive true` (FPV_isUavCaptive) on combat AI drones so
// enemy infantry, vehicles & C-RAM can target attacking drones naturally (training drones stay untouched!)
if !(_drone getVariable ["mdu_trainingSafe", false]) then {
    if (captive _drone) then {_drone setCaptive false;};
    {if (local _x && {captive _x}) then {_x setCaptive false;};} forEach (crew _drone);
    [_drone] spawn {
        params ["_d"];
        sleep 0.65;
        if (!isNull _d && {alive _d} && {local _d} && {!(_d getVariable ["mdu_trainingSafe", false])} && {!(_d getVariable ["mdu_jammed", false])}) then {
            if (captive _d) then {_d setCaptive false;};
            {if (local _x && {captive _x}) then {_x setCaptive false;};} forEach (crew _d);
        };
    };
};

private _uavSide = side group _drone;
if (_uavSide isEqualTo sideUnknown || {_uavSide isEqualTo civilian}) then {
    _uavSide = [east, west, independent, east] param [getNumber (configOf _drone >> "side"), east];
};

// Auto-pick best playstyle from drone category/weapons if "AUTO"
private _styleU = toUpper _style;
if (_styleU == "AUTO") then {
    private _cat = [_drone] call MDU_fnc_getDroneCategory;
    private _hasGun = (count ((weapons _drone) - ["Laserdesignator_mounted", "CMFlareLauncher"])) > 0;
    _styleU = switch (_cat) do {
        case "DROPPER":    {"DROPPER"};
        case "FPV":        {selectRandom ["BLITZ", "STALKER"]};
        case "UGV":        {"UGV_HUNTER"};
        case "FIXED_WING": {"SCOUT"};
        default            {if (_hasGun) then {"SKIRMISH"} else {"SCOUT"}};
    };
};

_opts params [
    ["_patrolCenter", getPosASL _drone, [[]]],
    ["_patrolRadius", 180, [0]],
    ["_detectRange", 0, [0]],
    ["_payloadCount", 3, [0]],
    ["_dropAmmo", "G_40mm_HE", [""]],
    ["_targetFilter", "ALL", [""]] // "ALL", "INFANTRY", "VEHICLES", "AIR", "DRONES"
];

// Apply realistic per-drone detection range variance (default ~350m +/-20% -> ~280-420m)
// plus role-based altitude/optics modifiers (higher Scout & Interceptor spot further!)
private _baseDet = if (_detectRange > 0) then {
    _detectRange
} else {
    missionNamespace getVariable ["mdu_ai_detectRangeBase", 350]
};
private _varFrac = ((missionNamespace getVariable ["mdu_ai_detectVariancePct", 20]) max 0 min 45) / 100;
private _randFactor = (1 - _varFrac) + (random (2 * _varFrac));
private _roleMult = switch (_styleU) do {
    case "INTERCEPTOR": {1.60};
    case "RELAY":       {1.50};
    case "SCOUT":       {1.35};
    case "SKIRMISH":    {1.12};
    default             {1.00};
};
private _effDetectRange = round ((_baseDet * _randFactor * _roleMult) max 120);

private _runTok = (_drone getVariable ["mdu_ai_runToken", 0]) + 1;
_drone setVariable ["mdu_ai_runToken", _runTok, false];
_drone setVariable ["mdu_ai_running", true, true];
_drone setVariable ["mdu_ai_stop", false, true];
_drone setVariable ["mdu_ai_style", _styleU, true];
_drone setVariable ["mdu_ai_side", _uavSide, true];
_drone setVariable ["mdu_ai_effDetectRange", _effDetectRange, true];
_drone setVariable ["mdu_ai_home", _patrolCenter, true];
_drone setVariable ["mdu_ai_initArgs", [_styleU, [_patrolCenter, _patrolRadius, _effDetectRange, _payloadCount, _dropAmmo, _targetFilter]], true];
_drone setVariable ["FPV_AI_Drones_managed", true, true]; // Prevent double-management

if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
    [format ["[MDU AI] Started %1 AI on %2 (%3, detect %4m)", _styleU, typeOf _drone, _uavSide, _effDetectRange]] remoteExecCall ["MDU_fnc_debugChat", 0];
};

switch (_styleU) do {
    case "DROPPER": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _payloadCount, _dropAmmo, _targetFilter] spawn MDU_fnc_aiDropper;
    };
    case "BLITZ";
    case "STALKER": {
        [_drone, _uavSide, _styleU, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiFpvStyle;
    };
    case "SCOUT": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiScout;
    };
    case "RELAY": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiRelay;
    };
    case "AMBUSH": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _payloadCount, _dropAmmo, _targetFilter] spawn MDU_fnc_aiAmbush;
    };
    case "SKIRMISH": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiSkirmish;
    };
    case "INTERCEPTOR": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiInterceptor;
    };
    case "UGV_HUNTER": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiUgvHunter;
    };
    default {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _effDetectRange, _targetFilter] spawn MDU_fnc_aiScout;
    };
};
