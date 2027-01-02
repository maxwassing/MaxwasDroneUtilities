/*
 * Author: Maxwa
 * Server-authoritative deployment of a 40mm tube-launched Drone40 quadcopter.
 * Variants:
 *   - RECON  : Mini EO/TI Recon & Laser Designator quadcopter (SCOUT AI + AR Visor Uplink + Terminal link)
 *   - HE     : Compact Loitering Strike drone (BLITZ AI; locks onto active friendly laser or enemies ahead!)
 *   - JAMMER : Airborne 65m RF Jammer drone (SCOUT orbit + 65m jamming bubble for ~95s micro-battery!)
 */

params [
    ["_shooter", objNull, [objNull]],
    ["_variant", "RECON", [""]],
    ["_deployASL", [0, 0, 0], [[]]],
    ["_fwdDir", [0, 1, 0], [[]]],
    ["_watchList", [], [[]]]
];

if (!isServer || {isNull _shooter}) exitWith {};

private _varU = toUpper _variant;
private _side = side group _shooter;
if (_side isEqualTo sideUnknown || {_side isEqualTo civilian}) then {
    _side = [east, west, independent, west] param [getNumber (configOf _shooter >> "side"), west];
};

// Pick best compact quadcopter asset (zero custom .p3d models!)
private _uavClass = switch (_side) do {
    case east: {
        if (_varU == "HE" && {isClass (configFile >> "CfgVehicles" >> "O_Crocus_AP")}) then {"O_Crocus_AP"} else {"O_UAV_01_F"}
    };
    case independent: {
        if (_varU == "HE" && {isClass (configFile >> "CfgVehicles" >> "I_Crocus_AP")}) then {"I_Crocus_AP"} else {"I_UAV_01_F"}
    };
    default {
        if (_varU == "HE" && {isClass (configFile >> "CfgVehicles" >> "B_Crocus_AP")}) then {"B_Crocus_AP"} else {"B_UAV_01_F"}
    };
};

private _uav = createVehicle [_uavClass, ASLToAGL _deployASL, [], 0, "FLY"];
if (isNull _uav) exitWith {};

private _hdg = ((_fwdDir select 0) atan2 (_fwdDir select 1) + 360) mod 360;
_uav setPosASL _deployASL;
_uav setDir _hdg;
_uav engineOn true;

// Ensure friendly side-matched AI crew (so Arma flight physics, side IFF & UAV terminal work immediately)
private _aiCls = switch (_side) do {
    case east:        {"O_UAV_AI"};
    case independent: {"I_UAV_AI"};
    default           {"B_UAV_AI"};
};
private _grp = createGroup [_side, true];
private _drv = _grp createUnit [_aiCls, [0, 0, 0], [], 0, "NONE"];
_drv moveInDriver _uav;
if (isNull driver _uav) then {
    deleteVehicle _drv;
    createVehicleCrew _uav;
    if (count crew _uav > 0) then {(crew _uav) joinSilent _grp;};
};
if ((count (allTurrets _uav)) > 0 && {isNull (gunner _uav)}) then {
    private _gun = _grp createUnit [_aiCls, [0, 0, 0], [], 0, "NONE"];
    _gun moveInGunner _uav;
    if (vehicle _gun != _uav) then {deleteVehicle _gun;};
};

_uav setVariable ["mdu_isDrone40", true, true];
_uav setVariable ["mdu_drone40Variant", _varU, true];
_uav setVariable ["mdu_ai_alwaysActive", true, true];
_uav setVariable ["mdu_ai_side", _side, true];
_uav setVariable ["mdu_drone40Shooter", _shooter, true];

// Expose cleanly to Zeus curators
{
    _x addCuratorEditableObjects [[_uav] + (crew _uav), true];
} forEach allCurators;

switch (_varU) do {
    case "HE": {
        _uav setVariable ["mdu_category", "FPV", true];
        _uav setVelocity [(_fwdDir select 0) * 14, (_fwdDir select 1) * 14, 1.5];

        // Search zone starts ~130m ahead along launch bearing (or centers on an active friendly laser spot!)
        private _searchPos = _deployASL vectorAdd (_fwdDir vectorMultiply 130);
        private _lasers = (entities "LaserTarget") select {
            !isNull _x && {(_x distance _deployASL) <= 750}
        };
        if !(_lasers isEqualTo []) then {
            private _lObj = _lasers select 0;
            _searchPos = getPosASL _lObj;
            // If an enemy stands near the active laser spot, relay them directly to the loitering HE drone!
            private _nearTgt = (ASLToAGL _searchPos) nearEntities [["CAManBase", "LandVehicle"], 35];
            private _hostiles = _nearTgt select {
                alive _x && {[_side, side group _x] call BIS_fnc_sideIsEnemy}
            };
            if !(_hostiles isEqualTo []) then {
                _uav setVariable ["mdu_ai_relayedTarget", [_hostiles select 0, time], true];
            };
        };

        if (!isNil "MDU_fnc_startDroneAI") then {
            [_uav, "BLITZ", [_searchPos, 175, 340, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        };
    };

    case "JAMMER": {
        _uav setVelocity [(_fwdDir select 0) * 5, (_fwdDir select 1) * 5, 1.2];
        [_uav, 65, true, _side] call MDU_fnc_registerStaticJammer;
        if (!isNil "MDU_fnc_startDroneAI") then {
            [_uav, "SCOUT", [_deployASL, 65, 350, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        };

        // Realistic micro-battery endurance for a 40mm airborne jammer (~95s default)
        private _dur = (missionNamespace getVariable ["mdu_jammer_drone40JamDuration", 95]) max 20;
        [_uav, _dur] spawn {
            params ["_d", "_life"];
            sleep _life;
            if (!isNull _d && {alive _d} && {!(_d getVariable ["mdu_jammed", false])}) then {
                _d setVariable ["mdu_jammerState", [false, 0, 0], true];
                _d setVariable ["mdu_staticJammer", false, true];
                [_d, objNull, "BATTERY_DEPLETED", "CRASH"] remoteExecCall ["MDU_fnc_jamDroneLocal", _d];
            };
        };
    };

    default {
        // RECON / LASER DESIGNATOR quadcopter orbiting above launch apex!
        _uav setVelocity [(_fwdDir select 0) * 6, (_fwdDir select 1) * 6, 1.8];
        if (!isNil "MDU_fnc_startDroneAI") then {
            [_uav, "SCOUT", [_deployASL, 95, 480, 0, "G_40mm_HE", "ALL"]] call MDU_fnc_startDroneAI;
        };
    };
};

// Notify shooter + any armed launch-cam teammates so their terminals/launch-cams link seamlessly!
private _notify = [_shooter];
{
    if (!isNull _x && {alive _x}) then {_notify pushBackUnique _x;};
} forEach _watchList;

{
    [_uav, _varU] remoteExecCall ["MDU_fnc_onDrone40Deployed", _x];
} forEach _notify;
