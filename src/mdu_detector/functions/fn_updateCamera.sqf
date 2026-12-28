/*
 * Author: Maxwa
 * Manages the on-demand live PiP Video Intercept camera ("mdu_cam_rtt").
 * Automatically destroys the camera when CAM is off, UI is closed, or no drone is in range,
 * guaranteeing zero FPS cost while not actively watching video feeds.
 *
 * Arguments:
 * 0: Should Camera Be Active <BOOL>
 */

params [["_active", false, [false]]];

private _destroyCam = {
    if (!isNull mdu_det_camera) then {
        mdu_det_camera cameraEffect ["terminate", "back"];
        camDestroy mdu_det_camera;
        mdu_det_camera = objNull;
    };
    mdu_det_camTarget = objNull;
};

if (!_active || {!mdu_det_powerOn} || {!mdu_det_camOpen}) exitWith {
    call _destroyCam;
};

// Keep locked onto the same drone object even if contacts re-sort OR if locked long-range via Scanner Antenna
private _foundIdx = -1;
private _keepScannerLock = false;
if (!isNull mdu_det_camTarget && {alive mdu_det_camTarget} && {!([mdu_det_camTarget] call MDU_fnc_isFiberOptic)}) then {
    _foundIdx = mdu_det_lastContacts findIf {(_x select 0) isEqualTo mdu_det_camTarget};
    if (_foundIdx < 0) then {
        ([] call MDU_fnc_getGunPowerProfile) params ["", "_rMult"];
        private _lrCap = ((missionNamespace getVariable ["mdu_detector_spectrumRange", 1200]) * _rMult) max (missionNamespace getVariable ["mdu_detector_maxRange", 1000]);
        if ((player distance mdu_det_camTarget) <= _lrCap) then {
            _keepScannerLock = true;
        };
    };
};

if (_foundIdx >= 0) then {
    mdu_det_camIndex = _foundIdx;
} else {
    if (!_keepScannerLock) then {
        if (count mdu_det_lastContacts == 0) then {
            call _destroyCam;
        } else {
            private _n = count mdu_det_lastContacts;
            mdu_det_camIndex = (mdu_det_camIndex max 0) min (_n - 1);
            mdu_det_camTarget = (mdu_det_lastContacts select mdu_det_camIndex) select 0;
        };
    };
};

private _drone = mdu_det_camTarget;
if (isNull _drone || {!alive _drone}) exitWith {
    call _destroyCam;
};

// Create RTT camera on demand (camCreate expects PositionAGL)
if (isNull mdu_det_camera) then {
    mdu_det_camera = "camera" camCreate (ASLToAGL (getPosASL _drone));
    mdu_det_camera cameraEffect ["Internal", "Back", "mdu_cam_rtt"];
    "mdu_cam_rtt" setPiPEffect [0];
    mdu_det_camera camSetFov 0.85;
    mdu_det_camera camCommit 0;
};

// Re-attach only when target drone changes
if ((mdu_det_camera getVariable ["mdu_attachedTo", objNull]) isNotEqualTo _drone) then {
    detach mdu_det_camera;
    private _cat = [_drone] call MDU_fnc_getDroneCategory;
    (boundingBoxReal _drone) params ["_bMin", "_bMax"];
    private _frontY = ((_bMax select 1) * 0.70) max 0.22;
    private _botZ   = ((_bMin select 2) * 0.85) min -0.14;
    private _topZ   = ((_bMax select 2) * 0.72) max 0.35;

    private _offset = switch (_cat) do {
        case "UGV":        {[0, _frontY + 0.15, _topZ]};
        case "STATIC":     {[0, _frontY + 0.10, _topZ]};
        case "FIXED_WING": {[0, _frontY * 0.6, _botZ - 0.15]};
        default            {[0, _frontY, _botZ]};
    };

    mdu_det_camera attachTo [_drone, _offset];

    // Pitch camera realistically per drone type (FPV slight forward angle, dropper/recon looking more down)
    private _pitch = switch (_cat) do {
        case "FPV":        {-10};
        case "UGV":        {-4};
        case "STATIC":     {-5};
        case "DROPPER":    {-42};
        case "FIXED_WING": {-24};
        default            {-28};
    };

    // Set camera pitch in parent-local space (+Y = drone forward, +Z = drone up)
    // so orientation stays locked to the drone's heading regardless of world yaw
    private _dirVec = [0, cos _pitch, sin _pitch];
    private _upVec  = [0, -(sin _pitch), cos _pitch];
    mdu_det_camera setVectorDirAndUp [_dirVec, _upVec];
    mdu_det_camera setVariable ["mdu_attachedTo", _drone];
};
