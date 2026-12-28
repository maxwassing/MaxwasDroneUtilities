/*
 * Author: Maxwa
 * Registers ACE3 Self-Interaction actions when ACE3 is loaded,
 * or falls back cleanly to standard Arma scroll actions when running standalone with CBA3 only.
 */

if (!hasInterface) exitWith {};

MDU_fnc_addVanillaAction = {
    params [["_unit", objNull, [objNull]]];
    if (isNull _unit) exitWith {};
    if (_unit getVariable ["mdu_vanillaActionAdded", false]) exitWith {};
    _unit setVariable ["mdu_vanillaActionAdded", true];

    _unit addAction [
        "<t color='#55EE88'>MDU Drone Detector | Open Panel</t>",
        {[] call MDU_fnc_toggleInteractive;},
        nil,
        0.5,
        false,
        true,
        "",
        "[] call MDU_fnc_hasDetector"
    ];
};

if (isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) then {
    private _root = [
        "MDU_Detector_Root",
        "Drone Detector (RD-1)",
        "\A3\Weapons_F\Data\UI\gear_item_gps_ca.paa",
        {[] call MDU_fnc_toggleHUD;},
        {[] call MDU_fnc_hasDetector}
    ] call ace_interact_menu_fnc_createAction;

    ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment"], _root, true] call ace_interact_menu_fnc_addActionToClass;

    private _actions = [
        ["MDU_Det_HUD",   "Toggle Radar HUD",               {[] call MDU_fnc_toggleHUD;},         {[] call MDU_fnc_hasDetector}],
        ["MDU_Det_Menu",  "Open Clickable Panel",           {[] call MDU_fnc_toggleInteractive;}, {[] call MDU_fnc_hasDetector}],
        ["MDU_Det_Audio", "Toggle 3D Beeps (Mute/Unmute)",  {[] call MDU_fnc_toggleAudio;},       {[] call MDU_fnc_hasDetector}],
        ["MDU_Det_Power", "Toggle Detector Power",          {[] call MDU_fnc_togglePower;},       {[] call MDU_fnc_hasDetector}],
        ["MDU_Det_Cam",   "Toggle Live Camera (PiP)",       {[] call MDU_fnc_toggleCam;},         {[] call MDU_fnc_hasDetector && {missionNamespace getVariable ["mdu_detector_allowCameraIntercept", true]}}]
    ];

    {
        _x params ["_id", "_title", "_code", "_cond"];
        private _act = [_id, _title, "", _code, _cond] call ace_interact_menu_fnc_createAction;
        ["CAManBase", 1, ["ACE_SelfActions", "ACE_Equipment", "MDU_Detector_Root"], _act, true] call ace_interact_menu_fnc_addActionToClass;
    } forEach _actions;
} else {
    [
        {!isNull player},
        {
            [player] call MDU_fnc_addVanillaAction;
            player addEventHandler ["Respawn", {
                params ["_newUnit"];
                [_newUnit] call MDU_fnc_addVanillaAction;
            }];
        }
    ] call CBA_fnc_waitUntilAndExecute;
};
