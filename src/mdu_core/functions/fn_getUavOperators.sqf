/*
 * Author: Maxwa
 * Returns all human players currently controlling OR terminal-linked to a UAV/drone
 * across Dedicated Server, Headless Clients, and Clients!
 * Checks BOTH native UAVControl (active pilot/gunner) AND getConnectedUAV / transition-synced
 * mdu_linkedUav (terminal map / PiP feed), closing Arma 3's MP UAVControl blindspot in PvP!
 *
 * Arguments:
 * 0: Drone / UAV <OBJECT>
 *
 * Return Value:
 * Array of human player objects linked to this drone <ARRAY>
 */

params [["_drone", objNull, [objNull]]];
if (isNull _drone) exitWith {[]};

private _ops = [];
private _ctrlOp = (UAVControl _drone) param [0, objNull];
if (!isNull _ctrlOp && {isPlayer _ctrlOp}) then {
    _ops pushBackUnique _ctrlOp;
};

{
    if (
        !isNull _x &&
        {alive _x} &&
        {
            ((getConnectedUAV _x) isEqualTo _drone) ||
            {(_x getVariable ["mdu_linkedUav", objNull]) isEqualTo _drone}
        }
    ) then {
        _ops pushBackUnique _x;
    };
} forEach allPlayers;

_ops
