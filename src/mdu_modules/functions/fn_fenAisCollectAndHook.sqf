/*
 * Author: Maxwa
 * Shared Eden/Zeus target collector + seamless fenAIS (fenAIS_moduleGroup) bridge.
 *
 * Allows any MDU module (DroneAI, UAVOperator, FiberOptic, RegisterDrone, StaticJammer)
 * to be synced EITHER:
 *   1) Directly to a fenAIS_moduleGroup module (applies to every drone/unit in that AIS group!)
 *   2) To drones/units that are ALSO synced to a fenAIS_moduleGroup
 *   3) To normal Eden units or Zeus targets (non-fenAIS -> returned for immediate execution)
 *
 * When a target's group is managed by fenAIS, injects an "exec:" callback into fen_ais_group
 * so MDU automatically applies to the freshly spawned units whenever fenAIS spawns (or respawns!)
 * the location — regardless of whether MDU or fenAIS_moduleGroup initialized first.
 *
 * Arguments:
 * 0: Module Logic <OBJECT>
 * 1: Module _units array <ARRAY>
 * 2: Action Type <STRING> ("DRONE_AI" | "UAV_OP" | "FIBER_OPTIC" | "REGISTER_DRONE" | "STATIC_JAMMER")
 * 3: Serialized Action Payload <ARRAY>
 * 4: Fallback nearEntities classes (for Zeus ground drop) <ARRAY>
 * 5: Fallback search radius <NUMBER>
 *
 * Return Value:
 * Immediate non-fenAIS targets <ARRAY>
 */

params [
    ["_logic", objNull, [objNull]],
    ["_units", [], [[]]],
    ["_actionType", "", [""]],
    ["_payload", [], [[]]],
    ["_nearKinds", [], [[]]],
    ["_nearRad", 10, [0]]
];

private _rawTargets = +_units;
private _attached = attachedTo _logic;
if (!isNull _attached) then {
    _rawTargets pushBackUnique _attached;
};

// Detect if MDU module was synced directly to one or more fenAIS_moduleGroup modules
private _forcedFenTargets = [];
{
    if ((toLower (typeOf _x)) == "fenais_modulegroup") then {
        {
            if (!(_x isKindOf "Logic")) then {
                _rawTargets pushBackUnique _x;
                _forcedFenTargets pushBackUnique _x;
            };
        } forEach (synchronizedObjects _x);
    };
} forEach (synchronizedObjects _logic);

// Zeus ground-drop fallback when nothing was synced or attached
if (_rawTargets isEqualTo [] && {!(_nearKinds isEqualTo [])}) then {
    private _near = (getPosATL _logic) nearEntities [_nearKinds, _nearRad];
    if (count _near > 0) then {
        _rawTargets pushBack (_near select 0);
    };
};

private _fenActive = (!isNil "fenAIS_fnc_init") && {(count (allMissionObjects "fenAIS_moduleCreateLocation")) > 0};
if (!_fenActive) exitWith {_rawTargets};

private _immediate = [];
private _hookedGroups = [];

{
    private _obj = _x;
    if (!isNull _obj) then {
        private _grp = if (_obj isKindOf "CAManBase") then {
            group _obj
        } else {
            private _crew = crew _obj;
            if (count _crew > 0) then {group (_crew select 0)} else {grpNull}
        };

        private _isFen = false;
        if (!isNull _grp) then {
            _isFen = (_obj in _forcedFenTargets) ||
                {(typeName (_grp getVariable ["fen_ais_group", ""]) != "STRING")} ||
                {((units _grp) findIf {
                    private _u = _x;
                    private _v = vehicle _u;
                    ((synchronizedObjects _u) findIf {(toLower (typeOf _x)) == "fenais_modulegroup"}) >= 0 ||
                    {(_v != _u) && {((synchronizedObjects _v) findIf {(toLower (typeOf _x)) == "fenais_modulegroup"}) >= 0}}
                }) >= 0};
        };

        if (_isFen) then {
            if !(_grp in _hookedGroups) then {
                _hookedGroups pushBack _grp;

                // Append MDU spawn callback to fen_ais_group (compatible with fn_group.sqf in either init order!)
                private _execStr = format ["[%%1, %1, %2] call MDU_fnc_fenAisOnSpawnGroup;", str _actionType, str _payload];
                private _curOpt = _grp getVariable ["fen_ais_group", ""];
                private _newOpt = if (typeName _curOpt == "ARRAY") then {
                    +_curOpt
                } else {
                    []
                };
                _newOpt pushBack "exec:";
                _newOpt pushBack _execStr;
                _grp setVariable ["fen_ais_group", _newOpt, true];
            };
        } else {
            _immediate pushBack _obj;
        };
    };
} forEach _rawTargets;

_immediate
