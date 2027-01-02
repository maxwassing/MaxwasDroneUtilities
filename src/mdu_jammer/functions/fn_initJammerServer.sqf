/*
 * Author: Maxwa
 * Server-side RF Jamming Bubble supervisor.
 * Monitors all active Jammer Backpacks and Static/Vehicle Jammers and disrupts
 * any active RF drones & UGVs (respecting Fiber-Optic immunity & friendly toggle).
 */

if (!isServer) exitWith {};
if (missionNamespace getVariable ["mdu_jammer_serverInitDone", false]) exitWith {};
mdu_jammer_serverInitDone = true;

if (isNil "mdu_jammer_staticSources") then {
    mdu_jammer_staticSources = [];
};

// Clean CBA class EH (avoids CBA XEH warning on MDU_Box_EW)
["MDU_Box_EW", "init", {_this call MDU_fnc_fillEwCrate;}, true, [], true] call CBA_fnc_addClassEventHandler;

[
    {
        if !(missionNamespace getVariable ["mdu_jammer_enabled", true]) exitWith {};

        // 1) Collect all active jammer sources: [object, posASL, radius, side]
        private _sources = [];

        // Collect active player Jammer Backpacks (allPlayers is 5-10x lighter than allUnits on large clan servers!)
        {
            if (!isNull _x && {alive _x} && {lifeState _x != "INCAPACITATED"}) then {
                private _st = _x getVariable ["mdu_jammerState", [false, 0, 0]];
                if (_st param [0, false]) then {
                    private _rad = _st param [1, 100];
                    if (_rad > 0) then {
                        _sources pushBack [_x, getPosASL _x, _rad, side group _x];
                    };
                };
            };
        } forEach allPlayers;

        // Prune dead/null static jammers and HEL laser turrets (sync publicVariable ONLY when entries are actually removed!)
        private _staticBefore = count mdu_jammer_staticSources;
        mdu_jammer_staticSources = mdu_jammer_staticSources select {!isNull _x && {alive _x}};
        if ((count mdu_jammer_staticSources) != _staticBefore) then {
            publicVariable "mdu_jammer_staticSources";
        };
        if (!isNil "mdu_laser_turretSources") then {
            private _helBefore = count mdu_laser_turretSources;
            mdu_laser_turretSources = mdu_laser_turretSources select {!isNull _x && {alive _x}};
            if ((count mdu_laser_turretSources) != _helBefore) then {
                publicVariable "mdu_laser_turretSources";
            };
        };
        {
            private _st = _x getVariable ["mdu_jammerState", [false, 0, 1]];
            if (_st param [0, false]) then {
                private _rad = _st param [1, 120];
                private _side = _x getVariable ["mdu_jammerSide", side group _x];
                if (_rad > 0) then {
                    _sources pushBack [_x, getPosASL _x, _rad, _side];
                };
            };
        } forEach mdu_jammer_staticSources;

        if (_sources isEqualTo []) exitWith {};

        // 2) Scan all active RF drones & UGVs
        private _affectFriendly = missionNamespace getVariable ["mdu_jammer_affectFriendly", true];
        private _candidates = +allUnitsUAV;
        private _extra = missionNamespace getVariable ["mdu_core_extraParsed", []];
        if !(_extra isEqualTo []) then {
            {
                if (alive _x && {(toLower (typeOf _x)) in _extra}) then {
                    _candidates pushBackUnique _x;
                };
            } forEach vehicles;
        };

        {
            private _drone = _x;
            if (
                !isNull _drone &&
                {alive _drone} &&
                {!(_drone getVariable ["mdu_jammed", false])} &&
                {[_drone] call MDU_fnc_isDrone} &&
                {!([_drone] call MDU_fnc_isFiberOptic)} &&
                {[_drone] call MDU_fnc_isDroneActive}
            ) then {
                private _dPos = getPosASL _drone;
                private _dSide = side group _drone;
                if (_dSide isEqualTo sideUnknown || {_dSide isEqualTo civilian}) then {
                    _dSide = [east, west, independent, civilian] param [getNumber (configOf _drone >> "side"), sideUnknown];
                };

                private _maxStrength = 0;
                private _bestSrc = objNull;

                {
                    _x params ["_srcObj", "_srcPos", "_rad", "_srcSide"];
                    if (_srcObj != _drone) then {
                        private _dist = _dPos distance _srcPos;
                        if (_dist <= _rad) then {
                            private _isEnemy = [_srcSide, _dSide] call BIS_fnc_sideIsEnemy;
                            if (_affectFriendly || {_isEnemy}) then {
                                // Stronger closer to jammer center (0.55 at rim -> 1.45 near core)
                                private _s = 0.55 + (0.90 * (1 - (_dist / (_rad max 1))));
                                if (_s > _maxStrength) then {
                                    _maxStrength = _s;
                                    _bestSrc = _srcObj;
                                };
                            };
                        };
                    };
                } forEach _sources;

                private _meter = _drone getVariable ["mdu_jamMeter", 0];
                if (_maxStrength > 0) then {
                    _meter = _meter + (_maxStrength * 0.40);
                    _drone setVariable ["mdu_jamMeter", _meter];
                    if (_meter >= 1.0) then {
                        if ((diag_tickTime - (_drone getVariable ["mdu_jamSentAt", -10])) >= 1.5) then {
                            _drone setVariable ["mdu_jamSentAt", diag_tickTime];
                            _drone setVariable ["mdu_jamMeter", 0];
                            private _eff = missionNamespace getVariable ["mdu_jammer_defaultEffect", "IMPACT"];
                            [_drone, _bestSrc, "BUBBLE", _eff] remoteExecCall ["MDU_fnc_jamDroneLocal", _drone];
                        };
                    } else {
                        // Progressive PvP RF interference overlay while human pilot is linked/piloting inside hostile jammer bubble!
                        if (_meter >= 0.25) then {
                            {
                                [_drone, _meter min 0.99, "INTERFERENCE", "BUBBLE"] remoteExecCall ["MDU_fnc_onJamInterference", _x];
                            } forEach ([_drone] call MDU_fnc_getUavOperators);
                        };
                    };
                } else {
                    if (_meter > 0) then {
                        _drone setVariable ["mdu_jamMeter", (_meter - 0.18) max 0];
                    };
                };
            };
        } forEach _candidates;
    },
    0.40
] call CBA_fnc_addPerFrameHandler;
