/*
 * Author: Maxwa
 * Authoritative launcher & real-gravity ballistic capture logic for the disposable twist-to-fire
 * MDU Anti-Drone Net Tube (MDU_NetLauncher_Tube — Ptashka / Osa / Setkomet style, 35m).
 *
 * Physics (closed-form exact ODE with Earth gravity g = 9.81 m/s^2 & Kevlar air drag):
 *   - Initial speed v0 = 38.0 * (maxRange / 35)^0.55 m/s with subtle sight-zero loft (+0.06 * cos(elev)).
 *   - Horizontal drag kx = 0.82 /s, vertical parachute drag kz = 1.05 /s (terminal fall vt = -9.34 m/s).
 *   - Arcs cleanly onto crosshair out to ~18-24m, then naturally bends downward and falls all the way
 *     to the ground under gravity (NEVER floats upward or freezes in mid-air!).
 *   - Swept-segment capture works on RF AND Fiber-Optic micro-UAVs via "NET_CATCH".
 */

params [
    ["_shooter", objNull, [objNull]],
    ["_origOverride", [], [[]]],
    ["_dirOverride", [], [[]]],
    ["_projectile", objNull, [objNull]]
];

if (isNull _shooter || {!alive _shooter}) exitWith {};

// Anti-double-fire guard (prevents FiredMan + ACE ace_firedPlayer from firing twice for one throw!)
if (!isNull _projectile) then {
    if (_projectile getVariable ["mdu_net_handled", false]) exitWith {};
    _projectile setVariable ["mdu_net_handled", true];
    deleteVehicle _projectile;
};

if (_dirOverride isEqualTo []) then {
    private _nowT = diag_tickTime;
    if ((_nowT - (_shooter getVariable ["mdu_net_lastFire", -999])) < 0.22) exitWith {};
    _shooter setVariable ["mdu_net_lastFire", _nowT, false];
};

// Resolve launch aim direction & muzzle origin slightly forward of chest/shoulder
private _aimDir = if !(_dirOverride isEqualTo []) then {
    vectorNormalized _dirOverride
} else {
    if (hasInterface && {_shooter == player}) then {
        vectorNormalized (getCameraViewDirection _shooter)
    } else {
        vectorNormalized (vectorDir _shooter)
    }
};
if (_aimDir isEqualTo [0, 0, 0]) then {_aimDir = [0, 1, 0];};

private _right = _aimDir vectorCrossProduct [0, 0, 1];
if (vectorMagnitude _right < 0.05) then {
    _right = [1, 0, 0];
} else {
    _right = vectorNormalized _right;
};

private _origASL = if !(_origOverride isEqualTo []) then {
    _origOverride
} else {
    (eyePos _shooter) vectorAdd (_aimDir vectorMultiply 0.55) vectorAdd (_right vectorMultiply 0.06) vectorAdd [0, 0, -0.07]
};

// Realistic sight-zero loft scaled by horizontal component (zero extra upward push when aiming near vertical!)
private _horizCos = sqrt (((_aimDir select 0) ^ 2) + ((_aimDir select 1) ^ 2));
private _launchDir = vectorNormalized (_aimDir vectorAdd [0, 0, 0.07 * _horizCos]);
private _maxRange = (missionNamespace getVariable ["mdu_jammer_netRange", 35]) max 15 min 60;
private _v0 = 46.0 * ((_maxRange / 35.0) ^ 0.55);
private _v0Vec = _launchDir vectorMultiply _v0;

// Tactile close-range pyro pop recoil (0 HP damage, brief snappy micro-flinch)
if (hasInterface && {_shooter == player}) then {
    addCamShake [3.4, 0.28, 22];
};

// Heavy 3D pyrotechnic mortar/net-gun launch blast audible to shooter & nearby troops (95m)
playSound3D ["mdu_jammer\sounds\mdu_net_launch.wav", _shooter, false, _origASL, 3.6, 1.0, 95];

private _netId = format ["%1_%2_%3", if (isMultiplayer) then {netId _shooter} else {"sp"}, round (diag_tickTime * 1000), floor (random 9999)];
["LAUNCH", _netId, _origASL, _v0Vec, _maxRange] remoteExecCall ["MDU_fnc_netVisualSync", 0];

// Authoritative real-gravity ballistic & swept-segment rotor-entanglement loop (~33 Hz)
[_shooter, _netId, _origASL, _v0Vec, _maxRange] spawn {
    params ["_shooter", "_netId", "_origASL", "_v0Vec", "_maxRange"];

    private _tStart = diag_tickTime;
    private _prevASL = +_origASL;
    private _kx = 0.68;
    private _kz = 0.85;
    private _vt = -(9.81 / _kz); // -11.54 m/s real weighted-Kevlar terminal fall speed
    private _caught = objNull;
    private _hitGround = false;
    private _stopASL = +_origASL;
    private _vx0 = _v0Vec select 0;
    private _vy0 = _v0Vec select 1;
    private _vz0 = _v0Vec select 2;

    while {!_hitGround && {isNull _caught}} do {
        sleep 0.03;
        private _dt = diag_tickTime - _tStart;
        if (_dt <= 0) then {_dt = 0.03;};
        if (_dt >= 4.2) exitWith {};

        // Exact closed-form real-gravity + air-drag position & live velocity (identical to fn_drawNets3D!)
        private _ex = exp (-_kx * _dt);
        private _ez = exp (-_kz * _dt);
        private _dx = (_vx0 / _kx) * (1 - _ex);
        private _dy = (_vy0 / _kx) * (1 - _ex);
        private _dz = (_vt * _dt) + (((_vz0 - _vt) / _kz) * (1 - _ez));
        private _curASL = [(_origASL select 0) + _dx, (_origASL select 1) + _dy, (_origASL select 2) + _dz];

        // Realistic weighted-net expansion: 0.5m wide at muzzle -> 3.5m wide (radius 1.75m) by ~13m!
        private _curRad = 0.25 + (1.50 * ((_dt / 0.40) min 1));

        // Detect physical impact with ground, walls, roofs, or trees (never freezes in mid-air!)
        private _surfHits = lineIntersectsSurfaces [_prevASL, _curASL, _shooter, objNull, true, 1, "GEOM", "VIEW"];
        if !(_surfHits isEqualTo []) then {
            _curASL = (_surfHits select 0) select 0;
            _hitGround = true;
        } else {
            private _terrZ = getTerrainHeightASL _curASL;
            if ((_curASL select 2) <= (_terrZ + 0.12)) then {
                _curASL set [2, _terrZ + 0.12];
                _hitGround = true;
            };
        };
        _stopASL = _curASL;

        // Only catch drones while within configured effective range (net continues falling naturally beyond maxRange!)
        if ((_origASL distance _curASL) <= (_maxRange + 1.5)) then {
            private _candidates = +allUnitsUAV;
            private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
            if !(_extra isEqualTo []) then {
                {
                    if (!isNull _x && {alive _x} && {(toLower (typeOf _x)) in _extra}) then {
                        _candidates pushBackUnique _x;
                    };
                } forEach vehicles;
            };

            private _seg = _curASL vectorDiff _prevASL;
            private _segLen2 = _seg vectorDotProduct _seg;
            private _bestDist = 1e9;

            {
                private _d = _x;
                if (
                    !isNull _d &&
                    {alive _d} &&
                    {_d isKindOf "Air"} &&
                    {!(_d isKindOf "Plane")} &&
                    {!(_d getVariable ["mdu_jammed", false])} &&
                    {(sizeOf (typeOf _d)) <= 6.0}
                ) then {
                    private _dASL = getPosASL _d;
                    private _frac = if (_segLen2 > 0.0001) then {
                        (((_dASL vectorDiff _prevASL) vectorDotProduct _seg) / _segLen2) max 0 min 1
                    } else {
                        0
                    };
                    private _closest = _prevASL vectorAdd (_seg vectorMultiply _frac);
                    private _miss = _dASL distance _closest;
                    if (_miss <= (_curRad + 0.55) && {_miss < _bestDist}) then {
                        _bestDist = _miss;
                        _caught = _d;
                    };
                };
            } forEach _candidates;
        };

        if (!isNull _caught) exitWith {
            // Entangle rotors immediately — bypasses Fiber-Optic RF immunity via "NET_CATCH"!
            [_caught, _shooter, "NET_CATCH", ""] call MDU_fnc_jamDroneLocal;
            playSound3D ["mdu_jammer\sounds\mdu_antenna_swap.wav", _caught, false, getPosASL _caught, 2.2, 0.72, 45];
            ["CATCH", _netId, _caught] remoteExecCall ["MDU_fnc_netVisualSync", 0];

            if (hasInterface && {_shooter == player}) then {
                private _dn = getText (configOf _caught >> "displayName");
                if (_dn == "") then {_dn = typeOf _caught;};
                systemChat format ["[MDU] NET CATCH! %1 rotors entangled (%2m)!", _dn, round (_origASL distance (getPosASL _caught))];
            };
        };

        _prevASL = _curASL;
    };

    if (isNull _caught && {_hitGround}) then {
        ["STOP", _netId, _stopASL] remoteExecCall ["MDU_fnc_netVisualSync", 0];
    };
};
