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

        // Dramatic billowing 3-4m blue-white pyrotechnic discharge cloud (matching real handheld net-gun!)
        // Starts 0.65m forward of muzzle so it looks awesome without blinding the shooter's camera.
        private _origAGL = ASLToAGL (_origASL vectorAdd (_launchDir vectorMultiply 0.65));
        for "_i" from 1 to 14 do {
            private _fwdSpd = 2.6 + (random 5.4);
            private _spread = if (_i <= 6) then {1.8} else {3.0};
            private _vel = (_launchDir vectorMultiply _fwdSpd) vectorAdd [
                (random (2 * _spread)) - _spread,
                (random (2 * _spread)) - _spread,
                (random 1.8) - 0.55
            ];
            drop [
                ["\A3\data_f\cl_basic", 1, 0, 1],
                "", "Billboard", 1, 1.55 + (random 0.95),
                _origAGL vectorAdd (_launchDir vectorMultiply (0.14 * _i)),
                _vel,
                (random 2.0) - 1.0, 1.24, 1.0, 0.35,
                [0.24, 1.15 + (random 0.75), 1.85 + (random 0.85)],
                [[0.80, 0.88, 0.98, 0.68], [0.85, 0.91, 0.98, 0.36], [0.90, 0.94, 0.99, 0.12], [0.92, 0.95, 0.99, 0]],
                [0.08], 0.25, 0.25, "", "", ""
            ];
        };
        // Crisp 2-spark pyro muzzle flash burst right at tube lip
        for "_s" from 1 to 3 do {
            drop [
                ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 13, 2, 0],
                "", "Billboard", 1, 0.14,
                _origAGL,
                (_launchDir vectorMultiply (5.5 + (random 3.5))) vectorAdd [(random 1.6) - 0.8, (random 1.6) - 0.8, (random 1.0) - 0.3],
                0, 1.28, 1.0, 0.05, [0.18, 0.04],
                [[1.0, 0.85, 0.42, 0.95], [1.0, 0.45, 0.10, 0]],
                [1], 0.1, 0.1, "", "", ""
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
