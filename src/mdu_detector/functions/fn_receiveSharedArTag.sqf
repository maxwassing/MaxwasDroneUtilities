/*
 * Author: Maxwa
 * Client-side receiver for shared Scanner Antenna 3D AR Vision tags.
 * Executed on friendly clients when a Spotter completes a 1.5s Scanner tag;
 * validates team/squad & 500m datalink range (CBA configurable) before updating
 * local mdu_det_scnPings (visible in MDU AR Visor, RD-1 Radar IFF, and C-UAS AR Pre-Lock!).
 */

params [
    ["_drone", objNull, [objNull]],
    ["_sender", objNull, [objNull]],
    ["_allyTag", "HOSTILE", [""]],
    ["_allyCol", [1, 0.34, 0.28, 1], [[]]],
    ["_dispName", "Drone", [""]],
    ["_roleTag", "UAV", [""]],
    ["_cat", "AIR_UAV", [""]],
    ["_pingDur", 60, [0]],
    ["_shareRangeOverride", -1, [0]]
];

if (!hasInterface || {isNull player} || {!alive player}) exitWith {};
if (isNull _drone || {!alive _drone} || {isNull _sender} || {_sender isEqualTo player}) exitWith {};

private _senderIsUav = (unitIsUAV _sender) || {[_sender] call MDU_fnc_isDrone};
private _senderSide = if (_senderIsUav) then {_sender getVariable ["mdu_ai_side", side group _sender]} else {side group _sender};
if (_senderSide isEqualTo sideUnknown || {_senderSide isEqualTo civilian}) then {
    _senderSide = [east, west, independent, civilian] param [getNumber (configOf _sender >> "side"), sideUnknown];
};
private _shareMode = missionNamespace getVariable ["mdu_detector_arShareMode", "SIDE"];
if (!_senderIsUav && {_shareMode == "SELF"}) exitWith {};
if (!_senderIsUav && {_shareMode == "GROUP"} && {group player != group _sender}) exitWith {};
if (side group player != _senderSide) exitWith {};

private _maxRange = if (_shareRangeOverride > 0) then {
    _shareRangeOverride max 50
} else {
    (missionNamespace getVariable ["mdu_detector_arShareRange", 500]) max 50
};
if ((player distance _sender) > _maxRange) exitWith {};

if (isNil "mdu_det_scnPings") then {
    mdu_det_scnPings = createHashMap;
};
if (isNil "mdu_det_arScoutPings") then {
    mdu_det_arScoutPings = [];
};

// Anti-wallhack realism: friendly Scout UAV ground contacts (INF / VEH) render as ephemeral ~9s STATIC
// last-known probability rings (anchored where last seen with +/-3.5m scatter), NEVER live moving wallhack diamonds!
if (_senderIsUav && {_cat in ["INF", "VEH"]}) exitWith {
    private _posASL = (getPosASL _drone) vectorAdd [(random 7) - 3.5, (random 7) - 3.5, 0];
    private _t0 = diag_tickTime;
    private _expS = _t0 + 9.0;
    // Deduplicate overlapping static pings within 18m
    private _existingIdx = mdu_det_arScoutPings findIf {((_x select 0) distance2D _posASL) < 18};
    if (_existingIdx >= 0) then {
        mdu_det_arScoutPings set [_existingIdx, [_posASL, _expS, _cat, _t0]];
    } else {
        if (count mdu_det_arScoutPings >= 8) then {mdu_det_arScoutPings deleteAt 0;};
        mdu_det_arScoutPings pushBack [_posASL, _expS, _cat, _t0];
    };
};

private _dKey = if (isMultiplayer) then {netId _drone} else {str _drone};
if (_dKey isEqualTo "" || {_dKey isEqualTo "0:0"}) then {_dKey = str _drone;};

private _dur = (_pingDur max 5);
private _exp = diag_tickTime + _dur;
mdu_det_scnPings set [_dKey, [_drone, _exp, _allyTag, _allyCol, _dispName, _roleTag, _cat]];

// Subtle tactical datalink chirp ONLY if receiver is actually wearing MDU AR Visor!
if ([player] call MDU_fnc_hasArGoggles) then {
    private _lastChirp = missionNamespace getVariable ["mdu_det_lastArShareSound", 0];
    if ((diag_tickTime - _lastChirp) >= 0.8) then {
        mdu_det_lastArShareSound = diag_tickTime;
        playSound "MDU_UI_Click";
    };
};
