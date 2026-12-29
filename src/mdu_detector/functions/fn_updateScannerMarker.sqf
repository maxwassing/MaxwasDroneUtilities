/*
 * Author: Maxwa
 * Places or refreshes a clean, silent, temporary tactical dot on YOUR own map & GPS/minimap
 * (100% client-side — never broadcasts to teammates) when a drone is scanned or pinged
 * by the MDU Scanner Antenna. Zero popup hints, auto-deletes cleanly after 15 seconds!
 *
 * Arguments:
 * 0: Drone Object <OBJECT>
 * 1: Is Hostile <BOOL>
 * 2: Category ("FPV" | "DROPPER" | "UGV" | "AIR_UAV" | "FIXED_WING" | "STATIC") <STRING>
 * 3: Altitude AGL (m) <NUMBER>
 * 4: Optional Display Name <STRING>
 * 5: Optional Alliance Tag ("OPFOR" | "BLUFOR" | "INDEP" | "CIVIL") <STRING>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_isHostile", true, [true]],
    ["_cat", "AIR_UAV", [""]],
    ["_altM", 0, [0]],
    ["_dispName", "", [""]],
    ["_allyTag", "", [""]],
    ["_ttl", 15, [0]]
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
    _mrk setMarkerSizeLocal [0.58, 0.58];
    _mrk setMarkerAlphaLocal 0.88;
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

private _mCol = switch (_allyTag) do {
    case "OPFOR":  {"ColorRed"};
    case "BLUFOR": {"ColorBlue"};
    case "INDEP":  {"ColorGreen"};
    case "CIVIL":  {"ColorWhite"};
    default        {if (_isHostile) then {"ColorRed"} else {"ColorGreen"}};
};
_mrk setMarkerColorLocal _mCol;

private _shortCat = switch (_cat) do {
    case "FPV":        {"FPV"};
    case "DROPPER":    {"DRP"};
    case "UGV":        {"UGV"};
    case "FIXED_WING": {"UAV"};
    default            {"UAV"};
};
private _nameTxt = if (_dispName != "") then {_dispName} else {_shortCat};
private _lbl = if (_cat in ["UGV", "STATIC"]) then {
    _nameTxt
} else {
    format ["%1 %2m", _nameTxt, round _altM]
};
_mrk setMarkerTextLocal _lbl;

// Refresh expiry (never shorten an active longer RF Ping TTL during passive scan ticks!)
private _newExp = diag_tickTime + (_ttl max 5);
private _prev = mdu_det_scnMarkers getOrDefault [_mrk, [objNull, 0]];
private _keepExp = _newExp max (_prev select 1);
mdu_det_scnMarkers set [_mrk, [_drone, _keepExp]];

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
