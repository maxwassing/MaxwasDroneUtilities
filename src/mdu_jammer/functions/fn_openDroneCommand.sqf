/*
 * Author: Maxwa
 * Opens or closes the interactive MDU Drone Swarm Command Panel (Right Ctrl + O).
 * Captures the exact camera/Scout-UAV crosshair world coordinate BEFORE opening the dialog
 * so players viewing through a Scout Drone can command their swarm directly onto the crosshair!
 */

if (!hasInterface || {isNull player} || {!alive player}) exitWith {};

// Toggle closed if already open
if (!isNull (findDisplay 94707)) exitWith {
    closeDialog 0;
};

if !([player] call MDU_fnc_hasMduTerminal) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText "<t color='#FF6644'>MDU Drone Command Terminal required!</t><br/><t size='0.88' color='#CCCCCC'>Equip MDU_UavTerminal_B / _O / _I from the MDU Crate.</t>";
};

// Capture live crosshair world coordinate (works seamlessly from inside a Scout UAV turret/camera OR player optics!)
private _connUav = getConnectedUAV player;
private _camPosASL = AGLToASL (positionCameraToWorld [0, 0, 0]);
private _camEndASL = AGLToASL (positionCameraToWorld [0, 0, 2500]);
private _ignObj = if (!isNull _connUav) then {_connUav} else {player};
private _hits = lineIntersectsSurfaces [_camPosASL, _camEndASL, _ignObj, player, true, 1, "GEOM", "VIEW"];

private _crossASL = if !(_hits isEqualTo []) then {
    (_hits select 0) select 0
} else {
    private _sw = screenToWorld [0.5, 0.5];
    if (_sw isEqualTo [0, 0, 0] || {count _sw < 2}) then {
        getPosASL _ignObj
    } else {
        [_sw select 0, _sw select 1, getTerrainHeightASL _sw]
    }
};

mdu_cmd_camCrosshairASL = _crossASL;
mdu_cmd_camFromUav = !isNull _connUav;
if (isNil "mdu_cmd_uiAllSwarm") then {mdu_cmd_uiAllSwarm = true;};
if (isNil "mdu_cmd_targetMask") then {mdu_cmd_targetMask = [true, true, false, true, true];};

playSound "MDU_UI_Click";
createDialog "MDU_DroneCmd_Dialog";
