/*
 * Author: Maxwa
 * Client-local 3D audio & lightweight particle FX for 40mm Drone40 unfolding & Pike SAL motor ignition.
 * Zero server CPU cost!
 */

if (!hasInterface) exitWith {};

params [
    ["_kind", "UNFOLD", [""]],
    ["_posASL", [0, 0, 0], [[]]]
];

private _posAGL = ASLToAGL _posASL;
if ((player distance _posAGL) > 550) exitWith {};

switch (toUpper _kind) do {
    case "PIKE_IGNITE": {
        playSound3D ["mdu_jammer\sounds\mdu_pike_ignite.wav", objNull, false, _posASL, 3.4, 1.0, 180];
        if ((player distance _posAGL) <= 320) then {
            for "_i" from 0 to 6 do {
                private _v = [((random 3.2) - 1.6), ((random 3.2) - 1.6), ((random 2.6) - 1.0)];
                drop [
                    ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 12, 8, 1],
                    "", "Billboard", 1, 1.2 + random 0.7,
                    _posAGL, _v, 0.4, 1.26, 1.0, 0.14,
                    [0.35, 1.25, 2.1],
                    [[0.96, 0.94, 0.88, 0.65], [0.85, 0.86, 0.88, 0.34], [0.78, 0.80, 0.84, 0.0]],
                    [0.12], 0.3, 0.25, "", "", objNull
                ];
            };
            // Brief bright orange rocket-motor ignition flash
            drop [
                ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 2, 32, 0],
                "", "Billboard", 1, 0.14,
                _posAGL, [0, 0, 0], 0, 1.27, 1.0, 0,
                [0.45, 0.95, 0.1],
                [[1.0, 0.82, 0.36, 0.95], [1.0, 0.48, 0.12, 0.0]],
                [1], 0, 0, "", "", objNull
            ];
        };
    };

    default {
        // Crisp 40mm Drone40 rotor-arm unfolding pop + light blue-white separation puff!
        playSound3D ["mdu_jammer\sounds\mdu_antenna_swap.wav", objNull, false, _posASL, 2.2, 1.45, 75];
        if ((player distance _posAGL) <= 220) then {
            for "_i" from 0 to 5 do {
                private _v = [((random 2.8) - 1.4), ((random 2.8) - 1.4), ((random 1.8) - 0.5)];
                drop [
                    ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 12, 8, 1],
                    "", "Billboard", 1, 0.95 + random 0.45,
                    _posAGL, _v, 0.5, 1.27, 1.0, 0.12,
                    [0.25, 0.95, 1.55],
                    [[0.84, 0.90, 0.98, 0.48], [0.80, 0.84, 0.90, 0.22], [0.76, 0.80, 0.86, 0.0]],
                    [0.10], 0.2, 0.2, "", "", objNull
                ];
            };
        };
    };
};
