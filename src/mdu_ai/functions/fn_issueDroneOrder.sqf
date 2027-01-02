/*
 * Author: Maxwa
 * Server/Owner-local executor for MDU Drone Command Terminal orders (single drone OR entire friendly/hijacked swarm!).
 * Cleanly enforces side ownership, clears mdu_hijacked/mdu_ai_stop when re-tasking captured swarms,
 * supports 5-category Target Filter Checkmarks (SET_MASK) and Hard Strike (STRIKE_HARD: fly to coordinate
 * first, sweep for matching targets, and hover tightly on station if empty!).
 *
 * Arguments:
 * 0: Drone Object or Array of Drones <OBJECT|ARRAY>
 * 1: Order ("ESCORT", "INTERCEPT_AIR", "STRIKE", "STRIKE_HARD", "INTERCEPT_TAG", "GUARD", "HOLD_FIRE", "MANUAL", "SET_MASK") <STRING>
 * 2: Commander Unit <OBJECT>
 * 3: Order Param (ASL Pos for STRIKE/STRIKE_HARD, Target Object for INTERCEPT_TAG, 5-bool Array for SET_MASK, or objNull) <ANY>
 */

params [
    ["_dronesIn", [], [objNull, []]],
    ["_order", "ESCORT", [""]],
    ["_commander", objNull, [objNull]],
    ["_param", objNull]
];

private _list = if (_dronesIn isEqualType []) then {_dronesIn} else {[_dronesIn]};
if (_list isEqualTo [] || {isNull _commander}) exitWith {};

private _cmdSide = side group _commander;
private _ordU = toUpper _order;
// Only broadcast public setVariable when value is unset or actually changed (cuts MP packet bursts on large swarms by ~65%!)
private _setPub = {
    params ["_o", "_k", "_v"];
    private _cur = _o getVariable _k;
    if (isNil "_cur" || {!(_cur isEqualTo _v)}) then {
        _o setVariable [_k, _v, true];
    };
};

{
    private _drone = _x;
    if (!isNull _drone && {alive _drone} && {!(_drone getVariable ["mdu_jammed", false])}) then {
        // Locality hop: always run on the machine that owns the drone (Dedicated Server, HC, or Client!)
        if (!local _drone) then {
            [_drone, _ordU, _commander, _param] remoteExecCall ["MDU_fnc_issueDroneOrder", _drone];
        } else {
            // Security check: only command drones belonging to commander's side
            private _dSide = side group _drone;
            if (_dSide isEqualTo sideUnknown || {_dSide isEqualTo civilian}) then {
                _dSide = [east, west, independent, civilian] param [getNumber (configOf _drone >> "side"), sideUnknown];
            };
            if (_dSide isEqualTo _cmdSide) then {
                if (_ordU == "SET_MASK") then {
                    if (_param isEqualType [] && {count _param >= 5}) then {
                        [_drone, "mdu_ai_targetMask", +_param] call _setPub;
                    };
                } else {
                if (_ordU == "MANUAL") then {
                    [_drone, "mdu_ai_stop", true] call _setPub;
                    [_drone, "mdu_ai_running", false] call _setPub;
                    [_drone, "mdu_ai_order", "MANUAL"] call _setPub;
                    [_drone, "mdu_ai_followObj", objNull] call _setPub;
                    [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                } else {
                    if (_ordU == "HOLD_FIRE") then {
                        private _curHf = _drone getVariable ["mdu_ai_holdFire", false];
                        _drone setVariable ["mdu_ai_holdFire", !_curHf, true];
                    } else {
                        // Allow hijacked or idle drones to accept fresh friendly autonomous orders!
                        [_drone, "mdu_hijacked", false] call _setPub;
                        [_drone, "mdu_ai_stop", false] call _setPub;
                        [_drone, "mdu_ai_alwaysActive", true] call _setPub;
                        [_drone, "mdu_ai_holdFire", false] call _setPub;
                        [_drone, "mdu_ai_side", _dSide] call _setPub;
                        // Bump order generation so running AI loops IMMEDIATELY drop any stale target & obey on frame 0!
                        _drone setVariable ["mdu_ai_orderGen", (_drone getVariable ["mdu_ai_orderGen", 0]) + 1, true];

                        private _wantStyle = "AUTO";
                        private _wantFilter = "ALL";
                        private _wantAnchor = getPosASL _drone;
                        private _wantRad = 160;
                        private _needRestart = false;
                        private _isPlaneD = _drone isKindOf "Plane";
                        private _isHeavyHeliD = (_drone isKindOf "Helicopter") && {(sizeOf (typeOf _drone)) >= 8};
                        private _isSurfaceD = (_drone isKindOf "LandVehicle") || {_drone isKindOf "Ship"};
                        private _isLargePlatform = _isPlaneD || _isHeavyHeliD || _isSurfaceD;

                        // Reset platform CAP mode on non-CAP orders so UCAVs/UGVs return to normal target engagement!
                        if !(_ordU in ["INTERCEPT_AIR", "INTERCEPT_TAG"]) then {
                            if (_isPlaneD) then {[_drone, "mdu_ai_fwMode", "STRIKE"] call _setPub;};
                            if (_isHeavyHeliD) then {[_drone, "mdu_ai_hhMode", "CAS"] call _setPub;};
                            if (_isSurfaceD) then {[_drone, "mdu_ai_ugvMode", "AUTO"] call _setPub;};
                        };

                        switch (_ordU) do {
                            case "ESCORT": {
                                [_drone, "mdu_ai_order", "ESCORT"] call _setPub;
                                [_drone, "mdu_ai_followObj", _commander] call _setPub;
                                [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                                _wantAnchor = getPosASL _commander;
                                _wantRad = if (_isPlaneD) then {620} else {if (_isHeavyHeliD) then {220} else {80}};
                            };
                            case "INTERCEPT_AIR": {
                                [_drone, "mdu_ai_order", "ESCORT"] call _setPub;
                                [_drone, "mdu_ai_followObj", _commander] call _setPub;
                                [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                                _wantFilter = "AIR";
                                _wantAnchor = getPosASL _commander;
                                if (_isPlaneD) then {
                                    [_drone, "mdu_ai_fwMode", "CAP"] call _setPub;
                                    _wantStyle = "FIXED_WING";
                                    _wantRad = 650;
                                } else {
                                    if (_isHeavyHeliD) then {
                                        [_drone, "mdu_ai_hhMode", "CAP"] call _setPub;
                                        _wantStyle = "HEAVY_HELI";
                                        _wantRad = 240;
                                    } else {
                                        if (_isSurfaceD) then {
                                            [_drone, "mdu_ai_ugvMode", "CAP"] call _setPub;
                                            _wantStyle = "UGV_HUNTER";
                                            _wantRad = 80;
                                        } else {
                                            _wantStyle = "INTERCEPTOR";
                                            _wantRad = 85;
                                            // If already running a different style, cleanly restart into INTERCEPTOR via token!
                                            if ((_drone getVariable ["mdu_ai_running", false]) && {(_drone getVariable ["mdu_ai_style", ""]) != "INTERCEPTOR"}) then {
                                                _needRestart = true;
                                            };
                                        };
                                    };
                                };
                            };
                            case "STRIKE": {
                                private _sPos = if (_param isEqualType [] && {count _param >= 2}) then {
                                    if (count _param >= 3) then {_param} else {[_param select 0, _param select 1, getTerrainHeightASL _param]}
                                } else {
                                    getPosASL _commander
                                };
                                [_drone, "mdu_ai_order", "STRIKE"] call _setPub;
                                _drone setVariable ["mdu_ai_strikePos", _sPos, true];
                                _drone setVariable ["mdu_ai_strikeArrived", false, false];
                                [_drone, "mdu_ai_followObj", objNull] call _setPub;
                                [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                                _wantAnchor = _sPos;
                                _wantRad = if (_isPlaneD) then {600} else {if (_isHeavyHeliD) then {240} else {140}};
                            };
                            case "STRIKE_HARD": {
                                private _sPos = if (_param isEqualType [] && {count _param >= 2}) then {
                                    if (count _param >= 3) then {_param} else {[_param select 0, _param select 1, getTerrainHeightASL _param]}
                                } else {
                                    getPosASL _commander
                                };
                                [_drone, "mdu_ai_order", "STRIKE_HARD"] call _setPub;
                                _drone setVariable ["mdu_ai_strikePos", _sPos, true];
                                _drone setVariable ["mdu_ai_strikeArrived", false, false];
                                [_drone, "mdu_ai_followObj", objNull] call _setPub;
                                [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                                _wantAnchor = _sPos;
                                _wantRad = if (_isPlaneD) then {580} else {if (_isHeavyHeliD) then {200} else {24}};
                            };
                            case "INTERCEPT_TAG": {
                                if (_param isEqualType objNull && {!isNull _param} && {alive _param}) then {
                                    [_drone, "mdu_ai_forceTarget", _param] call _setPub;
                                    [_drone, "mdu_ai_order", "STRIKE"] call _setPub;
                                    _drone setVariable ["mdu_ai_strikePos", getPosASL _param, true];
                                    _wantAnchor = getPosASL _param;
                                    if (_param isKindOf "Air" && {!_isLargePlatform}) then {
                                        _wantStyle = "INTERCEPTOR";
                                        _wantFilter = "AIR";
                                        if ((_drone getVariable ["mdu_ai_running", false]) && {(_drone getVariable ["mdu_ai_style", ""]) != "INTERCEPTOR"}) then {
                                            _needRestart = true;
                                        };
                                    };
                                    if (_param isKindOf "Air" && {_isPlaneD}) then {[_drone, "mdu_ai_fwMode", "CAP"] call _setPub;};
                                    if (_param isKindOf "Air" && {_isHeavyHeliD}) then {[_drone, "mdu_ai_hhMode", "CAP"] call _setPub;};
                                    if (_param isKindOf "Air" && {_isSurfaceD}) then {[_drone, "mdu_ai_ugvMode", "CAP"] call _setPub;};
                                };
                            };
                            case "GUARD": {
                                [_drone, "mdu_ai_order", "GUARD"] call _setPub;
                                _drone setVariable ["mdu_ai_home", getPosASL _drone, true];
                                [_drone, "mdu_ai_followObj", objNull] call _setPub;
                                [_drone, "mdu_ai_forceTarget", objNull] call _setPub;
                                _wantAnchor = getPosASL _drone;
                                _wantRad = if (_isPlaneD) then {620} else {if (_isHeavyHeliD) then {240} else {150}};
                            };
                        };

                        if (_needRestart || {!(_drone getVariable ["mdu_ai_running", false])}) then {
                            if (_drone isKindOf "Air" && {!isEngineOn _drone}) then {_drone engineOn true;};
                            private _isBunker = _drone getVariable ["mdu_ai_bunkerBuster", false];
                            private _usePay = if (_isBunker) then {1} else {4};
                            private _useAmmo = if (_isBunker) then {"MDU_BUNKER_14KG"} else {"G_40mm_HE"};
                            // Token-safe restart: fn_startDroneAI increments mdu_ai_runToken so any old loop exits cleanly
                            // without ever clobbering mdu_ai_running on the newly started loop!
                            [_drone, _wantStyle, [_wantAnchor, _wantRad, 0, _usePay, _useAmmo, _wantFilter], _needRestart] call MDU_fnc_startDroneAI;
                        };
                    };
                };
                };
            };
        };
    };
} forEach _list;
