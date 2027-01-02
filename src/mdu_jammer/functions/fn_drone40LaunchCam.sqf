/*
 * Author: Maxwa
 * Optional 2-Man Grenadier + Operator (or Solo) live 40mm Drone40 Launch-Tube Camera!
 * Activated ONLY when the player explicitly armed "[Drone40] Arm Next Launch Cam".
 * Follows the ascending 40mm capsule out of the barrel -> watches mid-air unfolding ->
 * seamlessly transitions into the newly deployed Drone40 UAV's live EO/TI camera!
 * Press Space or Escape at any instant to exit cleanly.
 */

if (!hasInterface) exitWith {};

params [
    ["_proj", objNull, [objNull]],
    ["_shooter", objNull, [objNull]],
    ["_variant", "RECON", [""]]
];

if (isNull _proj || {!alive player}) exitWith {};
if (missionNamespace getVariable ["mdu_gl_launchCamActive", false]) exitWith {};

player setVariable ["mdu_gl_watchNextDrone40", false, true];
mdu_gl_launchCamActive = true;

[_proj, _variant] spawn {
    params ["_p", "_var"];
    private _tStart = diag_tickTime;
    mdu_gl_launchCamAbort = false;

    private _disp = findDisplay 46;
    private _ehId = if (!isNull _disp) then {
        _disp displayAddEventHandler ["KeyDown", {
            params ["", "_dik"];
            if (_dik in [1, 57]) exitWith {mdu_gl_launchCamAbort = true; true}; // Esc or Space
            false
        }]
    } else {-1};

    private _p0 = getPosASL _p;
    private _cam = "camera" camCreate (ASLToAGL _p0);
    _cam cameraEffect ["internal", "back"];
    _cam camSetFov 0.78;
    showCinemaBorder false;
    titleText ["<t color='#55EEFF' size='1.05' font='PuristaBold'>DRONE40 LAUNCH CAM — ASCENDING [SPACE / ESC TO EXIT]</t>", "PLAIN DOWN", 0.2, true, true];

    private _lastASL = _p0;
    private _lastDir = vectorNormalized (velocity _p);
    if (_lastDir isEqualTo [0, 0, 0]) then {_lastDir = [0, 1, 0];};

    while {!isNull _p && {alive player} && {!mdu_gl_launchCamAbort} && {(diag_tickTime - _tStart) < 3.0}} do {
        private _curASL = getPosASL _p;
        private _v = velocity _p;
        if (vectorMagnitude _v > 1.0) then {
            _lastASL = _curASL;
            _lastDir = vectorNormalized _v;
        };
        private _camASL = _lastASL vectorDiff (_lastDir vectorMultiply 0.85) vectorAdd [0, 0, 0.25];
        _cam camSetPos (ASLToAGL _camASL);
        _cam camSetTarget (ASLToAGL (_lastASL vectorAdd (_lastDir vectorMultiply 35)));
        _cam camCommit 0;
        uiSleep 0.02;
    };

    // Hold briefly on unfolding spot while server hands back the newly deployed Drone40 UAV
    private _uav = objNull;
    private _waitEnd = diag_tickTime + 1.1;
    while {alive player && {!mdu_gl_launchCamAbort} && {diag_tickTime < _waitEnd}} do {
        private _cand = missionNamespace getVariable ["mdu_gl_lastDrone40", objNull];
        private _candT = missionNamespace getVariable ["mdu_gl_lastDrone40Time", -999];
        if (!isNull _cand && {alive _cand} && {_candT >= _tStart}) exitWith {_uav = _cand;};
        uiSleep 0.05;
    };

    titleText ["", "PLAIN DOWN", 0.1];
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    if (_ehId >= 0 && {!isNull (findDisplay 46)}) then {
        (findDisplay 46) displayRemoveEventHandler ["KeyDown", _ehId];
    };
    mdu_gl_launchCamActive = false;

    // Seamless transition directly into the live Drone40 UAV camera!
    if (!isNull _uav && {alive _uav} && {alive player} && {!mdu_gl_launchCamAbort}) then {
        player connectTerminalToUAV _uav;
        player action ["SwitchToUAVGunner", _uav];
    };
};
