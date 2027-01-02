/*
 * Author: Maxwa
 * Client-side tracker for 40mm UGL Tube-Launched Folding Quadcopters (DefendTex Drone40).
 * Tracks the launched 40mm capsule to its ballistic apex, optionally streams a live 2-man
 * Launch-Tube Camera to any armed friendly operator within 35m, then unfolds mid-air with
 * visual/audio FX and hands off to the server to spawn the live UAV.
 */

params [
    ["_shooter", objNull, [objNull]],
    ["_proj", objNull, [objNull]],
    ["_variant", "RECON", [""]]
];

if (isNull _shooter || {isNull _proj}) exitWith {};

// Notify any armed nearby teammate (or shooter) who toggled "Arm Next Drone40 Launch Cam"!
private _pSide = side group _shooter;
private _watchers = [];
{
    if (
        !isNull _x &&
        {alive _x} &&
        {(side group _x) isEqualTo _pSide} &&
        {(_x distance _shooter) <= 35} &&
        {_x getVariable ["mdu_gl_watchNextDrone40", false]}
    ) then {
        _watchers pushBack _x;
        [_proj, _shooter, _variant] remoteExecCall ["MDU_fnc_drone40LaunchCam", _x];
    };
} forEach allPlayers;

[_shooter, _proj, toUpper _variant, _watchers] spawn {
    params ["_unit", "_p", "_var", "_watchList"];
    private _t0 = diag_tickTime;
    private _lastASL = getPosASL _p;
    private _lastVel = velocity _p;
    if (vectorMagnitude _lastVel < 1) then {
        _lastVel = (getCameraViewDirection _unit) vectorMultiply 70;
    };

    while {!isNull _p} do {
        private _dt = diag_tickTime - _t0;
        private _curASL = getPosASL _p;
        private _curVel = velocity _p;
        if (vectorMagnitude _curVel > 0.5) then {
            _lastASL = _curASL;
            _lastVel = _curVel;
        };

        private _agl = (_curASL select 2) - (getTerrainHeightASL _curASL);
        private _vz = _curVel select 2;

        // Unfold cleanly at flight apex (vz <= 4.0 after 0.65s), max burn 2.1s, or obstacle safety after 0.35s
        private _hitApex = (_dt >= 0.65) && {_vz <= 4.0};
        private _tooLong = (_dt >= 2.10);
        private _lowSafety = (_dt >= 0.35) && {_agl < 9.0} && {_vz < 0};
        if (_hitApex || {_tooLong} || {_lowSafety}) exitWith {
            deleteVehicle _p;
        };
        uiSleep 0.025;
    };

    // Guarantee safe airborne deployment clearance (>= 12m AGL) even on shallow shots
    private _terrZ = getTerrainHeightASL _lastASL;
    private _deployASL = [_lastASL select 0, _lastASL select 1, (_lastASL select 2) max (_terrZ + 12.0)];
    private _fwdDir = vectorNormalized [_lastVel select 0, _lastVel select 1, 0];
    if (_fwdDir isEqualTo [0, 0, 0]) then {
        _fwdDir = [sin (getDir _unit), cos (getDir _unit), 0];
    };

    ["UNFOLD", _deployASL] remoteExecCall ["MDU_fnc_drone40Fx", 0];
    [_unit, _var, _deployASL, _fwdDir, _watchList] remoteExecCall ["MDU_fnc_deployDrone40Server", 2];
};
