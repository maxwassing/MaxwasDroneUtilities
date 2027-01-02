/*
 * Author: Maxwa
 * Provides instant visual feedback in Zeus when placing any MDU module.
 */

if (!hasInterface) exitWith {};

[
    {!isNull (getAssignedCuratorLogic player)},
    {
        private _curator = getAssignedCuratorLogic player;
        _curator addEventHandler ["CuratorObjectPlaced", {
            params ["", "_entity"];
            private _cls = typeOf _entity;
            if ((toLower _cls) find "mdu_module_" == 0) then {
                private _target = attachedTo _entity;
                private _tName = if (!isNull _target) then {
                    if (_target isKindOf "CAManBase") then {name _target} else {getText (configOf _target >> "displayName")}
                } else {"area"};

                private _msg = switch (_cls) do {
                    case "MDU_Module_GiveDetector":  {format ["MDU: EW/Detector gear given to %1", _tName]};
                    case "MDU_Module_FiberOptic":    {format ["MDU: Fiber-Optic state updated on %1", _tName]};
                    case "MDU_Module_RegisterDrone": {format ["MDU: Registered %1 as RF Drone", _tName]};
                    case "MDU_Module_StaticJammer":  {format ["MDU: RF Jammer active on %1", _tName]};
                    case "MDU_Module_DroneAI":       {format ["MDU: Drone AI assigned to %1", _tName]};
                    case "MDU_Module_UAVOperator":   {format ["MDU: UAV Operator activated on %1", _tName]};
                    case "MDU_Module_DroneSpawner":  {"MDU: Drone Swarm / Training Spawner activated"};
                    case "MDU_Module_DroneAlarm":    {format ["MDU: Static Drone Alarm armed on %1", _tName]};
                    case "MDU_Module_CRAM":          {format ["MDU: C-RAM Anti-Drone AI armed on %1", _tName]};
                    case "MDU_Module_EWSpecialist":  {format ["MDU: AI EW Specialist (Counter-EW) armed on %1", _tName]};
                    case "MDU_Module_LaserTurret":   {format ["MDU: HEL Anti-Drone Laser Turret armed on %1", _tName]};
                    case "MDU_Module_DroneNet":      {format ["MDU: Anti-Drone Net barrier registered on %1", _tName]};
                    default {""};
                };
                if (_msg != "") then {
                    [objNull, _msg] call BIS_fnc_showCuratorFeedbackMessage;
                };
            };
        }];
    }
] call CBA_fnc_waitUntilAndExecute;
