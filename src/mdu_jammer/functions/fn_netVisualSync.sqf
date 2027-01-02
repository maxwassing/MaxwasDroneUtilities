/*
 * Author: Maxwa
 * Client-side visual receiver (whitelisted in CfgRemoteExec) for MDU Disposable Anti-Drone Net Tubes.
 * Spawns local CO2/pyro muzzle discharge puffs and maintains active 3D Kevlar nets for fn_drawNets3D.
 */

if (!hasInterface) exitWith {};

params [
    ["_action", "", [""]],
    ["_netId", "", [""]],
    ["_arg2", [], [[], objNull]],
    ["_arg3", [], [[]]],
    ["_arg4", 35, [0]]
];

if (_netId == "") exitWith {};
if (isNil "mdu_net_activeNets") then {mdu_net_activeNets = createHashMap;};

switch (toUpper _action) do {
    case "LAUNCH": {
        private _origASL = _arg2;
        private _v0Vec = _arg3;
        private _maxRange = _arg4;
        if (!(_origASL isEqualType []) || {count _origASL < 3} || {!(_v0Vec isEqualType [])} || {count _v0Vec < 3}) exitWith {};

        // Cull nets fired far away (>200m from local camera) for zero wasted rendering work
        private _camASL = AGLToASL (positionCameraToWorld [0, 0, 0]);
        if ((_camASL distance _origASL) > 200) exitWith {};

        private _launchDir = vectorNormalized _v0Vec;
        if (_launchDir isEqualTo [0, 0, 0]) then {_launchDir = [0, 1, 0];};

        // Short, crisp CO2 / pyrotechnic launch gas puff right out of the tube (dissipates cleanly in 0.65s!)
        private _origAGL = ASLToAGL _origASL;
        for "_i" from 1 to 6 do {
            private _spd = 1.8 + (random 3.2);
            private _vel = (_launchDir vectorMultiply _spd) vectorAdd [
                (random 1.1) - 0.55,
                (random 1.1) - 0.55,
                (random 0.9) - 0.35
            ];
            drop [
                ["\A3\data_f\cl_basic", 1, 0, 1],
                "", "Billboard", 1, 0.52 + (random 0.22),
                _origAGL vectorAdd (_launchDir vectorMultiply (0.15 * _i)),
                _vel,
                0, 1.24, 1.0, 0.14,
                [0.14, 0.42 + (random 0.25)],
                [[0.92, 0.94, 0.96, 0.48], [0.85, 0.87, 0.90, 0.18], [0.85, 0.87, 0.90, 0]],
                [0.08], 0.15, 0.15, "", "", ""
            ];
        };

        mdu_net_activeNets set [_netId, ["FLY", diag_tickTime, _origASL, _v0Vec, _maxRange, objNull, _origASL]];
    };

    case "CATCH": {
        private _drone = _arg2;
        if (!(_drone isEqualType objNull) || {isNull _drone}) exitWith {};
        private _rec = mdu_net_activeNets getOrDefault [_netId, []];
        if !(_rec isEqualTo []) then {
            _rec set [0, "CAUGHT"];
            _rec set [1, diag_tickTime];
            _rec set [5, _drone];
            mdu_net_activeNets set [_netId, _rec];
        } else {
            private _camASL = AGLToASL (positionCameraToWorld [0, 0, 0]);
            if ((_camASL distance (getPosASL _drone)) <= 200) then {
                mdu_net_activeNets set [_netId, ["CAUGHT", diag_tickTime, getPosASL _drone, [0, 1, 0], 35, _drone, getPosASL _drone]];
            };
        };
    };

    case "STOP": {
        private _stopASL = _arg2;
        private _rec = mdu_net_activeNets getOrDefault [_netId, []];
        if !(_rec isEqualTo []) then {
            _rec set [0, "STOPPED"];
            _rec set [1, diag_tickTime];
            if (_stopASL isEqualType [] && {count _stopASL >= 3}) then {
                _rec set [6, _stopASL];
            };
            mdu_net_activeNets set [_netId, _rec];
        };
    };
};
