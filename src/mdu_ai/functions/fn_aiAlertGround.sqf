/*
 * Author: Maxwa
 * Lightweight throttled (every 2.4s) ground-awareness helper called by active MDU Drone AI loops:
 *   1) Self-heals ArmaFPV's delayed `setCaptive true` (FPV_isUavCaptive) on attacking drones so
 *      combat FPVs are never left purple / untargetable by enemy infantry or vehicles.
 *   2) Reveals the buzzing airborne drone to hostile AI infantry & vehicles within realistic
 *      close visual/audible range (~140-220m with clear LOS) so ground troops & gunners
 *      naturally shoot back without instant aimbot knowledge (CBA: mdu_ai_groundReveal).
 *
 * Arguments:
 * 0: Drone <OBJECT>
 * 1: Drone Side <SIDE>
 * 2: Visual/Audible Alert Range (m) <NUMBER> (default 165)
 */

params [
    ["_drone", objNull, [objNull]],
    ["_uavSide", east, [east]],
    ["_alertRange", 165, [0]]
];

if (isNull _drone || {!alive _drone}) exitWith {};
if (_drone getVariable ["mdu_trainingSafe", false] || {_drone getVariable ["mdu_jammed", false]}) exitWith {};

// 1) Self-heal ArmaFPV captive flag on active attacking drones (AL/EG command -> runs strictly where local)
if (local _drone) then {
    if (captive _drone) then {_drone setCaptive false;};
    {
        if (local _x && {captive _x}) then {_x setCaptive false;};
    } forEach (crew _drone);
};

// 2) Throttled close-range ground AI reveal (CBA toggleable; 0.00ms on non-alert ticks!)
if !(missionNamespace getVariable ["mdu_ai_groundReveal", true]) exitWith {};

private _now = diag_tickTime;
if ((_now - (_drone getVariable ["mdu_ai_lastGndAlert", -999])) < 2.4) exitWith {};
_drone setVariable ["mdu_ai_lastGndAlert", _now, false];

private _dASL = getPosASL _drone;
private _near = (ASLToAGL _dASL) nearEntities [["CAManBase", "LandVehicle"], _alertRange max 80];
if (_near isEqualTo []) exitWith {};

private _seenGrps = [];
private _alerted = 0;

{
    if (_alerted >= 8) exitWith {};
    if (!isNull _x && {alive _x} && {_x != _drone} && {!(_x isKindOf "HeadlessClient_F")}) then {
        private _g = group _x;
        if (!isNull _g && {!(_g in _seenGrps)}) then {
            _seenGrps pushBack _g;
            private _ldr = leader _g;
            if (!isNull _ldr && {alive _ldr} && {!isPlayer _ldr}) then {
                private _gSide = side _g;
                if ([_uavSide, _gSide] call BIS_fnc_sideIsEnemy) then {
                    private _dist = _dASL distance (getPosASL _x);
                    private _know = if (_dist <= 80) then {3.0} else {if (_dist <= 165) then {2.6} else {2.2}};
                    if ((_g knowsAbout _drone) < (_know - 0.1)) then {
                        private _obsObj = if (vehicle _ldr != _ldr) then {vehicle _ldr} else {_ldr};
                        private _eyeASL = if (vehicle _ldr != _ldr) then {
                            (getPosASL _obsObj) vectorAdd [0, 0, 2.2]
                        } else {
                            eyePos _ldr
                        };
                        if (
                            !terrainIntersectASL [_eyeASL, _dASL] &&
                            {([_obsObj, "VIEW", _drone] checkVisibility [_eyeASL, _dASL]) > 0.08}
                        ) then {
                            if (local _g) then {
                                [_g, _drone, _know] call MDU_fnc_revealDroneLocal;
                            } else {
                                [_g, _drone, _know] remoteExecCall ["MDU_fnc_revealDroneLocal", _g];
                            };
                            _alerted = _alerted + 1;
                        };
                    };
                };
            };
        };
    };
} forEach _near;
