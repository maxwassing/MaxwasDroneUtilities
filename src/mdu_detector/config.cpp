class CfgPatches {
    class mdu_detector {
        name = "Maxwa's Drone Utilities - Detector";
        author = "Maxwa";
        units[] = {
            "MDU_Box_Detector",
            "MDU_Sensor_Bag_Black",
            "MDU_Sensor_Bag_WDL",
            "MDU_Sensor_Bag_MTP",
            "MDU_Sensor_Bag_EAF"
        };
        weapons[] = {
            "MDU_DroneDetector"
        };
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Characters_F",
            "A3_Characters_F_Beta",
            "A3_Data_F",
            "A3_Supplies_F_Enoch",
            "A3_UI_F",
            "A3_Weapons_F",
            "A3_Weapons_F_Items",
            "A3_Weapons_F_Ammoboxes",
            "cba_common",
            "cba_keybinding",
            "cba_xeh",
            "mdu_core"
        };
    };
};

#include "ui\detectorUI.hpp"

// Register draggable HUD box inside Arma 3's native Layout Editor (Esc -> Options -> Layout)
class CfgUIGrids {
    class IGUI {
        class Presets {
            class Arma3 {
                class Variables {
                    grid_MDU_HUD[] = {
                        {
                            "safeZoneX + safeZoneW - (330 * pixelW)",
                            "safeZoneY + safeZoneH - (260 * pixelH)",
                            "312 * pixelW",
                            "242 * pixelH"
                        },
                        "pixelW",
                        "pixelH"
                    };
                };
            };
        };
        class Variables {
            class grid_MDU_HUD {
                displayName = "MDU Drone Detector & EW HUD";
                description = "Position of the MDU RD-1 Drone Detector radar and docked EW status strips (enable 'Arma Layout Editor' in MDU CBA HUD Position).";
                preview = "#(argb,8,8,3)color(0.08,0.45,0.24,0.65)";
                saveToProfile[] = {0, 1};
                canResize = 0;
            };
        };
    };
};

class CfgGlasses {
    class G_Tactical_Clear;
    class G_Tactical_Black;

    class MDU_Goggles_AR: G_Tactical_Clear {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS AR Visor (Clear)";
        descriptionShort = "Lightweight tactical AR eyewear that projects 3D target brackets onto drones tagged by your MDU Scanner Antenna (and optionally links close-range RD-1 Detector contacts).";
        identityTypes[] = {};
    };

    class MDU_Goggles_AR_Blk: G_Tactical_Black {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS AR Visor (Tinted)";
        descriptionShort = "Tinted tactical AR eyewear that projects 3D target brackets onto drones tagged by your MDU Scanner Antenna (and optionally links close-range RD-1 Detector contacts).";
        identityTypes[] = {};
    };
};

class CfgWeapons {
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;

    class MDU_DroneDetector: CBA_MiscItem {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Drone Detector (RD-1)";
        descriptionShort = "Compact RF drone radar detector (MW2-style arc) with 3D audible alerts and analog PiP video intercept.";
        picture = "\A3\Weapons_F\Data\UI\gear_item_gps_ca.paa";
        model = "\A3\Weapons_F\Items\GPS.p3d";

        class ItemInfo: CBA_MiscItem_ItemInfo {
            mass = 4;
        };
    };
};

class CfgVehicles {
    class B_RadioBag_01_black_F;
    class B_RadioBag_01_wdl_F;
    class B_RadioBag_01_mtp_F;
    class B_RadioBag_01_eaf_F;

    class MDU_Sensor_Bag_Black: B_RadioBag_01_black_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Sensor / Data-Relay Backpack (Black)";
        descriptionShort = "Long-range RF Direction-Finding and AR Data-Relay pack. Unlocks full 1000m pinpoint RD-1 radar (for wearer and teammates within 100m), fast 1.0s LPDA tags (5 min / 1500m), and air/vehicle tagging. Compact pouch space (~4.5 kg) for small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_detector\data\mdu_bag_sensor_blk_co.paa"};
        mass = 55;
        maximumLoad = 100;
    };
    class MDU_Sensor_Bag_WDL: B_RadioBag_01_wdl_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Sensor / Data-Relay Backpack (Woodland)";
        descriptionShort = "Long-range RF Direction-Finding and AR Data-Relay pack. Unlocks full 1000m pinpoint RD-1 radar (for wearer and teammates within 100m), fast 1.0s LPDA tags (5 min / 1500m), and air/vehicle tagging. Compact pouch space (~4.5 kg) for small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_detector\data\mdu_bag_sensor_wdl_co.paa"};
        mass = 55;
        maximumLoad = 100;
    };
    class MDU_Sensor_Bag_MTP: B_RadioBag_01_mtp_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Sensor / Data-Relay Backpack (MTP)";
        descriptionShort = "Long-range RF Direction-Finding and AR Data-Relay pack. Unlocks full 1000m pinpoint RD-1 radar (for wearer and teammates within 100m), fast 1.0s LPDA tags (5 min / 1500m), and air/vehicle tagging. Compact pouch space (~4.5 kg) for small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_detector\data\mdu_bag_sensor_mtp_co.paa"};
        mass = 55;
        maximumLoad = 100;
    };
    class MDU_Sensor_Bag_EAF: B_RadioBag_01_eaf_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Sensor / Data-Relay Backpack (Geometric)";
        descriptionShort = "Long-range RF Direction-Finding and AR Data-Relay pack. Unlocks full 1000m pinpoint RD-1 radar (for wearer and teammates within 100m), fast 1.0s LPDA tags (5 min / 1500m), and air/vehicle tagging. Compact pouch space (~4.5 kg) for small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_detector\data\mdu_bag_sensor_eaf_co.paa"};
        mass = 55;
        maximumLoad = 100;
    };

    class Box_NATO_Support_F;
    class MDU_Box_Detector: Box_NATO_Support_F {
        scope = 1; // Replaced in Eden by the All-in-One MDU_Box_EW crate (kept at scope 1 for backwards save compatibility)
        scopeCurator = 1;
        author = "Maxwa";
        displayName = "MDU Drone Detector Crate (Legacy)";
        maximumLoad = 2000;
        class TransportWeapons {};
        class TransportMagazines {};
        class TransportBackpacks {};
        class TransportItems {
            class _xx_MDU_DroneDetector {
                name = "MDU_DroneDetector";
                count = 8;
            };
        };
    };
};

class CfgSounds {
    sounds[] = {};

    class MDU_Alert_New {
        name = "MDU Drone New Contact Alert";
        sound[] = {"mdu_detector\sounds\mdu_alert_new.wav", 1.8, 1, 25};
        titles[] = {};
    };
    class MDU_Beep_Far {
        name = "MDU Drone Proximity Beep Far";
        sound[] = {"mdu_detector\sounds\mdu_beep_far.wav", 1.2, 1, 20};
        titles[] = {};
    };
    class MDU_Beep_Mid {
        name = "MDU Drone Proximity Beep Mid";
        sound[] = {"mdu_detector\sounds\mdu_beep_mid.wav", 1.5, 1, 22};
        titles[] = {};
    };
    class MDU_Beep_Near {
        name = "MDU Drone Proximity Beep Near";
        sound[] = {"mdu_detector\sounds\mdu_beep_near.wav", 1.8, 1, 25};
        titles[] = {};
    };
    class MDU_UI_Click {
        name = "MDU UI Tactile Click";
        sound[] = {"mdu_detector\sounds\mdu_ui_click.wav", 0.55, 1, 5};
        titles[] = {};
    };
    class MDU_Scan_Lock {
        name = "MDU EW Gun Scanner Lock";
        sound[] = {"mdu_detector\sounds\mdu_scan_lock.wav", 1.0, 1, 14};
        titles[] = {};
    };
    class MDU_Alarm_CRAM {
        name = "MDU FOB C-RAM Incoming Drone Klaxon";
        sound[] = {"mdu_detector\sounds\mdu_alarm_cram.wav", 3.8, 1, 900};
        titles[] = {};
    };
    class MDU_Alarm_Radar {
        name = "MDU FOB Radar Warning Alarm";
        sound[] = {"mdu_detector\sounds\mdu_alarm_radar.wav", 3.5, 1, 850};
        titles[] = {};
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Detector {
            file = "\mdu_detector\functions";
            class preInitDetector {};
            class initDetector {};
            class hasDetector {};
            class hasArGoggles {};
            class hasSensorBag {};
            class keyGuard {};
            class setupACEActions {};
            class toggleHUD {};
            class toggleInteractive {};
            class onInteractiveClosed {};
            class rebuildHudIfOpen {};
            class togglePower {};
            class toggleAudio {};
            class toggleCam {};
            class cycleChannel {};
            class cycleRange {};
            class cycleMode {};
            class buildRadarGraphics {};
            class updateDisplay {};
            class updateCamera {};
            class updateAudio {};
            class updateSpectrumDevice {};
            class updateScannerMarker {};
            class receiveSharedArTag {};
            class registerDroneAlarm {};
            class initAlarmServer {};
            class initAlarmClient {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_updateScannerMarker { allowedTargets = 1; };
        class MDU_fnc_receiveSharedArTag  { allowedTargets = 1; };
        class MDU_fnc_registerDroneAlarm  { allowedTargets = 2; };
    };
};

class Extended_PreInit_EventHandlers {
    class mdu_detector {
        init = "call compile preprocessFileLineNumbers '\mdu_detector\functions\fn_preInitDetector.sqf';";
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_detector {
        init = "call compile preprocessFileLineNumbers '\mdu_detector\functions\fn_initDetector.sqf'; if (isServer) then {call compile preprocessFileLineNumbers '\mdu_detector\functions\fn_initAlarmServer.sqf';}; if (hasInterface) then {call compile preprocessFileLineNumbers '\mdu_detector\functions\fn_initAlarmClient.sqf';};";
    };
};
