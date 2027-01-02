/*
 * Author: Maxwa
 * AI Electronic Warfare (EW) Specialist — Counter-EW Direction-Finding & LAMBS/Drone Relay!
 * Sync to any AI soldier, EW vehicle, or fenAIS_moduleGroup via MDU: AI EW Specialist module.
 *
 * Behavior (runs strictly where _unit is local — Dedicated Server / HC safe):
 *   1) Passively listens for hostile RF emitters within _detectRange:
 *        - Active hostile Jammer Backpacks (LOW <= 220m, MED <= 380m, HIGH/OVERDRIVE <= 650m!)
 *        - Active hostile Static/Vehicle Jammers (up to 2.5x their jam radius)
 *        - Active hostile non-fiber RF drones (up to 75% of _detectRange)
 *   2) Relays confirmed RF fixes through MDU_fnc_aiShareIntel:
 *        - Shares target coordinates with nearby friendly AI squads via LAMBS Danger
 *          (lambs_main_fnc_doShareInformation) or vanilla reveal fallback!
 *        - Relays jammer operator positions to friendly AI UAV Operators & drones (Home-on-Jam!)
 *        - If a hostile jammer transmits continuously >= 12s and LAMBS WP artillery is available,
 *          requests counter-EW fire on the RF emitter fix (90s side cooldown).
 *   3) Stops permanently when killed or destroyed!
 *
 * Arguments:
 * 0: Specialist Unit or EW Vehicle <OBJECT>
 * 1: RF DF Detection Range (m) <NUMBER> (Default 650)
 * 2: Relay Radius (m) <NUMBER> (Default 900)
 * 3: Allow LAMBS Artillery Call on Sustained Jamming <BOOL> (Default true)
 */

params [
    ["_unit", objNull, [objNull]],
    ["_detectRange", 650, [0]],
    ["_relayRad", 900, [0]],
    ["_allowArty", true, [true]],
    ["_isHandoff", false, [false]]
];

if (isNull _unit || {!alive _unit}) exitWith {};
if (!local _unit) exitWith {
    [_unit, _detectRange, _relayRad, _allowArty, _isHandoff] remoteExecCall ["MDU_fnc_startEwSpecialist", _unit];
};
if (!_isHandoff && {_unit getVariable ["mdu_ew_specActive", false]} && {!(scriptDone (_unit getVariable ["mdu_ew_localScript", scriptNull]))}) exitWith {};

private _ewGen = (_unit getVariable ["mdu_ew_gen", 0]) + 1;
_unit setVariable ["mdu_ew_gen", _ewGen, false];
_unit setVariable ["mdu_ew_specActive", true, true];
_unit setVariable ["mdu_ew_specArgs", [_detectRange, _relayRad, _allowArty], true];

private _ewHdl = [_unit, _detectRange, _relayRad, _allowArty, _ewGen] spawn {
    params ["_u", "_detR", "_relR", "_arty", "_myEwGen"];

    private _side = side group _u;
    if (_side isEqualTo sideUnknown || {_side isEqualTo civilian}) then {
        _side = [east, west, independent, east] param [getNumber (configOf _u >> "side"), east];
    };
    private _dwell = createHashMap;
    private _handedOff = false;

    while {!isNull _u && {alive _u} && {_u getVariable ["mdu_ew_specActive", false]} && {(_u getVariable ["mdu_ew_gen", _myEwGen]) == _myEwGen}} do {
        if (!local _u) exitWith {
            _handedOff = true;
            private _a = _u getVariable ["mdu_ew_specArgs", [_detR, _relR, _arty]];
            [_u, _a select 0, _a select 1, _a select 2, true] remoteExecCall ["MDU_fnc_startEwSpecialist", _u];
        };

        private _uPos = getPosASL _u;
        private _bestEmitter = objNull;
        private _bestDist = 1e9;
        private _isJammerFix = false;

        // 1) Priority ESM: Detect active hostile RF Jammers (Backpacks + Static/Vehicle Jammers!)
        private _jams = [_u, _detR, true] call MDU_fnc_scanJammers;
        {
            _x params ["_jObj", "_jDist", "", "_jRad", "_jPwr"];
            // Power-scaled DF reach for backpack jammers: LOW 220m, MED 380m, HIGH/OVERDRIVE full _detR (650m+)!
            private _pwrCap = if (_jObj isKindOf "CAManBase") then {
                ([220, 380, _detR] param [_jPwr min 2, 380]) min _detR
            } else {
                ((_jRad * 2.5) max 300) min _detR
            };
            if (_jDist <= _pwrCap && {_jDist < _bestDist}) then {
                _bestDist = _jDist;
                _bestEmitter = _jObj;
                _isJammerFix = true;
            };
        } forEach _jams;

        // 2) Secondary ESM: Detect hostile non-fiber RF drones within 75% DF range
        if (isNull _bestEmitter) then {
            private _drones = [_u, (_detR * 0.75) max 200, true] call MDU_fnc_scanDrones;
            if !(_drones isEqualTo []) then {
                _bestEmitter = (_drones select 0) select 0;
                _bestDist = (_drones select 0) select 1;
            };
        };

        if (!isNull _bestEmitter && {alive _bestEmitter}) then {
            private _k = if (isMultiplayer) then {netId _bestEmitter} else {str _bestEmitter};
            private _prevSec = _dwell getOrDefault [_k, 0];
            private _newSec = _prevSec + 3.0;
            _dwell set [_k, _newSec];

            // Require >= 12s continuous transmission for counter-EW artillery call (rewards SMART / burst jamming!)
            private _canArtyNow = _arty && {_isJammerFix} && {_newSec >= 12};
            [_u, _side, _bestEmitter, _relR, _canArtyNow, if (_isJammerFix) then {"EW JAMMER"} else {""}] call MDU_fnc_aiShareIntel;

            if (missionNamespace getVariable ["mdu_ai_debugChat", false]) then {
                [format ["[MDU EW SPEC] %1 fixed hostile %2 at %3m (dwell %4s)", name _u, if (_isJammerFix) then {"JAMMER"} else {"RF DRONE"}, round _bestDist, round _newSec]] remoteExecCall ["MDU_fnc_debugChat", 0];
            };
        } else {
            // Decay dwell timers when enemy goes RF-silent (SMART mode works!)
            if (count _dwell > 0) then {
                private _drop = [];
                {
                    private _nv = _y - 3.0;
                    if (_nv <= 0) then {_drop pushBack _x;} else {_dwell set [_x, _nv];};
                } forEach _dwell;
                {_dwell deleteAt _x;} forEach _drop;
            };
        };

        private _nextTick = diag_tickTime + 3.0;
        waitUntil {
            sleep 0.4;
            diag_tickTime >= _nextTick ||
            {isNull _u} ||
            {!alive _u} ||
            {!(_u getVariable ["mdu_ew_specActive", false])} ||
            {!local _u}
        };
    };

    if (!isNull _u && {!_handedOff} && {(_u getVariable ["mdu_ew_gen", _myEwGen]) == _myEwGen}) then {
        _u setVariable ["mdu_ew_specActive", false, true];
    };
};
_unit setVariable ["mdu_ew_localScript", _ewHdl, false];
