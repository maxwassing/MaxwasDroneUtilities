/*
 * Author: Maxwa
 * High-performance client-side 3D Laser renderer (called every frame inside Draw3D).
 * Renders BOTH:
 *   - Native Arma 3 Infrared/NVG laser beams (isIR = true — ALWAYS blazing bright through NVGs/thermals!)
 *   - Crisp visible daylight/night beams (high-HDR drawLaser + razor-sharp drawLine3D core) + glowing thermal
 *     impact dots according to CBA mdu_jammer_laserVisMode:
 *       0 = IR-Only + Target Sparks (invisible in air to naked eye; blazing in NVG + scorching hot-spot on hit)
 *       1 = Visible Beam + Bright IR (Default — clearly visible in daylight/dusk/night AND blazing in NVG!)
 *       2 = High-Power Visible 2035 + Bright IR
 *   - Emitter origin is placed cleanly ABOVE turret/radar bounding boxes & forward of handheld muzzle so
 *     Arma 3's drawLaser raycast NEVER self-occludes on the radar dish, turret, or gun!
 */

if (!hasInterface) exitWith {};

private _now = diag_tickTime;
if (_now - (missionNamespace getVariable ["mdu_laser_cacheT", -10]) >= 0.10) then {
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
private _spawnFx = (_now - (missionNamespace getVariable ["mdu_laser_lastFx", -10])) >= 0.12;
if (_spawnFx) then {mdu_laser_lastFx = _now;};

{
    private _src = _x;
    if (!isNull _src && {alive _src}) then {
        private _st = _src getVariable ["mdu_laser_beam", []];
        if (_st param [0, false]) then {
            _st params ["", ["_kind", "DAZZLER"], ["_tgt", objNull], ["_heat", 0], ["_maxLen", 300]];
            private _isHel = (_kind == "HEL");

            // Compute clean emitter origin CLEAR of the weapon/radar/turret geometry (prevents drawLaser self-occlusion!)
            private _dir = [0, 1, 0];
            private _anchorASL = [0, 0, 0];
            private _beamOrigASL = [0, 0, 0];

            if (_src isKindOf "CAManBase") then {
                private _cw = currentWeapon _src;
                _dir = if (_cw != "") then {_src weaponDirection _cw} else {getCameraViewDirection _src};
                if (_dir isEqualTo [0, 0, 0]) then {
                    _dir = getCameraViewDirection _src;
                };
                if (_dir isEqualTo [0, 0, 0]) then {_dir = vectorDir _src;} else {_dir = vectorNormalized _dir;};
                private _rightV = _dir vectorCrossProduct [0, 0, 1];
                if (vectorMagnitude _rightV < 0.05) then {_rightV = [1, 0, 0];} else {_rightV = vectorNormalized _rightV;};
                // Visual muzzle anchor + clear raycast origin 0.95m forward so drawLaser never clips player hands/EW gun!
                _anchorASL   = (eyePos _src) vectorAdd (_dir vectorMultiply 0.55) vectorAdd (_rightV vectorMultiply 0.08) vectorAdd [0, 0, -0.08];
                _beamOrigASL = (eyePos _src) vectorAdd (_dir vectorMultiply 0.95) vectorAdd (_rightV vectorMultiply 0.08) vectorAdd [0, 0, -0.07];
            } else {
                private _bb = boundingBoxReal _src;
                // Place emitter cleanly ABOVE the top of the radar dish / turret mesh (+0.85m clearance!)
                private _topZ = (((_bb select 1) select 2) + 0.85) max 2.3;
                _anchorASL = (getPosASL _src) vectorAdd [0, 0, _topZ];
                if (_tgt isEqualType objNull && {!isNull _tgt} && {alive _tgt}) then {
                    _dir = vectorNormalized (((getPosASL _tgt) vectorAdd [0, 0, 0.15]) vectorDiff _anchorASL);
                } else {
                    if (_tgt isEqualType [] && {count _tgt >= 3}) then {
                        _dir = vectorNormalized (_tgt vectorDiff _anchorASL);
                    } else {
                        _dir = vectorDir _src;
                    };
                };
                // Step 0.95m outward along beam vector so drawLaser raycast never hits the turret/dish itself!
                _beamOrigASL = _anchorASL vectorAdd (_dir vectorMultiply 0.95);
            };

            // Determine exact target endpoint & beam length
            private _len = _maxLen;
            private _hitASL = [];
            private _endASL = _beamOrigASL vectorAdd (_dir vectorMultiply _maxLen);
            if (_tgt isEqualType objNull && {!isNull _tgt} && {alive _tgt}) then {
                _hitASL = (getPosASL _tgt) vectorAdd [0, 0, 0.12];
                _endASL = _hitASL;
                _dir = vectorNormalized (_hitASL vectorDiff _anchorASL);
                _beamOrigASL = _anchorASL vectorAdd (_dir vectorMultiply (if (_isHel) then {0.95} else {0.65}));
                _len = ((_beamOrigASL distance _hitASL) + 0.35) min _maxLen;
            } else {
                // If handheld dazzler has no drone lock, stop cleanly on first terrain/object hit for accurate drawLine3D
                private _surfHits = lineIntersectsSurfaces [_beamOrigASL, _endASL, _src, objNull, true, 1, "GEOM", "VIEW"];
                if !(_surfHits isEqualTo []) then {
                    _endASL = (_surfHits select 0) select 0;
                    _len = (_beamOrigASL distance _endASL) min _maxLen;
                };
            };

            // 1) ALWAYS render authentic Infrared / NVG volumetric laser beam (isIR = true -> blazing bright in NVGs!)
            private _irCol   = if (_isHel) then {[5200, 2400, 800]} else {[1100, 4800, 1600]};
            private _irThick = if (_isHel) then {7.5} else {4.5};
            private _irDot   = if (_isHel) then {1.8 + (0.9 * _heat)} else {1.1 + (0.5 * _heat)};
            drawLaser [_beamOrigASL, _dir, _irCol, _irCol, _irDot, _irThick, _len, true];

            // 2) Visible beam according to CBA mdu_jammer_laserVisMode (0 = IR-only, 1 = Visible + IR, 2 = Bright 2035)
            if (_visMode >= 1) then {
                private _visCol = if (_isHel) then {
                    if (_visMode >= 2) then {[22000, 3400, 650]} else {[12000, 1800, 320]}
                } else {
                    if (_visMode >= 2) then {[900, 18000, 3600]} else {[520, 10500, 2100]}
                };
                private _visDotCol = if (_isHel) then {[14000, 4800, 1050]} else {[950, 11000, 2400]};
                private _visThick = if (_isHel) then {
                    if (_visMode >= 2) then {8.5} else {5.5}
                } else {
                    if (_visMode >= 2) then {5.5} else {3.8}
                };
                private _visDot = if (_isHel) then {1.6 + (1.2 * _heat)} else {1.0 + (0.6 * _heat)};
                drawLaser [_beamOrigASL, _dir, _visCol, _visDotCol, _visDot, _visThick, _len, false];

                // Layered multi-width daylight/dusk/night beam (outer crimson/emerald glow + hot core — unmistakable at 500m!)
                private _aAGL = ASLToAGL _anchorASL;
                private _eAGL = ASLToAGL _endASL;
                private _glowW = if (_isHel) then {if (_visMode >= 2) then {12} else {8.5}} else {if (_visMode >= 2) then {8} else {5.5}};
                private _coreW = if (_isHel) then {if (_visMode >= 2) then {4.0} else {2.8}} else {if (_visMode >= 2) then {3.0} else {2.0}};
                private _glowCol = if (_isHel) then {
                    [1.0, 0.18 + (0.20 * _heat), 0.04, if (_visMode >= 2) then {0.65} else {0.48}]
                } else {
                    [0.10, 1.0, 0.30, if (_visMode >= 2) then {0.62} else {0.45}]
                };
                private _coreCol = if (_isHel) then {
                    [1.0, 0.84, 0.56, if (_visMode >= 2) then {0.98} else {0.88}]
                } else {
                    [0.72, 1.0, 0.82, if (_visMode >= 2) then {0.96} else {0.85}]
                };
                drawLine3D [_aAGL, _eAGL, _glowCol, _glowW];
                drawLine3D [_aAGL, _eAGL, _coreCol, _coreW];

                // Realistic Glare MOUT expanding emerald optical light-field cone (4 faint radial rays + bright lens halo!)
                if (!_isHel) then {
                    private _fDist = (_len min 95);
                    private _rV = _dir vectorCrossProduct [0, 0, 1];
                    if (vectorMagnitude _rV < 0.05) then {_rV = [1, 0, 0];} else {_rV = vectorNormalized _rV;};
                    private _uV = vectorNormalized (_rV vectorCrossProduct _dir);
                    private _spread = _fDist * 0.068; // ~4 deg visible optical glare field
                    private _fieldCol = [0.16, 1.0, 0.38, if (_visMode >= 2) then {0.26} else {0.17}];
                    private _fEndBase = _anchorASL vectorAdd (_dir vectorMultiply _fDist);
                    {
                        _x params ["_sx", "_sy"];
                        private _fe = ASLToAGL (_fEndBase vectorAdd (_rV vectorMultiply (_sx * _spread)) vectorAdd (_uV vectorMultiply (_sy * _spread)));
                        drawLine3D [_aAGL, _fe, _fieldCol, 4.5];
                    } forEach [[1, 0], [-1, 0], [0, 1], [0, -1]];
                };
            } else {
                // Mode 0 (IR-Only + Target Sparks): naked eye sees NO beam in air, only the scorching hot-spot dot on target!
                if (_heat >= 0.15 && {!(_hitASL isEqualTo [])}) then {
                    private _spotCol = if (_isHel) then {[3800, 1200, 260]} else {[240, 2400, 520]};
                    drawLaser [_beamOrigASL, _dir, _spotCol, _spotCol, 2.6 + (1.6 * _heat), 0, _len, false];
                };
            };

            // 3) Live sizzling thermal sparks & dark scorch smoke directly on heated drone hull (client-local, 0 server load!)
            if (_spawnFx && {_heat >= 0.15} && {!(_hitASL isEqualTo [])}) then {
                private _hitAGL = ASLToAGL _hitASL;
                drop [
                    ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 13, 2, 0],
                    "", "Billboard", 1, 0.30, _hitAGL,
                    [(random 3.4) - 1.7, (random 3.4) - 1.7, (random 2.2) - 0.5],
                    0, 1.35, 1.0, 0.05, [0.22, 0.05],
                    [[1.0, 0.88, 0.40, 1], [1.0, 0.38, 0.06, 0.90], [0.45, 0.12, 0.02, 0]],
                    [1], 0.2, 0.2, "", "", ""
                ];
                if (_heat >= 0.32) then {
                    drop [
                        ["\A3\data_f\cl_basic", 1, 0, 1],
                        "", "Billboard", 1, 1.05, _hitAGL,
                        [(random 0.9) - 0.45, (random 0.9) - 0.45, 1.5],
                        0, 1.25, 1.0, 0.06, [0.26, 0.75],
                        [[0.20, 0.20, 0.20, 0.62], [0.32, 0.32, 0.32, 0.30], [0.45, 0.45, 0.45, 0]],
                        [0.08], 0.2, 0.2, "", "", ""
                    ];
                };
            };
        };
    };
} forEach _emitters;
