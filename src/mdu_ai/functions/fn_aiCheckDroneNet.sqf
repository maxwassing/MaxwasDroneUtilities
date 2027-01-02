/*
 * Author: Maxwa
 * Anti-Drone Net Physics & Smart Torn-Net Gap Navigation Helper!
 * Handles real Arma 3 camouflage nets (CamoNet_* — whose overhead cloth canopy has NO GEOM/VIEW LOD
 * in vanilla Arma 3 so bullets pass through!), wire mesh fences (Land_Net_Fence_*, Land_SportGround_fence_*,
 * Land_IndFnc_*), and custom objects marked via MDU_Module_DroneNet (mdu_isDroneNet = true).
 *
 * Uses exact local-space Oriented Bounding-Box (worldToModel + boundingBoxReal) slab intersection
 * combined with lineIntersectsSurfaces so BOTH CamoNet overhead canopies AND vertical wire fences
 * catch drones reliably on Dedicated Server, Headless Client, and Clients!
 *
 * Modes:
 *   - "IS_NET"    : [obj] -> <BOOL> (true if intact unbroken anti-drone net barrier)
 *   - "CHECK_HIT" : [drone, prevASL, curASL, warhead, forceTear] -> <BOOL> (true if net caught/detonated drone)
 *   - "FIND_GAP"  : [drone, target, tASL] -> [_blockedByNet, _netObj, _gapEntryASL, _netHitASL]
 */

params [
    ["_mode", "IS_NET", [""]],
    ["_args", [], [[]]]
];

private _isIntactNet = {
    params [["_obj", objNull]];
    if (isNull _obj) exitWith {false};
    if (_obj getVariable ["mdu_net_torn", false]) exitWith {false};
    if ((damage _obj) >= 0.85) exitWith {false};
    if (_obj getVariable ["mdu_isDroneNet", false]) exitWith {true};
    if !(missionNamespace getVariable ["mdu_ai_camoNetsBlockDrones", true]) exitWith {false};

    private _cls = toLower (typeOf _obj);
    private _mdl = toLower ((getModelInfo _obj) param [0, ""]);
    // Exclude already-broken fence variants (e.g. Land_Net_FenceD_8m_F)
    if ((_cls find "fenced" >= 0) || {_mdl find "fenced" >= 0} || {_cls find "_damaged" >= 0}) exitWith {false};

    (_cls find "camonet" >= 0) ||
    {_mdl find "camonet" >= 0} ||
    {_cls find "net_fence" >= 0} ||
    {_mdl find "net_fence" >= 0} ||
    {_cls find "sportground_fence" >= 0} ||
    {_cls find "indfnc" >= 0} ||
    {_mdl find "wire_fence" >= 0}
};

// Exact 3D ray-segment vs AABB slab intersection in object model space; returns [hitBool, t in 0..1]
private _segVsAabb = {
    params ["_a", "_b", "_bMin", "_bMax"];
    private _tMin = 0;
    private _tMax = 1;
    private _ok = true;
    for "_i" from 0 to 2 do {
        private _p0 = _a select _i;
        private _d  = (_b select _i) - _p0;
        private _lo = _bMin select _i;
        private _hi = _bMax select _i;
        if ((abs _d) < 1e-5) then {
            if (_p0 < _lo || {_p0 > _hi}) exitWith {_ok = false;};
        } else {
            private _t1 = (_lo - _p0) / _d;
            private _t2 = (_hi - _p0) / _d;
            if (_t1 > _t2) then {
                private _tmp = _t1;
                _t1 = _t2;
                _t2 = _tmp;
            };
            _tMin = _tMin max _t1;
            _tMax = _tMax min _t2;
            if (_tMin > _tMax) exitWith {_ok = false;};
        };
    };
    [_ok && {_tMin <= _tMax} && {_tMax >= 0} && {_tMin <= 1}, (_tMin max 0) min 1]
};

// Trace a 3D ASL segment against ALL intact Anti-Drone Nets (OBB canopy/fence + GEOM raycast!)
// Returns [_hitNetObj, _hitPosASL]
private _traceNetSegment = {
    params ["_p0ASL", "_p1ASL", ["_ignore1", objNull], ["_ignore2", objNull], ["_skipCamoRoof", false]];
    private _bestObj = objNull;
    private _bestT = 2.0;
    private _bestASL = [];

    private _segVec = _p1ASL vectorDiff _p0ASL;
    private _segLen = vectorMagnitude _segVec;
    if (_segLen < 0.05) exitWith {[objNull, []]};

    // 1) Fast local OBB scan against nearby CamoNets, Wire Fences & custom MDU nets (catches LOD-less CamoNet cloth!)
    private _midASL = (_p0ASL vectorAdd _p1ASL) vectorMultiply 0.5;
    private _searchR = ((_segLen * 0.5) + 14) min 95;
    private _cands = nearestObjects [ASLToAGL _midASL, ["Static", "Building", "Thing", "Wall", "Fence"], _searchR];
    private _p0AGL = ASLToAGL _p0ASL;
    private _p1AGL = ASLToAGL _p1ASL;

    {
        if (_x != _ignore1 && {_x != _ignore2} && {[_x] call _isIntactNet}) then {
            private _clsL = toLower (typeOf _x);
            private _mdlL = toLower ((getModelInfo _x) param [0, ""]);
            private _isCamo = (_clsL find "camonet" >= 0) || {_mdlL find "camonet" >= 0};

            if !(_isCamo && {_skipCamoRoof}) then {
                private _bb = boundingBoxReal _x;
                private _bMin = +(_bb select 0);
                private _bMax = +(_bb select 1);

                if (_isCamo) then {
                    // Overhead CamoNet cloth roof shell (top ~28% of canopy height, ~2.2-3.2m AGL):
                    // blocks ALL top-down & angled dives while keeping open under-eaves entrances (< 1.8m AGL) passable!
                    private _hSpan = (_bMax select 2) - (_bMin select 2);
                    private _canopyBot = ((_bMax select 2) - ((_hSpan * 0.28) min 0.90)) max (_bMin select 2);
                    _bMin = [(_bMin select 0) - 0.15, (_bMin select 1) - 0.15, _canopyBot];
                    _bMax = [(_bMax select 0) + 0.15, (_bMax select 1) + 0.15, (_bMax select 2) + 0.25];
                } else {
                    // Wire mesh fences & custom barriers: pad thin wall thickness (+/-0.35m) so fast drones never tunnel!
                    _bMin = [(_bMin select 0) - 0.35, (_bMin select 1) - 0.35, (_bMin select 2) - 0.20];
                    _bMax = [(_bMax select 0) + 0.35, (_bMax select 1) + 0.35, (_bMax select 2) + 0.30];
                };

                private _aLoc = _x worldToModel _p0AGL;
                private _bLoc = _x worldToModel _p1AGL;
                ([_aLoc, _bLoc, _bMin, _bMax] call _segVsAabb) params ["_hit", "_t"];
                if (_hit && {_t < _bestT}) then {
                    _bestT = _t;
                    _bestObj = _x;
                    _bestASL = _p0ASL vectorAdd (_segVec vectorMultiply _t);
                };
            };
        };
    } forEach _cands;

    // 2) Also check native GEOM/FIRE LOD hits for exact terrain-embedded fence geometry
    if (isNull _bestObj) then {
        private _hits = lineIntersectsSurfaces [_p0ASL, _p1ASL, _ignore1, _ignore2, true, 3, "GEOM", "FIRE"];
        {
            private _o = _x select 2;
            private _oc = toLower (typeOf _o);
            private _oIsCamo = (_oc find "camonet" >= 0) || {(toLower ((getModelInfo _o) param [0, ""])) find "camonet" >= 0};
            if (!(_oIsCamo && {_skipCamoRoof}) && {[_o] call _isIntactNet}) exitWith {
                _bestObj = _o;
                _bestASL = _x select 0;
            };
        } forEach _hits;
    };

    [_bestObj, _bestASL]
};

switch (toUpper _mode) do {
    case "IS_NET": {
        [_args param [0, objNull]] call _isIntactNet
    };

    case "CHECK_HIT": {
        _args params [
            ["_drone", objNull],
            ["_prevASL", [0, 0, 0]],
            ["_curASL", [0, 0, 0]],
            ["_warhead", "DemoCharge_Remote_Ammo"],
            ["_forceTear", false]
        ];
        if (isNull _drone || {!alive _drone}) exitWith {false};
        if ((_prevASL distance _curASL) < 0.08) exitWith {false};

        // Extend ray 0.55m forward along motion so fast 40 m/s drones NEVER tunnel through thin camo canopies!
        private _dirV = vectorNormalized (_curASL vectorDiff _prevASL);
        private _probeEnd = _curASL vectorAdd (_dirV vectorMultiply 0.55);
        ([_prevASL, _probeEnd, _drone, objNull] call _traceNetSegment) params ["_hitNet", "_hitASL"];

        if (isNull _hitNet) exitWith {false};

        _hitNet setVariable ["mdu_net_hits", (_hitNet getVariable ["mdu_net_hits", 0]) + 1, true];
        private _spd = vectorMagnitude (velocity _drone);
        private _isSafe = _drone getVariable ["mdu_trainingSafe", false];
        private _isHeavy = ((toLower (typeOf _drone)) find "_at" >= 0) || {_forceTear};
        private _tearBoom = (!_isSafe) && {_isHeavy || {_spd >= 18 && {random 1 < 0.34}}};

        if (_tearBoom) then {
            // Premature standoff detonation OUTSIDE on the net canopy -> tears a gap open for follow-up drones!
            _drone setVariable ["mdu_fpv_detonated", true, true];
            _hitNet setVariable ["mdu_net_torn", true, true];
            _hitNet setDamage 1;
            private _boom = createVehicle [_warhead, ASLToAGL _hitASL, [], 0, "CAN_COLLIDE"];
            _boom setPosASL _hitASL;
            _boom setDamage 1;
            if (alive _drone) then {_drone setDamage 1;};
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU Net] %1 detonated on net %2 -> TORE GAP OPEN!", typeOf _drone, typeOf _hitNet]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
        } else {
            // Physically entangled & caught harmlessly in the net!
            _drone setPosASL _hitASL;
            _drone setVelocity [0, 0, -1.2];
            if (!isNil "MDU_fnc_jamDroneLocal") then {
                [_drone, objNull, "NET_CATCH", "CRASH"] call MDU_fnc_jamDroneLocal;
            } else {
                _drone setDamage 1;
            };
            if (!isNil "MDU_fnc_netVisualSync") then {
                private _nId = format ["cnet_%1_%2", round (diag_tickTime * 100), round (random 9999)];
                ["CAUGHT", _nId, _hitASL, [0, 0, -1], 0, _drone] remoteExecCall ["MDU_fnc_netVisualSync", 0];
            };
            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU Net] %1 ENTANGLED & CAUGHT by %2!", typeOf _drone, typeOf _hitNet]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
        };
        true
    };

    case "FIND_GAP": {
        _args params [
            ["_drone", objNull],
            ["_target", objNull],
            ["_tASL", [0, 0, 0]]
        ];
        if (isNull _drone || {isNull _target}) exitWith {[false, objNull, [], []]};

        private _dASL = (getPosASL _drone) vectorAdd [0, 0, -0.25];
        ([_dASL, _tASL, _drone, _target] call _traceNetSegment) params ["_blkNet", "_netHitASL"];

        if (isNull _blkNet) exitWith {[false, objNull, [], []]};

        // Probe 8 horizontal entry directions (every 45 deg at 8.0m out, 1.25m AGL) for an open entrance or torn net gap!
        // Skips overhead CamoNet roof slab on horizontal side-probes so sloped terrain (Oregon/Altis hillsides!) never false-blocks open entrances!
        private _bestGapASL = [];
        private _bestScore = 1e9;
        private _tGndZ = getTerrainHeightASL _tASL;
        private _probeZ = (_tGndZ + 1.40) max ((_tASL select 2) + 0.10);

        for "_a" from 0 to 315 step 45 do {
            private _cand2D = [(_tASL select 0) + (sin _a) * 8.0, (_tASL select 1) + (cos _a) * 8.0, 0];
            private _cGndZ = getTerrainHeightASL _cand2D;
            private _candASL = [_cand2D select 0, _cand2D select 1, (_cGndZ + 1.40) max _probeZ];

            // Cast inward from perimeter point toward target: clear if ZERO intact vertical nets/fences and ZERO solid buildings!
            ([_candASL, _tASL, _drone, _target, true] call _traceNetSegment) params ["_inNet"];
            private _inBlocked = !isNull _inNet;
            if (!_inBlocked) then {
                private _bHits = lineIntersectsSurfaces [_candASL, _tASL, _drone, _target, true, 2, "GEOM", "VIEW"];
                _inBlocked = (_bHits findIf {
                    private _ho = _x select 2;
                    private _hc = toLower (typeOf _ho);
                    !isNull _ho &&
                    {!(_ho getVariable ["mdu_net_torn", false])} &&
                    {!(_ho getVariable ["mdu_isDroneNet", false])} &&
                    {_hc find "camonet" < 0} &&
                    {_hc find "fence" < 0} &&
                    {(_ho isKindOf "House") || {_ho isKindOf "Building"}}
                }) >= 0;
            };

            if (!_inBlocked && {!terrainIntersectASL [_candASL, _tASL]}) then {
                private _sc = _dASL distance2D _candASL;
                if (_sc < _bestScore) then {
                    _bestScore = _sc;
                    _bestGapASL = _candASL;
                };
            };
        };

        [true, _blkNet, _bestGapASL, _netHitASL]
    };

    default {false};
};
