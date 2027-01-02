/*
 * Author: Maxwa
 * High-performance per-frame 3D Kevlar Net renderer (called inside Draw3D).
 * Zero overhead (1-line exit) when no nets are in flight!
 * Renders:
 *   - "FLY"     : Weighted 4x4 bowed Kevlar net expanding smoothly from 0.5m -> 3.5m width
 *                 with high-vis golden-amber perimeter ropes & 4 leading corner lead weights.
 *   - "CAUGHT"  : Tangled Kevlar shroud wrapping tightly around the captured drone as it tumbles!
 *   - "STOPPED" : Brief soft collapse/fade on ground/wall impact.
 */

if (!hasInterface) exitWith {};
private _nets = missionNamespace getVariable ["mdu_net_activeNets", nil];
if (isNil "_nets" || {count _nets == 0}) exitWith {};

private _now = diag_tickTime;
private _toDel = [];
private _gridSteps = [-1, -0.5, 0, 0.5, 1];

{
    private _id = _x;
    _y params ["_state", "_t0", "_origASL", "_dir", "_maxRange", "_drone", "_stopASL"];
    private _dt = (_now - _t0) max 0;

    switch (_state) do {
        case "FLY": {
            if (_dt > 2.2) then {
                _toDel pushBack _id;
            } else {
                private _distTrav = ((34.0 / 0.48) * (1 - exp (-0.48 * _dt))) min _maxRange;
                private _posASL = (_origASL vectorAdd (_dir vectorMultiply _distTrav)) vectorAdd [0, 0, -0.5 * 3.8 * _dt * _dt];
                private _r = 0.25 + (1.50 * ((_dt / 0.42) min 1)) + (0.06 * sin (_dt * 260));
                private _alpha = if (_dt > 1.55) then {(1 - ((_dt - 1.55) / 0.65)) max 0} else {0.94};

                private _right = _dir vectorCrossProduct [0, 0, 1];
                if (vectorMagnitude _right < 0.05) then {_right = [1, 0, 0];} else {_right = vectorNormalized _right;};
                private _up = vectorNormalized (_right vectorCrossProduct _dir);

                // Build 5x5 bowed Kevlar grid (4 weighted corners pull forward, net center billows back!)
                private _pts = [];
                {
                    private _v = _x;
                    private _row = [];
                    {
                        private _u = _x;
                        private _bow = _r * (0.28 * ((_u * _u) + (_v * _v)) - 0.22);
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

                // Draw horizontal & vertical curved mesh strands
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

                // Draw tangled Kevlar net cage wrapping tightly around the tumbling drone!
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
            };
        };

        case "STOPPED": {
            if (_dt > 1.25) then {
                _toDel pushBack _id;
            } else {
                private _alpha = (1 - (_dt / 1.25)) max 0;
                private _cAGL = ASLToAGL _stopASL;
                private _r = 1.25 * (1 - (0.35 * _dt));
                private _col = [0.90, 0.76, 0.28, _alpha * 0.75];
                private _p0 = _cAGL vectorAdd [-_r, -_r, 0.08];
                private _p1 = _cAGL vectorAdd [ _r, -_r, 0.08];
                private _p2 = _cAGL vectorAdd [ _r,  _r, 0.08];
                private _p3 = _cAGL vectorAdd [-_r,  _r, 0.08];
                drawLine3D [_p0, _p1, _col, 2.4];
                drawLine3D [_p1, _p2, _col, 2.4];
                drawLine3D [_p2, _p3, _col, 2.4];
                drawLine3D [_p3, _p0, _col, 2.4];
                drawLine3D [_p0, _p2, [0.85, 0.87, 0.82, _alpha * 0.60], 1.5];
                drawLine3D [_p1, _p3, [0.85, 0.87, 0.82, _alpha * 0.60], 1.5];
            };
        };

        default {
            _toDel pushBack _id;
        };
    };
} forEach _nets;

{mdu_net_activeNets deleteAt _x;} forEach _toDel;
