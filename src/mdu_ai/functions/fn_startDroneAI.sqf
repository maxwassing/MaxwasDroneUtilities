/*
 * Author: Maxwa
 * Entry point for MDU Drone AI across all supported drone/UGV types and playstyles.
 * Cleanly stops if the drone is destroyed, jammed, hijacked, or manually flagged.
 *
 * Arguments:
 * 0: Drone / UGV <OBJECT>
 * 1: Playstyle <STRING> ("AUTO", "DROPPER", "BLITZ", "STALKER", "SCOUT", "UGV_HUNTER")
 * 2: Parameters HashMap or Array [_patrolCenter, _patrolRadius, _detectRange, _payloadCount, _dropAmmo, _targetFilter]
 */

params [
    ["_drone", objNull, [objNull]],
    ["_style", "AUTO", [""]],
    ["_opts", [], [[]]]
];

if (!isServer) exitWith {
    [_drone, _style, _opts] remoteExecCall ["MDU_fnc_startDroneAI", 2];
};

if (isNull _drone || {!alive _drone}) exitWith {};
if (_drone getVariable ["mdu_ai_running", false]) exitWith {};

// Ensure the drone has an active AI crew so Arma flight physics & side work
if (count crew _drone == 0) then {
    createVehicleCrew _drone;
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
    ["_detectRange", 350, [0]],
    ["_payloadCount", 3, [0]],
    ["_dropAmmo", "G_40mm_HE", [""]],
    ["_targetFilter", "ALL", [""]] // "ALL", "INFANTRY", "VEHICLES", "AIR"
];

_drone setVariable ["mdu_ai_running", true, true];
_drone setVariable ["mdu_ai_stop", false, true];
_drone setVariable ["mdu_ai_style", _styleU, true];
_drone setVariable ["mdu_ai_side", _uavSide, true];
_drone setVariable ["mdu_ai_home", _patrolCenter, false];
_drone setVariable ["FPV_AI_Drones_managed", true, true]; // Prevent double-management

if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
    format ["[MDU AI] Started %1 AI on %2 (%3)", _styleU, typeOf _drone, _uavSide] remoteExec ["systemChat", 0];
};

switch (_styleU) do {
    case "DROPPER": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _detectRange, _payloadCount, _dropAmmo, _targetFilter] spawn MDU_fnc_aiDropper;
    };
    case "BLITZ";
    case "STALKER": {
        [_drone, _uavSide, _styleU, _patrolCenter, _patrolRadius, _detectRange, _targetFilter] spawn MDU_fnc_aiFpvStyle;
    };
    case "SCOUT": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
    };
    case "SKIRMISH": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _detectRange, _targetFilter] spawn MDU_fnc_aiSkirmish;
    };
    case "UGV_HUNTER": {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _detectRange, _targetFilter] spawn MDU_fnc_aiUgvHunter;
    };
    default {
        [_drone, _uavSide, _patrolCenter, _patrolRadius, _detectRange, _targetFilter] spawn MDU_fnc_aiScout;
    };
};
