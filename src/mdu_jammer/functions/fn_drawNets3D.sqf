/*
 * Author: Maxwa
 * High-performance per-frame 3D Kevlar Net renderer (called inside Draw3D).
 * Zero overhead (1-line exit) when no nets are in flight!
 *
 * Uses exact closed-form real Earth gravity (g = 9.81 m/s^2) + Kevlar air drag so the net:
 *   - Expands smoothly from 0.5m -> 3.5m width with golden perimeter ropes & 4 weighted corners.
 *   - Orients dynamically perpendicular to its LIVE velocity vector (tilts cleanly horizontal
 *     like a falling weighted net as it arcs over apex and drops toward the ground — NEVER floats!).
 *   - Wraps visibly around captured drones ("CAUGHT") as they tumble down.
 *   - Drapes flat on the ground/wall surface ("STOPPED") upon real physical impact.
 */

if (!hasInterface) exitWith {};
private _nets = missionNamespace getVariable ["mdu_net_activeNets", nil];
if (isNil "_nets" || {count _nets == 0}) exitWith {};

private _now = diag_tickTime;
private _toDel = [];
private _gridSteps = [-1, -0.5, 0, 0.5, 1];
private _kx = 0.68;
private _kz = 0.85;
private _vt = -(9.81 / _kz);

{
    private _id = _x;
    _y params ["_state", "_t0", "_origASL", "_v0Vec", "_maxRange", "_drone", "_stopASL"];
    private _dt = (_now - _t0) max 0;

    switch (_state) do {
        case "FLY": {
            if (_dt > 4.2) then {
                _toDel pushBack _id;
            } else {
                private _vx0 = _v0Vec select 0;
                private _vy0 = _v0Vec select 1;
                private _vz0 = _v0Vec select 2;

                private _ex = exp (-_kx * _dt);
                private _ez = exp (-_kz * _dt);
                private _dx = (_vx0 / _kx) * (1 - _ex);
                private _dy = (_vy0 / _kx) * (1 - _ex);
                private _dz = (_vt * _dt) + (((_vz0 - _vt) / _kz) * (1 - _ez));
                private _posASL = [(_origASL select 0) + _dx, (_origASL select 1) + _dy, (_origASL select 2) + _dz];

                // Stop locally if terrain touched before remote STOP packet arrives
                private _terrZ = getTerrainHeightASL _posASL;
                if ((_posASL select 2) <= (_terrZ + 0.12)) then {
                    _posASL set [2, _terrZ + 0.12];
                    _y set [0, "STOPPED"];
                    _y set [1, _now];
                    _y set [6, _posASL];
                } else {
                    // Live instantaneous velocity vector -> net naturally tilts flat as it falls!
                    private _vel = [_vx0 * _ex, _vy0 * _ex, _vt + ((_vz0 - _vt) * _ez)];
                    private _dir = vectorNormalized _vel;
                    if (_dir isEqualTo [0, 0, 0]) then {_dir = [0, 0, -1];};

                    // Stable orthonormal basis even when falling nearly straight down (_dir ~ [0,0,-1])
                    private _refUp = if ((abs (_dir select 2)) > 0.94) then {
                        private _h = vectorNormalized [_vx0, _vy0, 0];
                        if (_h isEqualTo [0, 0, 0]) then {[0, 1, 0]} else {_h}
                    } else {
                        [0, 0, 1]
                    };
                    private _right = vectorNormalized (_dir vectorCrossProduct _refUp);
                    private _up = vectorNormalized (_right vectorCrossProduct _dir);

                    // Smooth expansion to 3.5m wide, then slight contraction as net falls loosely past apex
                    private _expand = (_dt / 0.40) min 1;
                    private _slack = if (_dt > 1.3) then {(1 - ((_dt - 1.3) * 0.12)) max 0.72} else {1.0};
                    private _r = (0.25 + (1.50 * _expand)) * _slack + (0.04 * sin (_dt * 220));
                    private _alpha = if (_dt > 3.0) then {(1 - ((_dt - 3.0) / 1.2)) max 0} else {0.94};

                    // Build 5x5 bowed Kevlar grid (4 corner lead weights pull slightly ahead along live velocity!)
                    private _pts = [];
                    {
                        private _v = _x;
                        private _row = [];
                        {
                            private _u = _x;
                            private _bow = _r * (0.26 * ((_u * _u) + (_v * _v)) - 0.20);
                            private _pASL = _posASL
                                vectorAdd (_right vectorMultiply (_u * _r))
                                vectorAdd (_up vectorMultiply (_v * _r))
                                vectorAdd (_dir vectorMultiply _bow);
                            _row pushBack (ASLToAGL _pASL);
                        } forEach _gridSteps;
                        _pts pushBack _row;
                    } forEach _gridSteps;

                    private _rimCol  = [0.96, 0.78, 0.22, _alpha];
                    private _meshCol = [0.88, 0.90, 0.84, _alpha * 0.84];
                    private _wtCol   = [1.00, 0.56, 0.12, _alpha];

                    for "_i" from 0 to 4 do {
                        private _isEdge = (_i == 0 || {_i == 4});
                        private _col = if (_isEdge) then {_rimCol} else {_meshCol};
                        private _w = if (_isEdge) then {3.4} else {1.8};
                        for "_j" from 0 to 3 do {
                            drawLine3D [(_pts select _i) select _j, (_pts select _i) select (_j + 1), _col, _w];
                            drawLine3D [(_pts select _j) select _i, (_pts select (_j + 1)) select _i, _col, _w];
                        };
                    };

                    // 4 prominent weighted lead-ball tips at the leading corners
                    private _wtOff = _dir vectorMultiply 0.16;
                    {
                        _x params ["_ri", "_ci"];
                        private _cp = (_pts select _ri) select _ci;
                        drawLine3D [_cp, _cp vectorAdd _wtOff, _wtCol, 6.5];
                    } forEach [[0, 0], [0, 4], [4, 0], [4, 4]];
                };
            };
        };

        case "CAUGHT": {
            if (_dt > 3.8 || {isNull _drone}) then {
                _toDel pushBack _id;
            } else {
                private _alpha = if (_dt > 2.5) then {(1 - ((_dt - 2.5) / 1.3)) max 0} else {0.95};
                private _cAGL = _drone modelToWorldVisual [0, 0, 0.05];
                private _rad = (0.88 - (_dt * 0.30)) max 0.48;
                private _spin = _dt * 195;

                private _rimCol  = [0.96, 0.78, 0.22, _alpha];
                private _meshCol = [0.88, 0.90, 0.84, _alpha * 0.85];

                private _ring1 = [];
                private _ring2 = [];
                for "_k" from 0 to 5 do {
                    private _a = _spin + (_k * 60);
                    _ring1 pushBack (_cAGL vectorAdd [(sin _a) * _rad, (cos _a) * _rad, 0.22 * (sin (_a * 2))]);
                    _ring2 pushBack (_cAGL vectorAdd [(cos _a) * (_rad * 0.72), 0.15 * (sin _a), (sin _a) * _rad]);
                };
                for "_k" from 0 to 5 do {
                    private _nxt = (_k + 1) mod 6;
                    drawLine3D [_ring1 select _k, _ring1 select _nxt, _rimCol, 3.0];
                    drawLine3D [_ring2 select _k, _ring2 select _nxt, _meshCol, 2.0];
                    drawLine3D [_ring1 select _k, _ring2 select _nxt, _meshCol, 1.6];
                };

                // Trailing bright-orange drogue stabilization tail as the entangled drone tumbles down
                private _tailTop = _cAGL vectorAdd [0.16 * sin _spin, 0.16 * cos _spin, 0.78 + (0.16 * sin (_dt * 140))];
                drawLine3D [_cAGL, _tailTop, [1.00, 0.45, 0.08, _alpha * 0.92], 4.2];
            };
        };

        case "STOPPED": {
            if (_dt > 1.5) then {
                _toDel pushBack _id;
            } else {
                private _alpha = (1 - (_dt / 1.5)) max 0;
                private _cAGL = ASLToAGL _stopASL;
                private _r = 1.30 * (1 - (0.20 * _dt));
                private _col = [0.92, 0.76, 0.24, _alpha * 0.82];
                private _p0 = _cAGL vectorAdd [-_r, -_r, 0.06];
                private _p1 = _cAGL vectorAdd [ _r, -_r, 0.06];
                private _p2 = _cAGL vectorAdd [ _r,  _r, 0.06];
                private _p3 = _cAGL vectorAdd [-_r,  _r, 0.06];
                drawLine3D [_p0, _p1, _col, 2.6];
                drawLine3D [_p1, _p2, _col, 2.6];
                drawLine3D [_p2, _p3, _col, 2.6];
                drawLine3D [_p3, _p0, _col, 2.6];
                drawLine3D [_p0, _p2, [0.85, 0.87, 0.82, _alpha * 0.65], 1.6];
                drawLine3D [_p1, _p3, [0.85, 0.87, 0.82, _alpha * 0.65], 1.6];
            };
        };

        default {
            _toDel pushBack _id;
        };
    };
} forEach _nets;

{mdu_net_activeNets deleteAt _x;} forEach _toDel;
