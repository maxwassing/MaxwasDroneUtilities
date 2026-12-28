/*
 * Author: Maxwa
 * Places or refreshes a clean, silent, temporary tactical dot on the map & GPS/minimap
 * for friendly clients when a drone is scanned by the MDU Scanner Antenna.
 * Zero popup hints, zero chat spam, auto-deletes cleanly after 12 seconds!
 *
 * Arguments:
 * 0: Drone Object <OBJECT>
 * 1: Is Hostile <BOOL>
 * 2: Category ("FPV" | "DROPPER" | "UGV" | "AIR_UAV" | "FIXED_WING" | "STATIC") <STRING>
 * 3: Altitude AGL (m) <NUMBER>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_isHostile", true, [true]],
    ["_cat", "AIR_UAV", [""]],
    ["_altM", 0, [0]]
];

if (!hasInterface || {isNull _drone} || {!alive _drone}) exitWith {};
if !(missionNamespace getVariable ["mdu_detector_scannerMapMarkers", true]) exitWith {};

if (isNil "mdu_det_scnMarkers") then {
    mdu_det_scnMarkers = createHashMap;
};

private _idStr = if (isMultiplayer) then {netId _drone} else {str _drone};
if (_idStr isEqualTo "" || {_idStr isEqualTo "0:0"}) then {_idStr = str _drone;};
private _mrk = format ["mdu_scn_%1", _idStr];

private _pos = getPosATL _drone;
private _vel = velocity _drone;
private _spd = vectorMagnitude [_vel select 0, _vel select 1, 0];
private _moving = _spd > 2.5;

if (getMarkerType _mrk == "") then {
    createMarkerLocal [_mrk, _pos];
    _mrk setMarkerSizeLocal [0.55, 0.55];
    _mrk setMarkerAlphaLocal 0.85;
};

_mrk setMarkerPosLocal _pos;
if (_moving) then {
    private _moveDir = ((_vel select 0) atan2 (_vel select 1)) mod 360;
    if (_moveDir < 0) then {_moveDir = _moveDir + 360;};
    _mrk setMarkerTypeLocal "mil_triangle";
    _mrk setMarkerDirLocal _moveDir;
} else {
    _mrk setMarkerTypeLocal "mil_dot";
    _mrk setMarkerDirLocal 0;
};

_mrk setMarkerColorLocal (if (_isHostile) then {"ColorRed"} else {"ColorGreen"});

private _shortCat = switch (_cat) do {
    case "FPV":        {"FPV"};
    case "DROPPER":    {"DRP"};
    case "UGV":        {"UGV"};
    case "FIXED_WING": {"UAV"};
    default            {"UAV"};
};
private _lbl = if (_cat in ["UGV", "STATIC"]) then {
    _shortCat
} else {
    format ["%1 %2m", _shortCat, round _altM]
};
_mrk setMarkerTextLocal _lbl;

// Refresh expiry (12s silent TTL)
mdu_det_scnMarkers set [_mrk, [_drone, diag_tickTime + 12]];

// Start lightweight auto-cleanup PFH only while at least 1 scanner marker exists
if !(missionNamespace getVariable ["mdu_det_scnPruneActive", false]) then {
    mdu_det_scnPruneActive = true;
    [
        {
            params ["", "_pfhId"];
            private _now = diag_tickTime;
            private _toDel = [];
            {
                _y params ["_obj", "_exp"];
                if (_now >= _exp || {isNull _obj} || {!alive _obj}) then {
                    deleteMarkerLocal _x;
                    _toDel pushBack _x;
                };
            } forEach mdu_det_scnMarkers;
            {mdu_det_scnMarkers deleteAt _x;} forEach _toDel;

            if (count mdu_det_scnMarkers == 0) then {
                mdu_det_scnPruneActive = false;
                [_pfhId] call CBA_fnc_removePerFrameHandler;
            };
        },
        1.5
    ] call CBA_fnc_addPerFrameHandler;
};
