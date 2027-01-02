/*
 * Author: Maxwa
 * Unified zero-dependency intel sharing helper for MDU Scout Drones & AI EW Specialists.
 * Handles:
 *   1) Relaying spotted targets to friendly MDU AI drones & AI UAV Operators (Server/HC synced)
 *   2) Zero-dependency LAMBS Danger radio share (lambs_main_fnc_doShareInformation) + vanilla fallback
 *   3) Optional LAMBS WP artillery support call on confirmed ground/EW targets (90s side cooldown)
 *   4) Friendly Scout -> MDU C-UAS AR Visor 3D tag uplink (1500m, throttled to zero network spam!)
 *
 * Arguments:
 * 0: Sharer Object (Drone or EW Specialist unit) <OBJECT>
 * 1: Friendly Side <SIDE>
 * 2: Spotted Hostile Target <OBJECT>
 * 3: Relay Radius (m) <NUMBER>
 * 4: Allow Optional LAMBS Artillery Request <BOOL> (default false)
 * 5: Tag Override Label <STRING> (optional, e.g. "EW JAMMER")
 */

params [
    ["_sharer", objNull, [objNull]],
    ["_side", east, [east]],
    ["_target", objNull, [objNull]],
    ["_relayRad", 800, [0]],
    ["_allowArty", false, [false]],
    ["_tagOverride", "", [""]]
];

if (isNull _sharer || {!alive _sharer} || {isNull _target} || {!alive _target}) exitWith {};

private _now = time;

// 1) Relay to friendly MDU AI drones within radius (throttled per-drone when target unchanged -> ~80% less MP traffic!)
{
    if (
        !isNull _x &&
        {alive _x} &&
        {_x != _sharer} &&
        {_x getVariable ["mdu_ai_running", false]} &&
        {(_x getVariable ["mdu_ai_side", sideUnknown]) isEqualTo _side} &&
        {(_x distance2D _sharer) <= _relayRad}
    ) then {
        private _prev = _x getVariable ["mdu_ai_relayedTarget", [objNull, -999]];
        if (!((_prev select 0) isEqualTo _target) || {(_now - (_prev select 1)) >= 6.0}) then {
            _x setVariable ["mdu_ai_relayedTarget", [_target, _now], true];
        };
    };
} forEach allUnitsUAV;

// 2) Relay to friendly AI UAV Operators within radius (throttled when target unchanged)
{
    if (
        !isNull _x &&
        {alive _x} &&
        {_x != _sharer} &&
        {_x getVariable ["mdu_op_active", false]} &&
        {(side group _x) isEqualTo _side} &&
        {(_x distance2D _sharer) <= _relayRad}
    ) then {
        private _prevO = _x getVariable ["mdu_op_relayedTarget", [objNull, -999]];
        if (!((_prevO select 0) isEqualTo _target) || {(_now - (_prevO select 1)) >= 6.0}) then {
            _x setVariable ["mdu_op_relayedTarget", [_target, _now], true];
        };
    };
} forEach allUnits;

// 3) Zero-dependency LAMBS Danger radio share + vanilla group reveal fallback
private _sharerUnit = if (_sharer isKindOf "CAManBase") then {_sharer} else {driver _sharer};
if (isNull _sharerUnit || {!alive _sharerUnit}) then {
    _sharerUnit = (crew _sharer) param [0, objNull];
};

if (!isNull _sharerUnit && {alive _sharerUnit}) then {
    private _useLambs = missionNamespace getVariable ["mdu_ai_lambsIntegration", true];
    if (_useLambs && {!isNil "lambs_main_fnc_doShareInformation"}) then {
        // Reveal to sharer first so LAMBS shares accurate position & target identity
        (group _sharerUnit) reveal [_target, 3.6];
        [_sharerUnit, _target, _relayRad, false] call lambs_main_fnc_doShareInformation;
    } else {
        // Lightweight vanilla AI squad alert fallback (zero hard dependencies!)
        private _vanillaRad = (_relayRad * 0.65) min 600;
        {
            private _ldr = leader _x;
            if (
                !isNull _ldr &&
                {alive _ldr} &&
                {!isPlayer _ldr} &&
                {(side _x) isEqualTo _side} &&
                {(_ldr distance2D _sharer) <= _vanillaRad}
            ) then {
                _x reveal [_target, 3.2];
            };
        } forEach allGroups;
    };

    // Optional LAMBS WP artillery call on confirmed ground / EW emitter targets (strict 90s side cooldown)
    if (
        _allowArty &&
        {_useLambs} &&
        {missionNamespace getVariable ["mdu_ai_lambsArtillery", true]} &&
        {!(_target isKindOf "Air")} &&
        {!isNil "lambs_main_fnc_doCallArtillery"} &&
        {!isNil "lambs_wp_fnc_sideHasArtillery"}
    ) then {
        private _artyKey = format ["mdu_ai_lastArty_%1", _side];
        private _lastArty = missionNamespace getVariable [_artyKey, -999];
        if ((_now - _lastArty) >= 90) then {
            if ([_side, getPosASL _target] call lambs_wp_fnc_sideHasArtillery) then {
                missionNamespace setVariable [_artyKey, _now, true];
                [_sharerUnit, _target] call lambs_main_fnc_doCallArtillery;
            };
        };
    };
};

// 4) Friendly Scout / UCAV / Heavy Heli / Recon UGV -> MDU C-UAS AR Visor 3D Tag Uplink!
if (
    (missionNamespace getVariable ["mdu_ai_scoutArUplink", true]) &&
    {!isNil "MDU_fnc_receiveSharedArTag"} &&
    {(unitIsUAV _sharer) || {[_sharer] call MDU_fnc_isDrone}}
) then {
    private _uplinkMax = if (_sharer isKindOf "Plane" || {(_sharer isKindOf "Helicopter") && {(sizeOf (typeOf _sharer)) >= 8}}) then {3500} else {1500};
    // Only broadcast if at least one live player on _side is within uplink radius (zero wasted traffic on OPFOR-only AI!)
    private _hasFriendlyPlayers = (allPlayers findIf {
        !isNull _x && {alive _x} && {(side group _x) isEqualTo _side} && {(_x distance2D _sharer) <= _uplinkMax}
    }) >= 0;

    if (_hasFriendlyPlayers) then {
        private _lastUplink = _target getVariable ["mdu_ai_lastArUplink", -999];
        if ((diag_tickTime - _lastUplink) >= 12) then {
            _target setVariable ["mdu_ai_lastArUplink", diag_tickTime, false];

            private _tSide = side group _target;
            if (_tSide isEqualTo sideUnknown || {_tSide isEqualTo civilian}) then {
                _tSide = [east, west, independent, civilian] param [getNumber (configOf _target >> "side"), sideUnknown];
            };
            private _allyMeta = switch (_tSide) do {
                case east:        {["OPFOR",  [1.00, 0.34, 0.28, 1]]};
                case west:        {["BLUFOR", [0.36, 0.78, 1.00, 1]]};
                case independent: {["INDEP",  [0.36, 0.96, 0.52, 1]]};
                default           {["HOSTILE", [1.00, 0.42, 0.28, 1]]};
            };
            _allyMeta params ["_allyTag", "_allyCol"];

            private _dispName = if (_tagOverride != "") then {
                _tagOverride
            } else {
                private _dn = getText (configOf _target >> "displayName");
                if (_dn == "") then {_dn = typeOf _target;};
                if (count _dn > 18) then {_dn = _dn select [0, 18];};
                _dn
            };
            private _isDrn = (unitIsUAV _target) || {[_target] call MDU_fnc_isDrone};
            private _cat = if (_tagOverride == "EW JAMMER") then {
                "JAMMER"
            } else {
                if (_isDrn) then {[_target] call MDU_fnc_getDroneCategory} else {if (_target isKindOf "Air") then {"AIR"} else {if (_target isKindOf "CAManBase") then {"INF"} else {"VEH"}}}
            };
            private _roleTag = if (_cat == "JAMMER") then {"JAM"} else {if (_isDrn) then {"UAV"} else {_cat}};
            if (_cat == "JAMMER") then {_allyCol = [0.96, 0.32, 0.98, 1];};

            [_target, _sharer, _allyTag, _allyCol, _dispName, _roleTag, _cat, 24, _uplinkMax] remoteExecCall ["MDU_fnc_receiveSharedArTag", _side];
        };
    };
};
