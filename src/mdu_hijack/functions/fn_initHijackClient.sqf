/*
 * Author: Maxwa
 * Client initialization for optional Drone Hijacking module.
 */

if (!hasInterface) exitWith {};
if (missionNamespace getVariable ["mdu_hijack_clientInitDone", false]) exitWith {};
mdu_hijack_clientInitDone = true;

mdu_hijack_inProgress   = false;
mdu_hijack_esdTarget    = objNull;
mdu_hijack_esdProgress  = 0;
mdu_hijack_lastSound    = 0;

// Ensure shared ESD mode variable exists even if mdu_jammer.pbo is not loaded!
if (isNil "mdu_jam_esdMode") then {mdu_jam_esdMode = "HIJACK";};
if (isNil "mdu_jam_esdFireDown") then {
    mdu_jam_esdFireDown = false;
    [
        {!isNull (findDisplay 46)},
        {
            private _disp = findDisplay 46;
            _disp displayAddEventHandler ["MouseButtonDown", {
                params ["", "_btn"];
                if (_btn == 0 && {!visibleMap} && {!dialog} && {alive player} && {[currentWeapon player] call MDU_fnc_isEwGun}) then {
                    mdu_jam_esdFireDown = true;
                };
                false
            }];
            _disp displayAddEventHandler ["MouseButtonUp", {
                params ["", "_btn"];
                if (_btn == 0) then {mdu_jam_esdFireDown = false;};
                false
            }];
        }
    ] call CBA_fnc_waitUntilAndExecute;
};

[] call MDU_fnc_setupHijackActions;

// 6.6 Hz handler for Spectrum Device HIJACKER mode (matches Jammer HUD tick)
[
    {[] call MDU_fnc_updateEsdHijack;},
    0.15
] call CBA_fnc_addPerFrameHandler;
