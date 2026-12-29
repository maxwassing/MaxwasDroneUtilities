// @check MDU-01 RD-1 Drone Detector HUD, CBA keybinds, RF scan & Fiber-Optic immunity on client
// @tags smoke core detector ui
// @timeout 90

private _lib = call skd_lib_mdu;
private _p1Pos = AGLToASL [2000, 2000, 0];

["place p1 and equip RD-1 Drone Detector", {
    ["p1", _p1Pos, 0] call skd_fnc_place;
    ["p1", {
        player addItem "MDU_DroneDetector";
        mdu_det_powerOn = true;
        mdu_det_audioLevel = 2;
        mdu_det_audioOn = true;
        mdu_det_hostileOnly = false;
        mdu_det_rangeIdx = 2; // 1000m
        true
    }] call skd_fnc_on;
}] call skd_fnc_step;

private _drones = ["spawn one RF drone and one Fiber-Optic drone", {
    private _rf = ["O_UAV_01_F", AGLToASL [2000, 2240, 45], east, false] call (_lib get "spawnAirDrone");
    private _fo = ["O_UAV_01_F", AGLToASL [2180, 2000, 45], east, true] call (_lib get "spawnAirDrone");
    [{
        params ["_list"];
        [_list] call ((call skd_lib_mdu) get "cleanupVehicles");
    }, [[_rf, _fo]]] call skd_fnc_cleanup;
    [_rf, _fo]
}] call skd_fnc_step;

_drones params ["_rfDrone", "_foDrone"];

["open RD-1 Radar HUD via real CBA keybind and verify render", {
    ["p1", "Maxwa's Drone Utilities", "mdu_toggle_hud"] call skd_fnc_pressKey;
    ["p1", { mdu_det_hudOpen }, "==", true, "HUD flag opens on p1", 5] call skd_fnc_expectOn;
    ["p1", { !isNull (uiNamespace getVariable ["MDU_Detector_HUD", displayNull]) }, "==", true, "MDU_Detector_HUD display renders on p1", 5] call skd_fnc_expectOn;
}] call skd_fnc_step;

["verify RF drone detected and Fiber-Optic drone hidden on p1", {
    ["p1", {
        params ["_rf"];
        (mdu_det_lastContacts findIf {(_x select 0) isEqualTo _rf}) >= 0
    }, "==", true, "p1 RD-1 detects RF drone", 10, [_rfDrone]] call skd_fnc_expectOn;

    ["p1", {
        params ["_fo"];
        (mdu_det_lastContacts findIf {(_x select 0) isEqualTo _fo}) < 0
    }, "==", true, "p1 RD-1 ignores Fiber-Optic drone", 5, [_foDrone]] call skd_fnc_expectOn;
}] call skd_fnc_step;

["cycle 3D detector audio levels (Full -> Half -> Off -> Full) via keybind", {
    ["p1", "Maxwa's Drone Utilities", "mdu_toggle_audio"] call skd_fnc_pressKey;
    ["p1", { mdu_det_audioLevel }, "==", 1, "audio drops to HALF (1)", 5] call skd_fnc_expectOn;

    ["p1", "Maxwa's Drone Utilities", "mdu_toggle_audio"] call skd_fnc_pressKey;
    ["p1", { mdu_det_audioLevel }, "==", 0, "audio drops to OFF (0)", 5] call skd_fnc_expectOn;

    ["p1", "Maxwa's Drone Utilities", "mdu_toggle_audio"] call skd_fnc_pressKey;
    ["p1", { mdu_det_audioLevel }, "==", 2, "audio returns to FULL (2)", 5] call skd_fnc_expectOn;
}] call skd_fnc_step;

["if ACE3 is loaded, toggle Radar HUD through ACE Self-Interaction menu", {
    private _hasAce = ["p1", { isClass (configFile >> "CfgPatches" >> "ace_interact_menu") }] call skd_fnc_on;
    ["ace_loaded", _hasAce] call skd_fnc_evidence;
    if (_hasAce) then {
        ["p1", "p1", ["ACE_SelfActions", "ACE_Equipment", "MDU_Detector_Root", "MDU_Det_HUD"]] call skd_fnc_useAceAction;
        ["p1", { mdu_det_hudOpen }, "==", false, "ACE self-action closed Radar HUD", 5] call skd_fnc_expectOn;
    } else {
        ["p1", "Maxwa's Drone Utilities", "mdu_toggle_hud"] call skd_fnc_pressKey;
        ["p1", { mdu_det_hudOpen }, "==", false, "CBA keybind closed Radar HUD", 5] call skd_fnc_expectOn;
    };
}] call skd_fnc_step;

[{
    if (mdu_det_hudOpen) then { [] call MDU_fnc_toggleHUD; };
    player removeItem "MDU_DroneDetector";
}, [], "p1"] call skd_fnc_cleanup;
