/*
 * Author: Maxwa
 * Returns true if the unit is wearing an MDU Sensor / Data-Relay Backpack.
 *
 * Arguments:
 * 0: Unit <OBJECT> (default: player)
 *
 * Return Value:
 * Wearing Sensor/Relay Backpack <BOOL>
 */

params [["_unit", player, [objNull]]];
if (isNull _unit) exitWith {false};

(toLower (backpack _unit)) in [
    "mdu_sensor_bag_black",
    "mdu_sensor_bag_wdl",
    "mdu_sensor_bag_mtp",
    "mdu_sensor_bag_eaf"
]
