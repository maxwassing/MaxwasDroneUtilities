/*
 * Author: Maxwa
 * Authoritative launcher & ballistic capture logic for the disposable twist-to-fire
 * MDU Anti-Drone Net Tube (MDU_NetLauncher_Tube — Ptashka / Osa / Setkomet style, 35m).
 *
 * Works cleanly with BOTH vanilla Throw (G) AND ACE Advanced Throwing (Shift + G):
 *   - Immediately deletes the placeholder SmokeShell projectile (zero lingering smoke can!).
 *   - Fires a loud pyro/CO2 pop 3D sound + micro-recoil cam-shake (0 HP damage).
 *   - Broadcasts MP-synced 3D expanding Kevlar net visuals + CO2 gas muzzle puff to nearby clients.
 *   - Sweeps exact point-to-segment collision out to ~35m so fast diving FPVs never tunnel,
 *     and tangles BOTH RF and Fiber-Optic micro-drones via "NET_CATCH"!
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

// Gentle +3.1 deg ballistic loft so net passes dead-on through the crosshair out to ~28m!
private _launchDir = vectorNormalized (_aimDir vectorAdd [0, 0, 0.055]);
private _maxRange = (missionNamespace getVariable ["mdu_jammer_netRange", 35]) max 15 min 60;

// Tactile close-range pyro pop recoil (0 HP damage, brief snappy micro-flinch)
if (hasInterface && {_shooter == player}) then {
    addCamShake [2.6, 0.24, 18];
};

// 3D pyrotechnic / CO2 launch pop audible to shooter & nearby teammates (65m)
playSound3D ["mdu_jammer\sounds\mdu_net_launch.wav", _shooter, false, _origASL, 3.0, 1.0, 65];

private _netId = format ["%1_%2_%3", if (isMultiplayer) then {netId _shooter} else {"sp"}, round (diag_tickTime * 1000), floor (random 9999)];
["LAUNCH", _netId, _origASL, _launchDir, _maxRange] remoteExecCall ["MDU_fnc_netVisualSync", 0];

// Authoritative swept-segment Kevlar net flight & rotor-entanglement check (~33 Hz)
[_shooter, _netId, _origASL, _launchDir, _maxRange] spawn {
    params ["_shooter", "_netId", "_origASL", "_launchDir", "_maxRange"];

    private _tStart = diag_tickTime;
    private _prevASL = +_origASL;
    private _v0 = 34.0;
    private _drag = 0.48;
    private _grav = 3.8;
    private _caught = objNull;
    private _stopped = false;
    private _stopASL = +_origASL;

    while {!_stopped && {isNull _caught}} do {
        sleep 0.03;
        private _dt = diag_tickTime - _tStart;
        if (_dt <= 0) then {_dt = 0.03;};

        private _distTrav = (_v0 / _drag) * (1 - exp (-_drag * _dt));
        if (_distTrav >= _maxRange || {_dt >= 1.85}) then {
            _distTrav = _distTrav min _maxRange;
            _stopped = true;
        };

        private _curASL = (_origASL vectorAdd (_launchDir vectorMultiply _distTrav)) vectorAdd [0, 0, -0.5 * _grav * _dt * _dt];
        // Realistic weighted-net expansion: 0.5m wide at muzzle -> 3.5m wide (radius 1.75m) by ~14m!
        private _curRad = 0.25 + (1.50 * ((_dt / 0.42) min 1));

        // Stop cleanly on solid ground / walls / trees (still check drones up to the impact surface!)
        private _surfHits = lineIntersectsSurfaces [_prevASL, _curASL, _shooter, objNull, true, 1, "GEOM", "VIEW"];
        if !(_surfHits isEqualTo []) then {
            _curASL = (_surfHits select 0) select 0;
            _stopped = true;
        } else {
            private _terrZ = getTerrainHeightASL _curASL;
            if ((_curASL select 2) <= (_terrZ + 0.15)) then {
                _curASL set [2, _terrZ + 0.15];
                _stopped = true;
            };
        };
        _stopASL = _curASL;

        // Collect all airborne micro/medium UAVs (RF AND Fiber-Optic! Excludes full-size jets/helis > 8.5m!)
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
                {!(_d getVariable ["mdu_jammed", false])} &&
                {(sizeOf (typeOf _d)) <= 8.5}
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

    if (isNull _caught) then {
        ["STOP", _netId, _stopASL] remoteExecCall ["MDU_fnc_netVisualSync", 0];
    };
};
