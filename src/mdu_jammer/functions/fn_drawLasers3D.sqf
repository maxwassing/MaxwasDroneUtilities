/*
 * Author: Maxwa
 * High-performance client-side 3D Laser renderer (called every frame inside Draw3D).
 * Renders BOTH:
 *   - Native Arma 3 Infrared/NVG laser beams (isIR = true — ALWAYS blazing bright through NVGs/thermals!)
 *   - Optional Visible beams + glowing thermal impact dots (controlled by CBA mdu_jammer_laserVisMode:
 *     0 = IR-Only + Target Sparks, 1 = Subtle Visible + Bright IR, 2 = Full Visible 2035)
 *   - Lightweight client-only sizzling sparks & smoke wisps on drones heated by HEL Turrets or close-range Dazzlers.
 *
 * Uses a 4 Hz cached emitter list so idle cost is < 0.004 ms/frame!
 */

if (!hasInterface) exitWith {};

private _now = diag_tickTime;
if (_now - (missionNamespace getVariable ["mdu_laser_cacheT", -10]) >= 0.25) then {
    mdu_laser_cacheT = _now;
    private _active = [];
    {
        if (!isNull _x && {alive _x} && {((_x getVariable ["mdu_laser_beam", []]) param [0, false])}) then {
            _active pushBack _x;
        };
    } forEach allPlayers;
    {
        if (!isNull _x && {alive _x} && {((_x getVariable ["mdu_laser_beam", []]) param [0, false])}) then {
            _active pushBackUnique _x;
        };
    } forEach (missionNamespace getVariable ["mdu_laser_turretSources", []]);
    mdu_laser_activeEmitters = _active;
};

private _emitters = missionNamespace getVariable ["mdu_laser_activeEmitters", []];
if (_emitters isEqualTo []) exitWith {};

private _visMode = missionNamespace getVariable ["mdu_jammer_laserVisMode", 1];
private _spawnFx = (_now - (missionNamespace getVariable ["mdu_laser_lastFx", -10])) >= 0.14;
if (_spawnFx) then {mdu_laser_lastFx = _now;};

{
    private _src = _x;
    if (!isNull _src && {alive _src}) then {
        private _st = _src getVariable ["mdu_laser_beam", []];
        if (_st param [0, false]) then {
            _st params ["", ["_kind", "DAZZLER"], ["_tgt", objNull], ["_heat", 0], ["_maxLen", 300]];
            private _isHel = (_kind == "HEL");

            // Compute smooth beam origin (muzzle/hand for infantry, elevated optics/turret for vehicles/turrets)
            private _dir = [0, 1, 0];
            private _origASL = [0, 0, 0];

            if (_src isKindOf "CAManBase") then {
                private _cw = currentWeapon _src;
                _dir = if (_cw != "") then {_src weaponDirection _cw} else {getCameraViewDirection _src};
                if (_dir isEqualTo [0, 0, 0]) then {_dir = vectorDir _src;} else {_dir = vectorNormalized _dir;};
                private _rightV = vectorNormalized (_dir vectorCrossProduct [0, 0, 1]);
                // Clean muzzle position slightly right & forward of eyePos so it never obstructs 1st-person ADS!
                _origASL = (eyePos _src) vectorAdd (_dir vectorMultiply 0.52) vectorAdd (_rightV vectorMultiply 0.08) vectorAdd [0, 0, -0.09];
            } else {
                private _bb = boundingBoxReal _src;
                private _topZ = (((_bb select 1) select 2) * 0.85) max 1.65;
                _origASL = (getPosASL _src) vectorAdd [0, 0, _topZ];
                if (_tgt isEqualType objNull && {!isNull _tgt} && {alive _tgt}) then {
                    _dir = vectorNormalized (((getPosASL _tgt) vectorAdd [0, 0, 0.15]) vectorDiff _origASL);
                } else {
                    if (_tgt isEqualType [] && {count _tgt >= 3}) then {
                        _dir = vectorNormalized (_tgt vectorDiff _origASL);
                    } else {
                        _dir = vectorDir _src;
                    };
                };
            };

            // Determine beam length (stops cleanly on target drone when locked!)
            private _len = _maxLen;
            private _hitASL = [];
            if (_tgt isEqualType objNull && {!isNull _tgt} && {alive _tgt}) then {
                _hitASL = (getPosASL _tgt) vectorAdd [0, 0, 0.12];
                _len = ((_origASL distance _hitASL) + 0.3) min _maxLen;
                if (_isHel) then {
                    _dir = vectorNormalized (_hitASL vectorDiff _origASL);
                };
            };

            // 1) ALWAYS render authentic Infrared / NVG laser beam (isIR = true -> blazing bright in Night Vision!)
            private _irCol = if (_isHel) then {[2400, 1300, 480]} else {[700, 2600, 950]};
            private _irThick = if (_isHel) then {2.6} else {1.9};
            private _irDot = if (_isHel) then {2.8} else {2.0};
            drawLaser [_origASL, _dir, _irCol, _irCol, _irDot, _irThick, _len, true];

            // 2) Visible beam / thermal hot-spot according to CBA mdu_jammer_laserVisMode (0 / 1 / 2)
            if (_visMode >= 1) then {
                private _visCol = if (_isHel) then {
                    if (_visMode >= 2) then {[1800, 280, 70]} else {[480, 82, 24]}
                } else {
                    if (_visMode >= 2) then {[110, 1250, 280]} else {[42, 400, 115]}
                };
                private _visDotCol = if (_isHel) then {[2600, 980, 220]} else {[200, 1750, 420]};
                private _visThick = if (_isHel) then {
                    if (_visMode >= 2) then {2.1} else {1.20}
                } else {
                    if (_visMode >= 2) then {1.75} else {1.05}
                };
                private _visDot = if (_isHel) then {2.8 + (1.6 * _heat)} else {2.0 + (1.1 * _heat)};
                drawLaser [_origASL, _dir, _visCol, _visDotCol, _visDot, _visThick, _len, false];
            } else {
                // Mode 0 (IR-Only + Target Sparks): naked eye sees NO beam in air, only the scorching hot-spot dot on target!
                if (_heat >= 0.15 && {!(_hitASL isEqualTo [])}) then {
                    private _spotCol = if (_isHel) then {[2600, 920, 200]} else {[160, 1500, 360]};
                    drawLaser [_origASL, _dir, _spotCol, _spotCol, 2.4 + (1.4 * _heat), 0, _len, false];
                };
            };

            // 3) Live sizzling thermal sparks & grey smoke wisps directly on heated drone hull (client-local, 0 server load!)
            if (_spawnFx && {_heat >= 0.20} && {!(_hitASL isEqualTo [])}) then {
                private _hitAGL = ASLToAGL _hitASL;
                // Glowing orange-white spark burst
                drop [
                    ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 13, 2, 0],
                    "", "Billboard", 1, 0.28, _hitAGL,
                    [(random 3.2) - 1.6, (random 3.2) - 1.6, (random 2.0) - 0.5],
                    0, 1.35, 1.0, 0.05, [0.16, 0.04],
                    [[1.0, 0.85, 0.35, 1], [1.0, 0.35, 0.05, 0.85], [0.4, 0.1, 0.02, 0]],
                    [1], 0.2, 0.2, "", "", ""
                ];
                // Rising dark-grey scorch smoke wisp once past 40% thermal load
                if (_heat >= 0.40) then {
                    drop [
                        ["\A3\data_f\cl_basic", 1, 0, 1],
                        "", "Billboard", 1, 0.95, _hitAGL,
                        [(random 0.8) - 0.4, (random 0.8) - 0.4, 1.4],
                        0, 1.25, 1.0, 0.06, [0.22, 0.65],
                        [[0.22, 0.22, 0.22, 0.55], [0.35, 0.35, 0.35, 0.25], [0.45, 0.45, 0.45, 0]],
                        [0.08], 0.2, 0.2, "", "", ""
                    ];
                };
            };
        };
    };
} forEach _emitters;
