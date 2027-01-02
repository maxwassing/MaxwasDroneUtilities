/*
 * Author: Maxwa
 * Client-side dispatcher for MDU Drone Command Terminal autonomous orders
 * (single connected/nearest friendly drone OR entire friendly/hijacked swarm!).
 *
 * Arguments:
 * 0: Order ("ESCORT", "INTERCEPT_AIR", "STRIKE", "STRIKE_HARD", "STRIKE_CAM", "INTERCEPT_TAG", "GUARD", "HOLD_FIRE", "MANUAL", "SET_MASK") <STRING>
 * 1: Command Entire Friendly Swarm within 1500m <BOOL> (default false = connected or nearest drone)
 * 2: Optional Extra Parameter (ASL Pos for STRIKE_CAM, 5-bool array for SET_MASK) <ANY>
 */

params [
    ["_order", "ESCORT", [""]],
    ["_allSwarm", false, [false]],
    ["_extraParam", objNull]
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
    private _maxCmdR = if (_x isKindOf "Plane" || {(_x isKindOf "Helicopter") && {(sizeOf (typeOf _x)) >= 8}}) then {6000} else {1500};
    !isNull _x &&
    {alive _x} &&
    {!(_x getVariable ["mdu_jammed", false])} &&
    {[_x] call MDU_fnc_isDrone} &&
    {(player distance _x) <= _maxCmdR} &&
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
    hintSilent parseText "<t color='#FFAA44' size='1.05'>MDU DRONE COMMAND</t><br/><t size='0.9' color='#CCCCCC'>No friendly drones in datalink range (1500m tactical / 6km SATCOM).</t>";
};

private _conn = getConnectedUAV player;
private _selD = missionNamespace getVariable ["mdu_cmd_selectedDrone", objNull];
private _targets = if (_allSwarm) then {
    _friendlyDrones
} else {
    if (!isNull _selD && {_selD in _friendlyDrones}) then {
        [_selD]
    } else {
        if (!isNull _conn && {_conn in _friendlyDrones}) then {
            [_conn]
        } else {
            private _sorted = [_friendlyDrones, [], {player distance _x}, "ASCEND"] call BIS_fnc_sortBy;
            [_sorted select 0]
        }
    }
};

private _ordU = toUpper _order;

// Live 5-Category Target Filter update (silent quick click from Swarm Command Panel!)
if (_ordU == "SET_MASK") exitWith {
    if (_extraParam isEqualType [] && {count _extraParam >= 5}) then {
        [_targets, "SET_MASK", player, _extraParam] call MDU_fnc_issueDroneOrder;
        playSound "MDU_UI_Click";
    };
};

// Scout Camera Crosshair Hard Strike: sends swarm directly to crosshair while keeping piloted Scout UAV overhead!
if (_ordU == "STRIKE_CAM") exitWith {
    private _strikeTgts = if (!isNull _conn && {count _targets > 1}) then {
        _targets select {_x isNotEqualTo _conn}
    } else {
        _targets
    };
    private _asl = if (_extraParam isEqualType [] && {count _extraParam >= 2}) then {
        if (count _extraParam >= 3) then {_extraParam} else {[_extraParam select 0, _extraParam select 1, getTerrainHeightASL _extraParam]}
    } else {
        private _sw = screenToWorld [0.5, 0.5];
        [_sw select 0, _sw select 1, getTerrainHeightASL _sw]
    };
    private _lbl = if (count _strikeTgts > 1) then {format ["SWARM (%1 DRONES)", count _strikeTgts]} else {getText (configOf (_strikeTgts select 0) >> "displayName")};
    [_strikeTgts, "STRIKE_HARD", player, _asl] call MDU_fnc_issueDroneOrder;
    playSound "MDU_UI_Click";
    hintSilent parseText format [
        "<t color='#FF8844' size='1.06'>SCOUT CAM HARD STRIKE SENT</t><br/><t size='0.9' color='#DDDDDD'>%1 flying straight to Grid %2!</t><br/><t size='0.82' color='#BBBBBB'>Sweeps matching targets on arrival; hovers on station if empty.</t>",
        _lbl, mapGridPosition (ASLToAGL _asl)
    ];
};

private _cnt = count _targets;
private _scopeLbl = if (_allSwarm) then {format ["SWARM (%1 DRONES)", _cnt]} else {getText (configOf (_targets select 0) >> "displayName")};

// Map-click offensive STRIKE / STRIKE_HARD waypoint!
if (_ordU in ["STRIKE", "STRIKE_HARD"]) exitWith {
    private _oldEh = missionNamespace getVariable ["mdu_cmd_mapEh", -1];
    if (_oldEh >= 0) then {
        removeMissionEventHandler ["MapSingleClick", _oldEh];
    };
    mdu_cmd_pendingTargets = _targets;
    mdu_cmd_pendingScope   = _scopeLbl;
    mdu_cmd_pendingOrdMode = _ordU;
    openMap [true, false];
    playSound "MDU_UI_Click";
    hintSilent parseText format [
        "<t color='#55EE99' size='1.06'>MDU %1 WAYPOINT</t><br/><t size='0.9' color='#DDDDDD'>Click anywhere on map to deploy:<br/><t color='#55DDFF'>%2</t></t><br/><t size='0.82' color='#AAAAAA'>%3 | M or ESC to cancel</t>",
        if (_ordU == "STRIKE_HARD") then {"HARD STRIKE"} else {"SWARM STRIKE"},
        _scopeLbl,
        if (_ordU == "STRIKE_HARD") then {"Flies straight there first & hovers if empty"} else {"Patrols & strikes target area"}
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
        private _mode = missionNamespace getVariable ["mdu_cmd_pendingOrdMode", "STRIKE_HARD"];
        private _asl  = [_pos select 0, _pos select 1, getTerrainHeightASL _pos];
        if !(_tgts isEqualTo []) then {
            [_tgts, _mode, player, _asl] call MDU_fnc_issueDroneOrder;
            playSound "MDU_UI_Click";
            hintSilent parseText format [
                "<t color='#55EE99' size='1.06'>%1 TRANSMITTED</t><br/><t size='0.9' color='#DDDDDD'>%2 deployed to Grid %3!</t>",
                if (_mode == "STRIKE_HARD") then {"HARD STRIKE ORDER"} else {"STRIKE ORDER"},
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
