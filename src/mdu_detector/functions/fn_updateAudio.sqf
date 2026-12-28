/*
 * Author: Maxwa
 * Background 3D audio engine for MDU Drone Detector (RD-1).
 * Runs continuously EVEN WHEN THE RADAR SCREEN IS CLOSED so nearby teammates
 * hear incoming drone alerts and accelerating proximity/swarm beeps in 3D space.
 */

private _audioLvl = missionNamespace getVariable ["mdu_det_audioLevel", if (mdu_det_audioOn) then {2} else {0}];
if (!mdu_det_powerOn || {_audioLvl <= 0}) exitWith {};

private _now = diag_tickTime;
private _contacts = mdu_det_lastContacts;
private _currentDrones = _contacts apply {_x select 0};

// Prune dead or vanished drones from known list
mdu_det_knownDrones = mdu_det_knownDrones select {
    !isNull _x && {alive _x} && {_x in _currentDrones}
};

if (_contacts isEqualTo []) exitWith {};

private _volScale = if (_audioLvl == 1) then {0.48} else {1.0};
private _distScale = if (_audioLvl == 1) then {0.55} else {1.0};
private _vol = (((missionNamespace getVariable ["mdu_detector_audioVolume", 2.2]) max 0.1) min 5.0) * _volScale;
private _audDist = (((missionNamespace getVariable ["mdu_detector_audioDistance", 22]) max 5) * _distScale) max 4;
private _soundPos = (eyePos player) vectorAdd [0, 0, -0.25];

// 1) Check for NEW drone contacts entering detection range -> immediate 3D double-beep alert
private _hasNew = false;
{
    if !(_x in mdu_det_knownDrones) then {
        mdu_det_knownDrones pushBack _x;
        _hasNew = true;
    };
} forEach _currentDrones;

if (_hasNew && {(_now - mdu_det_lastNewAlert) >= 1.5}) then {
    mdu_det_lastNewAlert = _now;
    mdu_det_nextBeepTime = _now + 0.65;
    playSound3D [
        "mdu_detector\sounds\mdu_alert_new.wav",
        player,
        false,
        _soundPos,
        (_vol * 1.15) min 5.0,
        1.0,
        _audDist
    ];
};

// 2) Accelerating proximity / swarm Geiger beep
if (_now < mdu_det_nextBeepTime) exitWith {};

private _maxCap = missionNamespace getVariable ["mdu_detector_maxRange", 1000];
private _range = (mdu_det_ranges select mdu_det_rangeIdx) min _maxCap;
private _nearestDist = (_contacts select 0) select 1;
private _count = count _contacts;

// Normalized closeness: 0 = right on top of you, 1 = edge of range
private _norm = (_nearestDist / (_range max 150)) min 1;

// Base interval scales from 0.24s (very close) to 1.85s (far edge)
private _interval = 0.24 + (1.61 * (_norm ^ 1.35));

// Swarm acceleration: each additional drone speeds up the beep rate (up to 45% faster)
private _swarmFactor = 1.0 - (((_count - 1) min 5) * 0.09);
_interval = (_interval * _swarmFactor) max 0.18;

mdu_det_nextBeepTime = _now + _interval;

// Select urgency sound & subtle swarm pitch shift
private _sndFile = if (_nearestDist < 140) then {
    "mdu_detector\sounds\mdu_beep_near.wav"
} else {
    if (_nearestDist < 320) then {
        "mdu_detector\sounds\mdu_beep_mid.wav"
    } else {
        "mdu_detector\sounds\mdu_beep_far.wav"
    }
};

private _pitch = 1.0 + (((_count - 1) min 4) * 0.03);

playSound3D [
    _sndFile,
    player,
    false,
    _soundPos,
    _vol,
    _pitch,
    _audDist
];
