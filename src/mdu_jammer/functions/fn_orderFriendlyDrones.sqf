/*
 * Author: Maxwa
 * Client-side dispatcher for MDU Drone Command Terminal autonomous orders
 * (single connected/nearest friendly drone OR entire friendly/hijacked swarm!).
 *
 * Arguments:
 * 0: Order ("ESCORT", "INTERCEPT_AIR", "STRIKE", "INTERCEPT_TAG", "GUARD", "HOLD_FIRE", "MANUAL") <STRING>
 * 1: Command Entire Friendly Swarm within 1500m <BOOL> (default false = connected or nearest drone)
 */

params [
    ["_order", "ESCORT", [""]],
    ["_allSwarm", false, [false]]
];

if (!hasInterface || {isNull player} || {!alive player}) exitWith {};
if !([player] call MDU_fnc_hasMduTerminal) exitWith {
    hintSilent parseText "<t color='#FF6644'>MDU Drone Command Terminal required!</t><br/><t size='0.88' color='#CCCCCC'>Equip MDU_UavTerminal_B / _O / _I from the MDU Crate.</t>";
};
if (isNil "MDU_fnc_issueDroneOrder") exitWith {
    hintSilent parseText "<t color='#FF6644'>mdu_ai.pbo is not loaded!</t><br/><t size='0.88' color='#CCCCCC'>Autonomous drone swarm commands require mdu_ai.pbo.</t>";
};

private _pSide = side group player;
private _friendlyDrones = allUnitsUAV select {
    !isNull _x &&
    {alive _x} &&
    {!(_x getVariable ["mdu_jammed", false])} &&
    {[_x] call MDU_fnc_isDrone} &&
    {(player distance _x) <= 1500} &&
    {
        private _s = side group _x;
        if (_s isEqualTo sideUnknown || {_s isEqualTo civilian}) then {
            _s = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
        };
        _s isEqualTo _pSide
    }
};

if (_friendlyDrones isEqualTo []) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText "<t color='#FFAA44' size='1.05'>MDU DRONE COMMAND</t><br/><t size='0.9' color='#CCCCCC'>No friendly drones within 1500m.</t>";
};

private _targets = if (_allSwarm) then {
    _friendlyDrones
} else {
    private _conn = getConnectedUAV player;
    if (!isNull _conn && {_conn in _friendlyDrones}) then {
        [_conn]
    } else {
        private _sorted = [_friendlyDrones, [], {player distance _x}, "ASCEND"] call BIS_fnc_sortBy;
        [_sorted select 0]
    }
};

private _ordU = toUpper _order;
private _cnt = count _targets;
private _scopeLbl = if (_allSwarm) then {format ["SWARM (%1 DRONES)", _cnt]} else {getText (configOf (_targets select 0) >> "displayName")};

// Map-click offensive STRIKE waypoint!
if (_ordU == "STRIKE") exitWith {
    // Cancel any previous pending map-click EH cleanly
    private _oldEh = missionNamespace getVariable ["mdu_cmd_mapEh", -1];
    if (_oldEh >= 0) then {
        removeMissionEventHandler ["MapSingleClick", _oldEh];
    };
    mdu_cmd_pendingTargets = _targets;
    mdu_cmd_pendingScope   = _scopeLbl;
    openMap [true, false];
    playSound "MDU_UI_Click";
    hintSilent parseText format [
        "<t color='#55EE99' size='1.06'>MDU SWARM STRIKE WAYPOINT</t><br/><t size='0.9' color='#DDDDDD'>Click anywhere on map to deploy:<br/><t color='#55DDFF'>%1</t></t><br/><t size='0.82' color='#AAAAAA'>Press M or ESC to cancel</t>",
        _scopeLbl
    ];

    mdu_cmd_mapEh = addMissionEventHandler ["MapSingleClick", {
        params ["", "_pos"];
        private _eh = missionNamespace getVariable ["mdu_cmd_mapEh", -1];
        if (_eh >= 0) then {
            removeMissionEventHandler ["MapSingleClick", _eh];
            mdu_cmd_mapEh = -1;
        };
        private _tgts = missionNamespace getVariable ["mdu_cmd_pendingTargets", []];
        private _lbl  = missionNamespace getVariable ["mdu_cmd_pendingScope", "Drone"];
        private _asl  = [_pos select 0, _pos select 1, getTerrainHeightASL _pos];
        if !(_tgts isEqualTo []) then {
            [_tgts, "STRIKE", player, _asl] call MDU_fnc_issueDroneOrder;
            playSound "MDU_UI_Click";
            hintSilent parseText format [
                "<t color='#55EE99' size='1.06'>STRIKE ORDER TRANSMITTED</t><br/><t size='0.9' color='#DDDDDD'>%1 deployed to Grid %2!</t>",
                _lbl, mapGridPosition _pos
            ];
        };
        openMap [false, false];
    }];
};

// Direct intercept of active LPDA-tagged enemy drone, helicopter, or jammer!
if (_ordU == "INTERCEPT_TAG") exitWith {
    private _lp = missionNamespace getVariable ["mdu_det_lastPing", []];
    private _tagObj = _lp param [0, objNull];
    private _tagExp = _lp param [1, 0];
    if (isNull _tagObj || {!alive _tagObj} || {diag_tickTime >= _tagExp}) exitWith {
        playSound "MDU_UI_Click";
        hintSilent parseText "<t color='#FFAA44' size='1.05'>NO ACTIVE LPDA TAG</t><br/><t size='0.9' color='#CCCCCC'>Scan an enemy drone, heli, or jammer with the LPDA Scanner first!</t>";
    };
    [_targets, "INTERCEPT_TAG", player, _tagObj] call MDU_fnc_issueDroneOrder;
    playSound "MDU_UI_Click";
    hintSilent parseText format [
        "<t color='#55DDFF' size='1.06'>INTERCEPT ORDER SENT</t><br/><t size='0.9' color='#DDDDDD'>%1 vectoring onto tagged %2!</t>",
        _scopeLbl, getText (configOf _tagObj >> "displayName")
    ];
};

// Immediate orders: ESCORT, INTERCEPT_AIR, GUARD, HOLD_FIRE, MANUAL
[_targets, _ordU, player, objNull] call MDU_fnc_issueDroneOrder;
playSound "MDU_UI_Click";

private _desc = switch (_ordU) do {
    case "ESCORT":        {"Following your squad (role-autonomous: Scout -> AR Uplink, Gun/FPV -> Defend)"};
    case "INTERCEPT_AIR": {"Air-Defense CAP escort above your squad (hunting enemy drones and helis!)"};
    case "GUARD":         {"Holding and patrolling current area"};
    case "HOLD_FIRE":     {"Toggled HOLD FIRE / WEAPONS FREE"};
    case "MANUAL":        {"Autonomous AI paused — ready for manual UAV Terminal flight"};
    default               {_ordU};
};

hintSilent parseText format [
    "<t color='#55EE99' size='1.06'>MDU DRONE COMMAND: %1</t><br/><t size='0.9' color='#55DDFF'>%2</t><br/><t size='0.86' color='#CCCCCC'>%3</t>",
    _ordU, _scopeLbl, _desc
];
