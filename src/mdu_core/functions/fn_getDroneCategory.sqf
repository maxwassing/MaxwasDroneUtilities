/*
 * Author: Maxwa
 * Categorizes a drone/UGV for iconography, camera offset, and RF band assignment.
 *
 * Arguments:
 * 0: Drone <OBJECT>
 *
 * Return Value:
 * <STRING> One of: "FPV", "DROPPER", "UGV", "FIXED_WING", "STATIC", "AIR_UAV"
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh) exitWith {"AIR_UAV"};

private _override = _veh getVariable ["mdu_category", ""];
if (_override != "") exitWith {_override};

if (_veh isKindOf "StaticWeapon") exitWith {"STATIC"};
if (_veh isKindOf "LandVehicle" || {_veh isKindOf "Ship"}) exitWith {"UGV"};

private _typeL = toLower (typeOf _veh);

if (
    _typeL find "crocus" >= 0 ||
    {_typeL find "fpv" >= 0} ||
    {_typeL find "kamikaze" >= 0} ||
    {_typeL find "loiter" >= 0}
) exitWith {"FPV"};

if (
    _typeL find "ied" >= 0 ||
    {_typeL find "tura" >= 0} ||
    {_typeL find "dropper" >= 0} ||
    {_typeL find "bomber" >= 0} ||
    {_typeL find "uav_06" >= 0}
) exitWith {"DROPPER"};

if (_veh isKindOf "Plane") exitWith {"FIXED_WING"};

"AIR_UAV"
