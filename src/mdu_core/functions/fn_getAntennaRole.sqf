/*
 * Author: Maxwa
 * Maps an attached muzzle antenna classname to its MDU Electronic Warfare role.
 *
 * Arguments:
 * 0: Muzzle Antenna Classname <STRING>
 *
 * Return Value:
 * <STRING> "SCANNER" | "EMP_GUN" | "HIJACKER" | "BARE"
 */

params [["_muzzle", "", [""]]];

switch (toLower _muzzle) do {
    case "mdu_antenna_scanner";
    case "muzzle_antenna_01_f": {"SCANNER"};

    case "mdu_antenna_jammer";
    case "muzzle_antenna_03_f": {"EMP_GUN"};

    case "mdu_antenna_hijack";
    case "muzzle_antenna_02_f": {"HIJACKER"};

    case "mdu_antenna_dazzler": {"DAZZLER"};

    default {"BARE"};
};
