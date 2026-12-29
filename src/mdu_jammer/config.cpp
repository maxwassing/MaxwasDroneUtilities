class CfgPatches {
    class mdu_jammer {
        name = "Maxwa's Drone Utilities - Jammer & MDU EW Spectrum Gun";
        author = "Maxwa";
        units[] = {
            "MDU_Jammer_Bag_Black",
            "MDU_Jammer_Bag_WDL",
            "MDU_Jammer_Bag_MTP",
            "MDU_Jammer_Bag_EAF",
            "MDU_Box_EW"
        };
        weapons[] = {
            "MDU_Battery",
            "MDU_EW_Gun",
            "MDU_Antenna_Scanner",
            "MDU_Antenna_Jammer",
            "MDU_Antenna_Hijack"
        };
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Data_F",
            "A3_Supplies_F_Enoch",
            "A3_Weapons_F",
            "A3_Weapons_F_Ammoboxes",
            "A3_Weapons_F_Enoch",
            "A3_Weapons_F_Enoch_Pistols_ESD",
            "cba_common",
            "cba_keybinding",
            "cba_xeh",
            "mdu_core",
            "mdu_detector"
        };
    };
};

#include "ui\jammerUI.hpp"

class CfgWeapons {
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;

    class MDU_Battery: CBA_MiscItem {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU EW Power Cell";
        descriptionShort = "Rechargeable lithium power cell for MDU Jammer Backpacks and MDU EW Spectrum Gun (interchangeable with ACE_UAVBattery).";
        picture = "\a3\Weapons_F_Enoch\Pistols\ESD_01\data\ui\gear_ESD_01_battery_CA.paa";
        model = "\A3\Structures_F_EPA\Items\Electronics\Battery_F.p3d";

        class ItemInfo: CBA_MiscItem_ItemInfo {
            mass = 8;
        };
    };

    // Custom MDU Antennas inheriting the 3 Enoch Spectrum Device 3D models & Arsenal silhouettes
    class muzzle_antenna_01_f;
    class muzzle_antenna_02_f;
    class muzzle_antenna_03_f;

    class MDU_Antenna_Hijack: muzzle_antenna_01_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Hijack Antenna (400m)";
        descriptionShort = "Command-link RF capture antenna for MDU EW Spectrum Gun (200/400/600m via PageUp/PageDown). Hold Fire while aiming at an enemy RF drone/UGV to hijack it.";
    };

    class MDU_Antenna_Scanner: muzzle_antenna_02_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Scanner Antenna (1200m)";
        descriptionShort = "Long-range directional RF scanner for MDU EW Spectrum Gun (600/1200/1800m via PageUp/PageDown). Hold Fire on a drone to lock live PiP Video Intercept.";
    };

    class MDU_Antenna_Jammer: muzzle_antenna_03_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU EMP Jammer Antenna (400m)";
        descriptionShort = "Directional EMP/RF anti-drone antenna for MDU EW Spectrum Gun (200/400/600m via PageUp/PageDown). Hold Fire to knock drones/UGVs out of control (Fall or Air-Explode).";
    };

    // Dedicated MDU EW Spectrum Gun (keeps vanilla Contact hgun_esd_01_F 100% clean for Contact campaign!)
    class Pistol;
    class Pistol_Base_F: Pistol {
        class WeaponSlotsInfo;
    };
    class hgun_esd_01_base_F: Pistol_Base_F {
        class WeaponSlotsInfo {
            class MuzzleSlot;
            class MuzzleSlot2;
            class MuzzleSlot3;
        };
    };
    class hgun_esd_01_F: hgun_esd_01_base_F {};

    class MDU_EW_Gun: hgun_esd_01_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU EW Spectrum Gun";
        baseWeapon = "MDU_EW_Gun";
        descriptionShort = "Modular Electronic Warfare Spectrum Gun. Attach MDU Scanner, EMP Jammer, or Hijack antennas (scroll-wheel swap, R to reload battery below 50%).";
        class WeaponSlotsInfo: WeaponSlotsInfo {
            class MuzzleSlot: MuzzleSlot {
                compatibleItems[] = {"MDU_Antenna_Hijack", "muzzle_antenna_01_f"};
            };
            class MuzzleSlot2: MuzzleSlot2 {
                compatibleItems[] = {"MDU_Antenna_Scanner", "muzzle_antenna_02_f"};
            };
            class MuzzleSlot3: MuzzleSlot3 {
                compatibleItems[] = {"MDU_Antenna_Jammer", "muzzle_antenna_03_f"};
            };
        };
    };
};

class CfgVehicles {
    class B_RadioBag_01_black_F;
    class B_RadioBag_01_wdl_F;
    class B_RadioBag_01_mtp_F;
    class B_RadioBag_01_eaf_F;

    class MDU_Jammer_Bag_Black: B_RadioBag_01_black_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (Black)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH power modes. Powered by ACE_UAVBattery or MDU EW Power Cells (RCtrl+R to reload below 50%).";
        mass = 80;
        maximumLoad = 120;
    };
    class MDU_Jammer_Bag_WDL: B_RadioBag_01_wdl_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (Woodland)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH power modes. Powered by ACE_UAVBattery or MDU EW Power Cells (RCtrl+R to reload below 50%).";
        mass = 80;
        maximumLoad = 120;
    };
    class MDU_Jammer_Bag_MTP: B_RadioBag_01_mtp_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (MTP)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH power modes. Powered by ACE_UAVBattery or MDU EW Power Cells (RCtrl+R to reload below 50%).";
        mass = 80;
        maximumLoad = 120;
    };
    class MDU_Jammer_Bag_EAF: B_RadioBag_01_eaf_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (Geometric)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH power modes. Powered by ACE_UAVBattery or MDU EW Power Cells (RCtrl+R to reload below 50%).";
        mass = 80;
        maximumLoad = 120;
    };

    class Box_NATO_Support_F;
    class MDU_Box_EW: Box_NATO_Support_F {
        scope = 2;
        scopeCurator = 2;
        author = "Maxwa";
        displayName = "MDU All-in-One EW Crate";
        maximumLoad = 8000;
        class TransportWeapons {
            class _xx_MDU_EW_Gun {
                weapon = "MDU_EW_Gun";
                count = 4;
            };
        };
        class TransportMagazines {};
        class TransportBackpacks {
            class _xx_MDU_Jammer_Black {
                backpack = "MDU_Jammer_Bag_Black";
                count = 3;
            };
            class _xx_MDU_Jammer_WDL {
                backpack = "MDU_Jammer_Bag_WDL";
                count = 2;
            };
            class _xx_MDU_Jammer_MTP {
                backpack = "MDU_Jammer_Bag_MTP";
                count = 2;
            };
            class _xx_MDU_Jammer_EAF {
                backpack = "MDU_Jammer_Bag_EAF";
                count = 2;
            };
        };
        class TransportItems {
            class _xx_MDU_Detector {
                name = "MDU_DroneDetector";
                count = 8;
            };
            class _xx_MDU_Battery {
                name = "MDU_Battery";
                count = 16;
            };
            class _xx_MDU_Antenna_Scanner {
                name = "MDU_Antenna_Scanner";
                count = 4;
            };
            class _xx_MDU_Antenna_Jammer {
                name = "MDU_Antenna_Jammer";
                count = 4;
            };
            class _xx_MDU_Antenna_Hijack {
                name = "MDU_Antenna_Hijack";
                count = 4;
            };
            class _xx_B_UavTerminal {
                name = "B_UavTerminal";
                count = 4;
            };
            class _xx_O_UavTerminal {
                name = "O_UavTerminal";
                count = 2;
            };
            class _xx_I_UavTerminal {
                name = "I_UavTerminal";
                count = 2;
            };
            class _xx_ToolKit {
                name = "ToolKit";
                count = 2;
            };
        };
    };
};

class CfgSounds {
    sounds[] = {};

    class MDU_Jammer_On {
        name = "MDU Jammer Power On";
        sound[] = {"mdu_jammer\sounds\mdu_jammer_on.wav", 1.2, 1, 15};
        titles[] = {};
    };
    class MDU_Jammer_Off {
        name = "MDU Jammer Power Off";
        sound[] = {"mdu_jammer\sounds\mdu_jammer_off.wav", 1.2, 1, 15};
        titles[] = {};
    };
    class MDU_Jammer_Hum {
        name = "MDU Jammer RF Hum";
        sound[] = {"mdu_jammer\sounds\mdu_jammer_hum.wav", 0.65, 1, 12};
        titles[] = {};
    };
    class MDU_EMP_Pulse {
        name = "MDU Anti-Drone Gun RF Pulse";
        sound[] = {"mdu_jammer\sounds\mdu_emp_pulse.wav", 1.4, 1, 22};
        titles[] = {};
    };
    class MDU_Antenna_Swap {
        name = "MDU EW Gun Antenna Swap";
        sound[] = {"mdu_jammer\sounds\mdu_antenna_swap.wav", 1.0, 1, 10};
        titles[] = {};
    };
    class MDU_Battery_Empty {
        name = "MDU Empty Battery Blocking Buzzer";
        sound[] = {"mdu_jammer\sounds\mdu_battery_empty.wav", 1.6, 1, 18};
        titles[] = {};
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Jammer {
            file = "\mdu_jammer\functions";
            class preInitJammer {};
            class initJammerClient {};
            class initJammerServer {};
            class fillEwCrate {};
            class buildJammerHud {};
            class updateJammerHud {};
            class hasJammerBag {};
            class hasEwGun {};
            class getBatteryItem {};
            class toggleJammerBag {};
            class cycleJammerPower {};
            class cycleGunPower {};
            class toggleJamEffect {};
            class swapAntenna {};
            class reloadJammer {};
            class checkJammerStatus {};
            class setupJammerActions {};
            class updateJammerClient {};
            class updateEmpGun {};
            class jamDroneLocal {};
            class jamDroneTumble {};
            class notifyJammedLink {};
            class registerStaticJammer {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_jamDroneLocal        { allowedTargets = 0; };
        class MDU_fnc_jamDroneTumble       { allowedTargets = 0; };
        class MDU_fnc_notifyJammedLink     { allowedTargets = 1; };
        class MDU_fnc_registerStaticJammer { allowedTargets = 2; };
    };
};

class Extended_PreInit_EventHandlers {
    class mdu_jammer {
        init = "call compile preprocessFileLineNumbers '\mdu_jammer\functions\fn_preInitJammer.sqf';";
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_jammer {
        init = "if (isServer) then {call compile preprocessFileLineNumbers '\mdu_jammer\functions\fn_initJammerServer.sqf';}; if (hasInterface) then {call compile preprocessFileLineNumbers '\mdu_jammer\functions\fn_initJammerClient.sqf';};";
    };
};
