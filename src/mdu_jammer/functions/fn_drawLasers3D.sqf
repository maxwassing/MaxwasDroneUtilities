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
private _dazGreen = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
private _spawnFx = (_now - (missionNamespace getVariable ["mdu_laser_lastFx", -10])) >= 0.12;
if (_spawnFx) then {mdu_laser_lastFx = _now;};

{
    private _src = _x;
    if (!isNull _src && {alive _src}) then {
        private _st = _src getVariable ["mdu_laser_beam", []];
        if (_st param [0, false]) then {
            _st params ["", ["_kind", "DAZZLER"], ["_tgt", objNull], ["_heat", 0], ["_maxLen", 300]];
            private _isHel = (_kind == "HEL");

            // Compute clean emitter origin aligned accurately to barrel tip (handheld) or above turret dish (HEL)
            private _dir = [0, 1, 0];
            private _anchorASL = [0, 0, 0];
            private _beamOrigASL = [0, 0, 0];
            private _camASL = AGLToASL (positionCameraToWorld [0, 0, 0]);
            private _isLocalFirstPerson = (_src == player) && {cameraView in ["INTERNAL", "GUNNER"]} && {(_camASL distance (eyePos _src)) < 0.45};
            private _skipSrc = false;

            if (_src isKindOf "CAManBase") then {
                if (weaponLowered _src) then {
                    _skipSrc = true;
                } else {
                    private _cw = currentWeapon _src;
                    _dir = if (_cw != "") then {_src weaponDirection _cw} else {getCameraViewDirection _src};
                    if (_dir isEqualTo [0, 0, 0]) then {
                        _dir = getCameraViewDirection _src;
                    };
                    if (_dir isEqualTo [0, 0, 0]) then {_dir = vectorDir _src;} else {_dir = vectorNormalized _dir;};
                    private _rightV = _dir vectorCrossProduct [0, 0, 1];
                    if (vectorMagnitude _rightV < 0.05) then {_rightV = [1, 0, 0];} else {_rightV = vectorNormalized _rightV;};
                    private _upV = vectorNormalized (_rightV vectorCrossProduct _dir);

                    if (_isLocalFirstPerson) then {
                        // Calibrated directly to the MDU_EW_Gun cylindrical antenna tip (left of LCD screen) in 1st-person!
                        if (cameraView == "GUNNER") then {
                            _anchorASL = _camASL vectorAdd (_dir vectorMultiply 0.58) vectorAdd (_rightV vectorMultiply -0.024) vectorAdd (_upV vectorMultiply -0.048);
                        } else {
                            _anchorASL = _camASL vectorAdd (_dir vectorMultiply 0.56) vectorAdd (_rightV vectorMultiply -0.022) vectorAdd (_upV vectorMultiply -0.095);
                        };
                    } else {
                        // 3rd-person & remote observers: track animated RightHand bone straight out to cylindrical antenna tip!
                        private _handSel = _src selectionPosition "RightHand";
                        if !(_handSel isEqualTo [0, 0, 0]) then {
                            _anchorASL = (AGLToASL (_src modelToWorldVisual _handSel))
                                vectorAdd (_dir vectorMultiply 0.56)
                                vectorAdd (_rightV vectorMultiply -0.025)
                                vectorAdd (_upV vectorMultiply 0.030);
                        } else {
                            _anchorASL = (eyePos _src) vectorAdd (_dir vectorMultiply 0.62) vectorAdd (_rightV vectorMultiply 0.03) vectorAdd (_upV vectorMultiply -0.10);
                        };
                    };
                    // NVG/IR raycast origin slightly clear of player geometry
                    _beamOrigASL = _anchorASL vectorAdd (_dir vectorMultiply 0.25);
                };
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

            if (!_skipSrc) then {
                // Determine exact target endpoint & beam length
                private _len = _maxLen;
                private _hitASL = [];
                private _endASL = _beamOrigASL vectorAdd (_dir vectorMultiply _maxLen);
                if (_isHel && {_tgt isEqualType objNull} && {!isNull _tgt} && {alive _tgt}) then {
                    // Automated HEL Turret servo gimbal tracks straight onto the target hull
                    _hitASL = (getPosASL _tgt) vectorAdd [0, 0, 0.12];
                    _endASL = _hitASL;
                    _dir = vectorNormalized (_hitASL vectorDiff _anchorASL);
                    _beamOrigASL = _anchorASL vectorAdd (_dir vectorMultiply 0.95);
                    _len = ((_beamOrigASL distance _hitASL) + 0.35) min _maxLen;
                } else {
                    // Handheld diverging optical lens ALWAYS shines straight where the barrel points (no sideways snap kink!)
                    private _surfHits = lineIntersectsSurfaces [_beamOrigASL, _endASL, _src, objNull, true, 1, "GEOM", "VIEW"];
                    if !(_surfHits isEqualTo []) then {
                        _endASL = (_surfHits select 0) select 0;
                        _len = (_beamOrigASL distance _endASL) min _maxLen;
                    };
                    if (_tgt isEqualType objNull && {!isNull _tgt} && {alive _tgt}) then {
                        _hitASL = (getPosASL _tgt) vectorAdd [0, 0, 0.12];
                        private _tDist = _anchorASL distance _hitASL;
                        if (_tDist < _len) then {
                            _len = _tDist;
                            _endASL = _anchorASL vectorAdd (_dir vectorMultiply _len);
                        };
                    };
                };

                // 1) ALWAYS render authentic Infrared / NVG beam (isIR = true -> visible through NVGs/thermals!)
                private _irCol   = if (_isHel) then {[1400, 900, 4800]} else {if (_dazGreen) then {[500, 2600, 720]} else {[900, 620, 3400]}};
                private _irThick = if (_isHel) then {3.4} else {1.35};
                private _irDot   = if (_isHel) then {0.65 + (0.45 * _heat)} else {0.28 + (0.18 * _heat)};
                if (_len > 0.6) then {
                    drawLaser [_beamOrigASL, _dir, _irCol, _irCol, _irDot, _irThick, _len, true];
                };

                // 2) Visible optics according to CBA mdu_jammer_laserVisMode (0 = IR-only, 1 = Visible + IR, 2 = Bright 2035)
                //    - HEL Turret (_isHel): razor-sharp 450nm high-energy blue-violet beam (drawLaser + multi-width core)
                //    - Handheld Dazzler (!_isHel): smooth Gaussian volumetric diverging optical lens cone (GLARE MOUT style)
                //      starting right at the cylindrical nozzle tip (ZERO floating pink blob, ZERO dotted wireframe!)
                if (_visMode >= 1) then {
                    if (_isHel) then {
                        private _visCol = if (_visMode >= 2) then {[2800, 280, 15500]} else {[1650, 160, 9800]};
                        private _visDotCol = [4600, 1800, 18000];
                        private _visThick = if (_visMode >= 2) then {3.6} else {2.5};
                        private _visDot = 0.55 + (0.50 * _heat);
                        drawLaser [_beamOrigASL, _dir, _visCol, _visDotCol, _visDot, _visThick, _len, false];

                        private _aAGL = ASLToAGL _anchorASL;
                        private _eAGL = ASLToAGL _endASL;
                        private _glowW = if (_visMode >= 2) then {7.5} else {5.5};
                        private _coreW = if (_visMode >= 2) then {2.6} else {1.9};
                        private _glowCol = [0.32, 0.14 + (0.10 * _heat), 1.0, if (_visMode >= 2) then {0.70} else {0.52}];
                        private _coreCol = [0.82, 0.78, 1.0, if (_visMode >= 2) then {0.98} else {0.90}];
                        drawLine3D [_aAGL, _eAGL, _glowCol, _glowW];
                        drawLine3D [_aAGL, _eAGL, _coreCol, _coreW];
                    } else {
                        // Smooth volumetric diverging optical lens flood cone using Gaussian scatter discs (mdu_dazzler_glow_ca.paa)
                        private _glowTex = "\mdu_jammer\data\mdu_dazzler_glow_ca.paa";
                        private _fDist = (_len min 75) max 0.3;
                        private _bR = if (_dazGreen) then {0.16} else {0.42};
                        private _bG = if (_dazGreen) then {1.00} else {0.32};
                        private _bB = if (_dazGreen) then {0.46} else {1.00};
                        private _aBoost = if (_visMode >= 2) then {1.35} else {1.0};

                        // Soft optical lens aperture glow right inside the nozzle mouth
                        private _apCamD = (_camASL distance _anchorASL) max 0.35;
                        private _apSz = ((0.068 / _apCamD) * 26.0) min 2.1 max 0.55;
                        drawIcon3D [_glowTex, [(_bR + 0.35) min 1, (_bG + 0.35) min 1, (_bB + 0.35) min 1, (0.42 * _aBoost) min 0.62], ASLToAGL _anchorASL, _apSz, _apSz, 0, "", 0];

                        // View-angle compensation: looking down the barrel stacks slices (keep soft!); viewing from side in 3P boosts per-slice opacity!
                        private _camToMid = (_anchorASL vectorAdd (_dir vectorMultiply ((_fDist * 0.25) min 8))) vectorDiff _camASL;
                        private _viewDot = if ((vectorMagnitude _camToMid) > 0.1) then {abs (_dir vectorDotProduct (vectorNormalized _camToMid))} else {1};
                        private _sideBoost = 1.0 + (2.1 * ((1 - _viewDot) max 0));

                        // 16 smoothly overlapping Gaussian atmospheric scatter slices along the ~3.9-deg diverging optical beam
                        private _slices = [0.22, 0.55, 1.0, 1.6, 2.4, 3.5, 4.9, 6.6, 8.8, 11.5, 15.0, 19.5, 25.0, 32.0, 42.0, 56.0];
                        {
                            private _sd = _x;
                            if (_sd <= _fDist) then {
                                private _ptASL = _anchorASL vectorAdd (_dir vectorMultiply _sd);
                                private _cDist = (_camASL distance _ptASL) max 0.45;
                                private _rWorld = 0.045 + (_sd * 0.068);
                                private _sz = ((_rWorld / _cDist) * 26.0) min 6.8 max 0.45;
                                // Inverse-distance atmospheric haze falloff (subtle & translucent in 1P, clearly visible cone in 3P!)
                                private _baseAl = (0.125 * _sideBoost) / (1 + (_sd * 0.052));
                                private _al = (_baseAl * _aBoost) min (if (_viewDot > 0.85) then {0.20} else {0.42});
                                drawIcon3D [_glowTex, [_bR, _bG, _bB, _al], ASLToAGL _ptASL, _sz, _sz, 0, "", 0];
                            };
                        } forEach _slices;

                        // Soft optical target glare bloom where the diverging beam hits a drone or close surface
                        if !(_hitASL isEqualTo []) then {
                            private _hDist = (_camASL distance _hitASL) max 1.0;
                            private _hSz = ((0.95 / _hDist) * 26.0) min 3.2 max 0.85;
                            drawIcon3D [
                                _glowTex,
                                [(_bR + 0.38) min 1, (_bG + 0.38) min 1, (_bB + 0.38) min 1, (0.58 + (0.28 * _heat)) min 0.92],
                                ASLToAGL _hitASL,
                                _hSz, _hSz, 0, "", 0
                            ];
                        };
                    };
                } else {
                    // Mode 0 (IR-Only + Target Sparks): naked eye sees NO beam in air, only the scorching plasma hot-spot on target!
                    if (_heat >= 0.15 && {!(_hitASL isEqualTo [])}) then {
                        private _spotCol = if (_isHel) then {[2200, 900, 6200]} else {if (_dazGreen) then {[180, 2200, 420]} else {[1600, 750, 4800]}};
                        drawLaser [_beamOrigASL, _dir, _spotCol, _spotCol, 0.9 + (0.7 * _heat), 0, _len, false];
                    };
                };

                // 3) Live sizzling ionization-to-orange thermal sparks & scorch smoke directly on heated drone hull (client-local!)
                if (_spawnFx && {_heat >= (if (_isHel) then {0.15} else {0.28})} && {!(_hitASL isEqualTo [])}) then {
                    private _hitAGL = ASLToAGL _hitASL;
                    drop [
                        ["\A3\data_f\ParticleEffects\Universal\Universal", 16, 13, 2, 0],
                        "", "Billboard", 1, 0.30, _hitAGL,
                        [(random 3.4) - 1.7, (random 3.4) - 1.7, (random 2.2) - 0.5],
                        0, 1.35, 1.0, 0.05, [0.22, 0.05],
                        [[0.78, 0.84, 1.0, 1], [1.0, 0.55, 0.14, 0.92], [0.45, 0.14, 0.04, 0]],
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
    };
} forEach _emitters;
