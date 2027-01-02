class CfgPatches {
    class mdu_modules {
        name = "Maxwa's Drone Utilities - Eden & Zeus Modules";
        author = "Maxwa";
        units[] = {
            "MDU_Module_GiveDetector",
            "MDU_Module_FiberOptic",
            "MDU_Module_RegisterDrone",
            "MDU_Module_StaticJammer",
            "MDU_Module_DroneAI",
            "MDU_Module_UAVOperator",
            "MDU_Module_DroneSpawner",
            "MDU_Module_DroneAlarm",
            "MDU_Module_CRAM",
            "MDU_Module_EWSpecialist",
            "MDU_Module_LaserTurret",
            "MDU_Module_DroneNet"
        };
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Modules_F",
            "A3_Modules_F_Curator",
            "cba_xeh",
            "mdu_core",
            "mdu_detector"
        };
    };
};

class CfgFactionClasses {
    class NO_CATEGORY;
    class MDU_Modules: NO_CATEGORY {
        displayName = "Maxwa's Drone Utilities";
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Modules {
            file = "\mdu_modules\functions";
            class applyUnitGear {};
            class moduleGiveDetector {};
            class moduleFiberOptic {};
            class moduleRegisterDrone {};
            class moduleStaticJammer {};
            class moduleDroneAI {};
            class moduleUAVOperator {};
            class moduleDroneSpawner {};
            class moduleDroneAlarm {};
            class moduleCRAM {};
            class moduleEWSpecialist {};
            class moduleLaserTurret {};
            class moduleDroneNet {};
            class fenAisCollectAndHook {};
            class fenAisOnSpawnGroup {};
            class curatorHook {
                postInit = 1;
            };
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_applyUnitGear { allowedTargets = 0; };
    };
};

class CfgVehicles {
    class Logic;
    class Module_F: Logic {
        class AttributesBase {
            class Default;
            class Edit;
            class Combo;
            class Checkbox;
            class ModuleDescription;
        };
        class ModuleDescription {
            class AnyBrain;
            class AnyVehicle;
        };
    };

    // ========================================================================
    // 1. Give MDU Drone Detector (+ Optional Spectrum Device & Jammer Gear)
    // ========================================================================
    class MDU_Module_GiveDetector: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Give EW / Detector Gear";
        icon = "\A3\Weapons_F\Data\UI\gear_item_gps_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleGiveDetector";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class ItemCount: Edit {
                property = "MDU_GiveDetector_Count";
                displayName = "Detector Count (Crates/Vehicles)";
                tooltip = "Number of MDU Drone Detectors to add when synced to a crate or vehicle (units receive 1).";
                typeName = "NUMBER";
                defaultValue = "4";
            };
            class GiveSpectrumDevice: Checkbox {
                property = "MDU_GiveDetector_GiveESD";
                displayName = "Also Give MDU EW Spectrum Gun";
                tooltip = "Equips/adds the dedicated MDU EW Spectrum Gun (MDU_EW_Gun) + MDU antenna(s).";
                typeName = "BOOL";
                defaultValue = "false";
            };
            class SpectrumAntenna: Combo {
                property = "MDU_GiveDetector_Antenna";
                displayName = "MDU EW Gun Primary Antenna";
                tooltip = "Primary MDU antenna mounted on the MDU EW Spectrum Gun (crates receive all 4 modules for scroll-wheel swapping).";
                typeName = "STRING";
                defaultValue = """MDU_Antenna_Jammer""";
                class Values {
                    class Jam  { name = "MDU EMP Jammer Antenna (400m)";       value = "MDU_Antenna_Jammer"; };
                    class Exp  { name = "MDU Scanner Antenna (1600m)";         value = "MDU_Antenna_Scanner"; };
                    class Mil  { name = "MDU Hijack Antenna (400m)";           value = "MDU_Antenna_Hijack"; };
                    class Daz  { name = "MDU 450nm Optical Dazzler (300m)";    value = "MDU_Antenna_Dazzler"; };
                    class None { name = "No Antenna";                          value = ""; };
                };
            };
            class GiveJammerBag: Checkbox {
                property = "MDU_GiveDetector_GiveJammer";
                displayName = "Also Give RF Jammer Backpack + Batteries";
                tooltip = "If mdu_jammer is loaded, also adds an MDU RF Jammer Backpack and spare EW/UAV batteries.";
                typeName = "BOOL";
                defaultValue = "false";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync to players, units, vehicles, or ammo boxes in Eden (or drop onto a unit/crate in Zeus) to supply MDU Drone Detector, Spectrum Device, and optional Jammer Backpack.";
            sync[] = {"AnyBrain", "AnyVehicle"};
        };
    };

    // ========================================================================
    // 2. Mark Drone(s) as Fiber-Optic (Immune to RF Detection, Jamming & Hijack)
    // ========================================================================
    class MDU_Module_FiberOptic: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Set Fiber-Optic (RF Immune)";
        icon = "\A3\ui_f\data\map\markers\military\warning_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleFiberOptic";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class FiberState: Combo {
                property = "MDU_FiberOptic_State";
                displayName = "Fiber-Optic Mode";
                tooltip = "Choose whether synced/attached drones become RF-immune fiber-optic drones or revert to normal RF.";
                typeName = "STRING";
                defaultValue = """ENABLE""";
                class Values {
                    class Enable  { name = "Set Fiber-Optic (RF Immune)";  value = "ENABLE"; };
                    class Disable { name = "Clear Fiber-Optic (Normal RF)"; value = "DISABLE"; };
                    class Toggle  { name = "Toggle Current State";          value = "TOGGLE"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Marks synced Eden drones or a Zeus-attached drone as fiber-optic guided (invisible to RF radar, Spectrum Device, RF Jammers, and Hijacking).";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 3. Configure Custom RF Drone
    // ========================================================================
    class MDU_Module_RegisterDrone: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Configure Custom RF Drone";
        icon = "\A3\ui_f\data\map\markers\military\dot_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleRegisterDrone";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class DroneCategory: Combo {
                property = "MDU_RegDrone_Category";
                displayName = "Drone Category";
                tooltip = "Overrides the detected category for icon and camera angle.";
                typeName = "STRING";
                defaultValue = """AUTO""";
                class Values {
                    class Auto    { name = "Auto-Detect";             value = "AUTO"; };
                    class FPV     { name = "FPV / Kamikaze";          value = "FPV"; };
                    class Dropper { name = "Grenade / IED Dropper";   value = "DROPPER"; };
                    class UGV     { name = "Ground UGV / Naval USV";  value = "UGV"; };
                    class AirUAV  { name = "Multi-Rotor Recon UAV";   value = "AIR_UAV"; };
                    class Fixed   { name = "Fixed-Wing UAV";          value = "FIXED_WING"; };
                };
            };
            class CustomFreq: Edit {
                property = "MDU_RegDrone_Freq";
                displayName = "Custom RF Frequency (MHz, 0 = Auto)";
                tooltip = "Optional fixed frequency between 395 and 495 MHz for Spectrum Device display. Leave 0 for automatic.";
                typeName = "NUMBER";
                defaultValue = "0";
            };
            class ForceActive: Checkbox {
                property = "MDU_RegDrone_ForceActive";
                displayName = "Always Emit RF (Even Parked/Engine Off)";
                tooltip = "Forces this drone/UGV to remain detectable even when parked on the ground with engines off.";
                typeName = "BOOL";
                defaultValue = "false";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Forces any synced or Zeus-attached vehicle to be recognized as an MDU RF drone with optional custom frequency and category.";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 4. Static / Vehicle RF Jammer (Fase 2)
    // ========================================================================
    class MDU_Module_StaticJammer: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Vehicle / Static RF Jammer";
        icon = "\A3\ui_f\data\map\markers\military\circle_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleStaticJammer";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class JammerRadius: Edit {
                property = "MDU_StaticJam_Radius";
                displayName = "Jamming Bubble Radius (m)";
                tooltip = "Radius in meters around the synced vehicle/object (or module position) where RF drones/UGVs lose control.";
                typeName = "NUMBER";
                defaultValue = "120";
            };
            class ActiveOnStart: Checkbox {
                property = "MDU_StaticJam_Active";
                displayName = "Active Immediately";
                tooltip = "Starts jamming immediately when mission starts or placed in Zeus.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Turns any synced vehicle/object (e.g., pickup, APC, antenna tower) or the module position itself into an active RF Drone Jammer bubble.";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 5. MDU Drone AI (Tura Dropper, Blitz, Stalker, Scout, UGV Hunter - Fase 4)
    // ========================================================================
    class MDU_Module_DroneAI: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Assign Drone AI";
        icon = "\A3\ui_f\data\map\markers\military\destroy_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleDroneAI";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class AIStyle: Combo {
                property = "MDU_DroneAI_Style";
                displayName = "AI Playstyle";
                tooltip = "Choose flight/combat personality for synced or Zeus-attached drones/UGVs.";
                typeName = "STRING";
                defaultValue = """AUTO""";
                class Values {
                    class Auto    { name = "Auto-Select by Drone Type";                  value = "AUTO"; };
                    class Dropper     { name = "Grenade Dropper (Tura / Pelican / Darter)";    value = "DROPPER"; };
                    class Blitz       { name = "Blitz FPV (Fast & Direct Attack)";             value = "BLITZ"; };
                    class Stalker     { name = "Stalker FPV (Low Harassing & Feints)";         value = "STALKER"; };
                    class Ambush      { name = "Ambush / Sleeper FPV (Roadside Mine)";         value = "AMBUSH"; };
                    class Skirmish    { name = "Skirmish Gun-Drone (Bustard)";                 value = "SKIRMISH"; };
                    class Interceptor { name = "Interceptor (High-Alt Anti-Drone / Anti-Air)"; value = "INTERCEPTOR"; };
                    class FixedWing   { name = "Fixed-Wing UCAV (Reaper / QAV-80 / Sentinel)"; value = "FIXED_WING"; };
                    class HeavyHeli   { name = "Heavy Heli UAV (MQ-12 Falcon / AH-6X)";        value = "HEAVY_HELI"; };
                    class Scout       { name = "Scout / Spotter (High Orbit + Relay)";         value = "SCOUT"; };
                    class Relay       { name = "Relay Coordinator (High-Alt Swarm Boost)";     value = "RELAY"; };
                    class UGV         { name = "UGV / USV Hunter & Support";                   value = "UGV_HUNTER"; };
                };
            };
            class PatrolRadius: Edit {
                property = "MDU_DroneAI_PatrolRad";
                displayName = "Patrol Radius (m)";
                tooltip = "Orbit/patrol radius around the drone's starting position.";
                typeName = "NUMBER";
                defaultValue = "180";
            };
            class DetectRange: Edit {
                property = "MDU_DroneAI_DetectRange";
                displayName = "Target Detection Range (m)";
                tooltip = "Maximum range at which the drone acquires targets on its own.";
                typeName = "NUMBER";
                defaultValue = "350";
            };
            class PayloadCount: Edit {
                property = "MDU_DroneAI_Payload";
                displayName = "Grenade Payload (Dropper Only)";
                tooltip = "Number of grenades/bombs a Dropper drone carries before switching to Scout orbit.";
                typeName = "NUMBER";
                defaultValue = "3";
            };
            class DropAmmo: Combo {
                property = "MDU_DroneAI_Ammo";
                displayName = "Dropper Munition";
                tooltip = "Ordnance dropped by Grenade Dropper drones.";
                typeName = "STRING";
                defaultValue = """G_40mm_HE""";
                class Values {
                    class VOG40      { name = "40mm HE / VOG-25 (G_40mm_HE)";                            value = "G_40mm_HE"; };
                    class Mini       { name = "Mini Frag Grenade (MiniGrenade)";                         value = "MiniGrenade"; };
                    class Hand       { name = "Frag Grenade (HandGrenade)";                              value = "HandGrenade"; };
                    class Bunker14kg { name = "Heavy 14 kg Bunker-Buster (Baba Yaga / Collapses Roofs)"; value = "MDU_BUNKER_14KG"; };
                };
            };
            class TargetFilter: Combo {
                property = "MDU_DroneAI_Targets";
                displayName = "Target Priority";
                tooltip = "Which unit classes this drone hunts.";
                typeName = "STRING";
                defaultValue = """ALL""";
                class Values {
                    class All    { name = "All Hostiles";               value = "ALL"; };
                    class Inf    { name = "Infantry Only";              value = "INFANTRY"; };
                    class Veh    { name = "Vehicles Only";              value = "VEHICLES"; };
                    class Air    { name = "Aircraft & Drones (Air)";    value = "AIR"; };
                    class Drones { name = "Hostile Drones Only";        value = "DRONES"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Assigns MDU Drone AI (Tura Dropper, Blitz, Stalker, Skirmish, Scout, or UGV Hunter) to synced Eden drones, Zeus-attached drones, OR synced fenAIS_moduleGroup modules (auto-applies when fenAIS spawns/respawns the group!).";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 6. AI UAV Operator (Soldier launches waves of drones until killed - Fase 4)
    // ========================================================================
    class MDU_Module_UAVOperator: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: AI UAV Operator";
        icon = "\A3\ui_f\data\map\markers\military\start_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleUAVOperator";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class DronePreset: Combo {
                property = "MDU_Op_Preset";
                displayName = "Drone Type to Launch";
                tooltip = "Select which drone class this AI operator launches (falls back to vanilla Darter if mod is not loaded).";
                typeName = "STRING";
                defaultValue = """O_Crocus_AP""";
                class Values {
                    class CrocusAP   { name = "Crocus FPV (AP)";                   value = "O_Crocus_AP"; };
                    class CrocusAT   { name = "Crocus FPV (AT)";                   value = "O_Crocus_AT"; };
                    class CrocusEmb  { name = "Crocus FPV (Ember)";                value = "O_Crocus_Ember"; };
                    class TuraDrop   { name = "Tura IED / Grenade Dropper (lxWS)"; value = "O_Tura_UAV_02_IED_lxWS"; };
                    class GunBustard { name = "Armed AP-5 Bustard (lxWS)";         value = "O_UAV_02_lxWS"; };
                    class DarterO    { name = "AR-2 Darter (OPFOR)";               value = "O_UAV_01_F"; };
                    class DarterB    { name = "AR-2 Darter (BLUFOR)";              value = "B_UAV_01_F"; };
                    class Custom     { name = "Custom Classname (Below)";          value = "CUSTOM"; };
                };
            };
            class CustomClass: Edit {
                property = "MDU_Op_CustomClass";
                displayName = "Custom Drone Classname";
                tooltip = "Used when Drone Type above is set to Custom Classname.";
                typeName = "STRING";
                defaultValue = """""";
            };
            class LaunchStyle: Combo {
                property = "MDU_Op_Style";
                displayName = "Launched Drone AI Style";
                tooltip = "Playstyle assigned to drones launched by this operator.";
                typeName = "STRING";
                defaultValue = """AUTO""";
                class Values {
                    class Auto    { name = "Auto-Select by Drone Type";          value = "AUTO"; };
                    class Random  { name = "Random Mix (Blitz/Stalker/Dropper)"; value = "RANDOM"; };
                    class Blitz       { name = "Blitz FPV (Fast & Direct)";          value = "BLITZ"; };
                    class Stalker     { name = "Stalker FPV (Harassing Teaser)";     value = "STALKER"; };
                    class Dropper     { name = "Grenade Dropper";                    value = "DROPPER"; };
                    class Skirmish    { name = "Skirmish Gun-Drone";                 value = "SKIRMISH"; };
                    class Interceptor { name = "Interceptor (Anti-Drone / Anti-Air)"; value = "INTERCEPTOR"; };
                    class Scout       { name = "Scout / Spotter";                    value = "SCOUT"; };
                };
            };
            class DroneStock: Edit {
                property = "MDU_Op_Stock";
                displayName = "Total Drone Stock (-1 = Unlimited)";
                tooltip = "Total drones this operator can launch before running out.";
                typeName = "NUMBER";
                defaultValue = "4";
            };
            class MaxSimultaneous: Edit {
                property = "MDU_Op_MaxSim";
                displayName = "Max Active Drones at Once";
                tooltip = "Maximum airborne drones this operator maintains simultaneously.";
                typeName = "NUMBER";
                defaultValue = "2";
            };
            class LaunchInterval: Edit {
                property = "MDU_Op_Interval";
                displayName = "Launch Interval (seconds)";
                tooltip = "Delay between consecutive drone launches.";
                typeName = "NUMBER";
                defaultValue = "35";
            };
            class ThreatRange: Edit {
                property = "MDU_Op_Range";
                displayName = "Activation Range (m)";
                tooltip = "Operator starts launching drones once an enemy enters this radius (or is spotted by a Scout drone).";
                typeName = "NUMBER";
                defaultValue = "700";
            };
            class CutLinkOnDeath: Checkbox {
                property = "MDU_Op_CutDeath";
                displayName = "Drones Crash When Operator Killed";
                tooltip = "If enabled, airborne drones piloted by this operator lose RF link and crash when the operator is eliminated.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Turns synced AI soldiers, Zeus-clicked soldiers, OR soldiers in a synced fenAIS_moduleGroup into UAV Operators who launch waves of drones until eliminated.";
            sync[] = {"AnyBrain"};
        };
    };

    // ========================================================================
    // 7. Drone Swarm / Safe Training Spawner (Kleinvos drills & >=1150m waves!)
    // ========================================================================
    class MDU_Module_DroneSpawner: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 0;
        author = "Maxwa";
        displayName = "MDU: Drone Swarm / Training Spawner";
        icon = "\A3\ui_f\data\map\markers\military\ambush_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleDroneSpawner";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 1;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class SpawnerMode: Combo {
                property = "MDU_Spawn_Mode";
                displayName = "Spawner Mode";
                tooltip = "SWARM spawns waves >=1150m out (outside 1km radar) inbound to this position. TRAINING spawns safe non-lethal practice drones orbiting this area.";
                typeName = "STRING";
                defaultValue = """SWARM""";
                class Values {
                    class Swarm    { name = "Combat Swarm Waves (Inbound >= 1150m)";     value = "SWARM"; };
                    class Training { name = "Safe Training Drones (Non-Lethal Kleinvos)"; value = "TRAINING"; };
                };
            };
            class SpawnerSide: Combo {
                property = "MDU_Spawn_Side";
                displayName = "Drone Side";
                tooltip = "Faction of spawned drones.";
                typeName = "STRING";
                defaultValue = """EAST""";
                class Values {
                    class East { name = "OPFOR (East)";        value = "EAST"; };
                    class Ind  { name = "Independent (Guer)";  value = "GUER"; };
                    class West { name = "BLUFOR (West)";       value = "WEST"; };
                };
            };
            class DronePreset: Combo {
                property = "MDU_Spawn_Preset";
                displayName = "Drone Preset";
                tooltip = "Choose a mixed swarm or specific drone type (automatically falls back to Darter if a mod is absent).";
                typeName = "STRING";
                defaultValue = """MIX""";
                class Values {
                    class Mix        { name = "Mixed Swarm (Crocus + Tura + Bustard)"; value = "MIX"; };
                    class CrocusAP   { name = "Crocus FPV (AP)";                       value = "CROCUS_AP"; };
                    class CrocusAT   { name = "Crocus FPV (AT)";                       value = "CROCUS_AT"; };
                    class CrocusEmb  { name = "Crocus FPV (Ember)";                    value = "CROCUS_EMBER"; };
                    class Tura       { name = "Tura Grenade Dropper (lxWS)";           value = "TURA"; };
                    class GunBustard { name = "Armed AP-5 Bustard (lxWS)";             value = "GUN_BUSTARD"; };
                    class Darter     { name = "AR-2 Darter (Vanilla)";                 value = "DARTER"; };
                    class Custom     { name = "Custom Classname (Below)";              value = "CUSTOM"; };
                };
            };
            class CustomClass: Edit {
                property = "MDU_Spawn_CustomClass";
                displayName = "Custom Drone Classname";
                tooltip = "Used only when Drone Preset is set to Custom Classname.";
                typeName = "STRING";
                defaultValue = """""";
            };
            class AIStyle: Combo {
                property = "MDU_Spawn_AIStyle";
                displayName = "Drone AI Playstyle";
                tooltip = "Combat/flight style assigned to spawned drones.";
                typeName = "STRING";
                defaultValue = """AUTO""";
                class Values {
                    class Auto     { name = "Auto-Select by Drone Type";              value = "AUTO"; };
                    class Random   { name = "Random Mix (Blitz/Stalker/Dropper/Scout)"; value = "RANDOM"; };
                    class Blitz       { name = "Blitz FPV (Fast & Direct)";              value = "BLITZ"; };
                    class Stalker     { name = "Stalker FPV (Harassing Teaser)";         value = "STALKER"; };
                    class Dropper     { name = "Grenade Dropper";                        value = "DROPPER"; };
                    class Skirmish    { name = "Skirmish Gun-Drone (Bustard / Falcon)";  value = "SKIRMISH"; };
                    class Interceptor { name = "Interceptor (Anti-Drone / Anti-Air)";    value = "INTERCEPTOR"; };
                    class Scout       { name = "Scout / Spotter";                        value = "SCOUT"; };
                };
            };
            class WaveCount: Edit {
                property = "MDU_Spawn_Waves";
                displayName = "Number of Waves (Swarm Mode)";
                tooltip = "How many drone waves spawn in Swarm mode.";
                typeName = "NUMBER";
                defaultValue = "2";
            };
            class DronesPerWave: Edit {
                property = "MDU_Spawn_PerWave";
                displayName = "Drones Per Wave (or Active Training Count)";
                tooltip = "Number of drones per swarm wave, or active simultaneous training drones in Training mode.";
                typeName = "NUMBER";
                defaultValue = "4";
            };
            class WaveInterval: Edit {
                property = "MDU_Spawn_Interval";
                displayName = "Delay Between Waves (seconds)";
                tooltip = "Seconds between consecutive swarm waves.";
                typeName = "NUMBER";
                defaultValue = "45";
            };
            class SpawnDistance: Edit {
                property = "MDU_Spawn_Dist";
                displayName = "Swarm Spawn Distance (m, >=1100m recommended)";
                tooltip = "Distance from module where swarm drones spawn. Keep >= 1100m so drones enter the 1km radar naturally instead of popping in!";
                typeName = "NUMBER";
                defaultValue = "1150";
            };
            class ApproachDir: Combo {
                property = "MDU_Spawn_Dir";
                displayName = "Swarm Approach Direction";
                tooltip = "Compass direction from which swarm waves approach.";
                typeName = "STRING";
                defaultValue = """RANDOM""";
                class Values {
                    class Random { name = "Random Direction Each Wave"; value = "RANDOM"; };
                    class N      { name = "From North (N)";             value = "N"; };
                    class NE     { name = "From North-East (NE)";       value = "NE"; };
                    class E      { name = "From East (E)";              value = "E"; };
                    class SE     { name = "From South-East (SE)";       value = "SE"; };
                    class S      { name = "From South (S)";             value = "S"; };
                    class SW     { name = "From South-West (SW)";       value = "SW"; };
                    class W      { name = "From West (W)";              value = "W"; };
                    class NW     { name = "From North-West (NW)";       value = "NW"; };
                };
            };
            class RespawnTraining: Checkbox {
                property = "MDU_Spawn_RespawnTrain";
                displayName = "Auto-Respawn Training Drones (15s)";
                tooltip = "In Training mode, automatically spawns replacement practice drones 15s after jamming, hijacking, or shoot-downs.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Spawns inbound Drone Swarm waves (>= 1150m outside 1km radar) OR safe non-lethal auto-respawning Training Drones for Kleinvos EW practice. Sync to a Trigger OR directly to a fenAIS_moduleCreateLocation (spawns automatically when that AIS location activates!), or drop in Zeus.";
            sync[] = {};
        };
    };

    // ========================================================================
    // 8. Static Drone Alarm / FOB Early Warning Siren
    // ========================================================================
    class MDU_Module_DroneAlarm: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Static Drone Alarm / Siren";
        icon = "\A3\ui_f\data\map\markers\military\warning_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleDroneAlarm";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 0;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class AlarmRadius: Edit {
                property = "MDU_Alarm_Radius";
                displayName = "Detection Radius (m)";
                tooltip = "Radius in meters around the synced loudspeaker, tower, vehicle, or module where airborne drones trigger the alarm (default 500m).";
                typeName = "NUMBER";
                defaultValue = "500";
            };
            class AlarmSide: Combo {
                property = "MDU_Alarm_Side";
                displayName = "Protected Side";
                tooltip = "Side protected by this alarm (triggers on hostile drones of other sides, or All RF Drones).";
                typeName = "STRING";
                defaultValue = """AUTO""";
                class Values {
                    class Auto { name = "Auto (Owner Side / BLUFOR)"; value = "AUTO"; };
                    class West { name = "Protect BLUFOR (West)";      value = "WEST"; };
                    class East { name = "Protect OPFOR (East)";       value = "EAST"; };
                    class Guer { name = "Protect Independent (Guer)"; value = "GUER"; };
                    class All  { name = "Alert on ALL RF Drones";     value = "ALL"; };
                };
            };
            class AlarmSound: Combo {
                property = "MDU_Alarm_Sound";
                displayName = "Alarm Klaxon Style";
                tooltip = "Choose between deep FOB C-RAM incoming klaxon or rapid military radar warning alarm.";
                typeName = "STRING";
                defaultValue = """CRAM""";
                class Values {
                    class Cram  { name = "FOB / C-RAM Air-Raid Klaxon"; value = "CRAM"; };
                    class Radar { name = "Rapid Radar Warning Klaxon";  value = "RADAR"; };
                };
            };
            class AudibleRange: Edit {
                property = "MDU_Alarm_Audible";
                displayName = "Siren Audible Distance (m)";
                tooltip = "Maximum distance in meters at which the 3D siren carries before naturally fading out (default 300m for balanced local FOB reach).";
                typeName = "NUMBER";
                defaultValue = "300";
            };
            class FlashingLight: Checkbox {
                property = "MDU_Alarm_Light";
                displayName = "Flashing Red Warning Light";
                tooltip = "Displays a JIP-safe flashing red strobe light on the alarm tower/loudspeaker while drones are detected.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class DetectFiberOptic: Checkbox {
                property = "MDU_Alarm_Fiber";
                displayName = "Short-Range Acoustic/Optical Backup (Fiber-Optic)";
                tooltip = "If enabled, also triggers on RF-immune Fiber-Optic drones at 35% of the normal radius.";
                typeName = "BOOL";
                defaultValue = "false";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Turns any synced loudspeaker (Land_Loudspeakers_F), antenna tower, vehicle, or map position into a destroyable FOB Early Warning Drone Alarm with 3D klaxon and optional flashing red warning light.";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 9. C-RAM / Anti-Drone Turret AI (Praetorian 1C, Cheetah, Tigris, ZU-23, HMG)
    // ========================================================================
    class MDU_Module_CRAM: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: C-RAM / Anti-Drone Turret AI";
        icon = "\A3\ui_f\data\map\markers\military\destroy_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleCRAM";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class EngageRange: Edit {
                property = "MDU_CRAM_Range";
                displayName = "Engagement Range (m)";
                tooltip = "Maximum range in meters at which the C-RAM / AA turret or vehicle tracks and engages hostile drones (default 500m; adjust per mission as needed).";
                typeName = "NUMBER";
                defaultValue = "500";
            };
            class MinElevation: Edit {
                property = "MDU_CRAM_MinElev";
                displayName = "Minimum Safe Elevation (deg)";
                tooltip = "Turret will NOT fire below this vertical elevation angle (protects friendly troops and base buildings on the ground).";
                typeName = "NUMBER";
                defaultValue = "5";
            };
            class UseAirburst: Checkbox {
                property = "MDU_CRAM_Airburst";
                displayName = "Proximity Airburst (Flak / AHEAD)";
                tooltip = "Detonates compact timed proximity airburst puffs near tiny fast drones while firing aligned bursts (stops cleanly when out of ammo unless Unlimited Ammo is enabled).";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class UnlimitedAmmo: Checkbox {
                property = "MDU_CRAM_UnlimAmmo";
                displayName = "Unlimited Ammunition (Optional)";
                tooltip = "When enabled, automatically replenishes turret ammunition when low so C-RAM never runs dry during prolonged attacks.";
                typeName = "BOOL";
                defaultValue = "false";
            };
            class WarningSiren: Checkbox {
                property = "MDU_CRAM_Siren";
                displayName = "Sound C-RAM Incoming Klaxon";
                tooltip = "Plays a loud FOB C-RAM incoming warning klaxon while engaging hostile drones.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class DetectFiberOptic: Checkbox {
                property = "MDU_CRAM_Fiber";
                displayName = "Optical Tracking of Fiber-Optic Drones (50% Range)";
                tooltip = "Allows the C-RAM EO/optical tracker to acquire RF-immune Fiber-Optic drones at half normal range.";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class TargetFilter: Combo {
                property = "MDU_CRAM_Filter";
                displayName = "Target Priority";
                tooltip = "Engage hostile drones only, or both hostile drones and aircraft.";
                typeName = "STRING";
                defaultValue = """DRONES""";
                class Values {
                    class Drones { name = "Hostile Drones Only";           value = "DRONES"; };
                    class Air    { name = "Hostile Drones and Aircraft";   value = "AIR"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Upgrades Praetorian 1C (B_AAA_System_01_F) or any synced AA turret/vehicle (Cheetah, Tigris, ZU-23, HMG) to track micro-UAVs (including Crocus FPVs), play an incoming C-RAM klaxon, fire 3D-lead bursts with safe elevation floor, and detonate proximity airburst flak.";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 10. AI EW Specialist (Counter-EW RF Direction Finding + LAMBS / Drone Relay)
    // ========================================================================
    class MDU_Module_EWSpecialist: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: AI EW Specialist (Counter-EW)";
        icon = "\A3\ui_f\data\map\markers\military\warning_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleEWSpecialist";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class DetectRange: Edit {
                property = "MDU_EWSpec_Range";
                displayName = "Max RF DF Detection Range (m)";
                tooltip = "Maximum range in meters to detect active hostile Overdrive jammers and RF emitters (LOW jammer 220m, MED 380m, HIGH/OVERDRIVE up to this limit).";
                typeName = "NUMBER";
                defaultValue = "650";
            };
            class RelayRange: Edit {
                property = "MDU_EWSpec_Relay";
                displayName = "Intel Relay Radius (m)";
                tooltip = "Radius in meters to share fixed jammer positions with friendly AI squads (via LAMBS Danger if loaded), AI UAV Operators, and friendly drones.";
                typeName = "NUMBER";
                defaultValue = "900";
            };
            class AllowLambsArty: Checkbox {
                property = "MDU_EWSpec_Arty";
                displayName = "Allow LAMBS Artillery Call on Sustained Jamming";
                tooltip = "If LAMBS WP is loaded and friendly artillery exists, allows calling counter-EW fire when a hostile jammer transmits continuously for 12+ seconds (90s cooldown).";
                typeName = "BOOL";
                defaultValue = "true";
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Sync to AI soldiers, EW radar trucks, or a fenAIS_moduleGroup. Passively direction-finds active hostile Jammer Backpacks, Static Jammers, and RF drones, relaying fixes to nearby AI squads (LAMBS-native), UAV Operators, and counter-EW drones until eliminated.";
            sync[] = {"AnyBrain", "AnyVehicle"};
        };
    };

    // ========================================================================
    // 11. Automated Vehicle / Static HEL Anti-Drone Laser Turret (DragonFire / DE M-SHORAD)
    // ========================================================================
    class MDU_Module_LaserTurret: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: HEL Anti-Drone Laser Turret";
        icon = "\A3\ui_f\data\map\markers\military\destroy_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleLaserTurret";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class EngageRange: Edit {
                property = "MDU_HEL_Range";
                displayName = "Laser Engagement Range (m)";
                tooltip = "Maximum range in meters to optically track and thermally burn through hostile drones (including Fiber-Optic FPVs; default 700m).";
                typeName = "NUMBER";
                defaultValue = "700";
            };
            class MinElevation: Edit {
                property = "MDU_HEL_MinElev";
                displayName = "Minimum Safe Elevation (deg)";
                tooltip = "Laser will not fire below this elevation angle (protects friendly troops and ground equipment).";
                typeName = "NUMBER";
                defaultValue = "4";
            };
            class BurnTime: Edit {
                property = "MDU_HEL_BurnSec";
                displayName = "Base Burn-Through Time (seconds)";
                tooltip = "Seconds of steady automated beam required to melt a drone at close range (scales realistically with distance, rain, and fog; blocked by smoke).";
                typeName = "NUMBER";
                defaultValue = "2.6";
            };
            class TargetFilter: Combo {
                property = "MDU_HEL_Filter";
                displayName = "Target Priority";
                tooltip = "Engage hostile drones only, or both hostile drones and aircraft.";
                typeName = "STRING";
                defaultValue = """DRONES""";
                class Values {
                    class Drones { name = "Hostile Drones Only";         value = "DRONES"; };
                    class Air    { name = "Hostile Drones and Aircraft"; value = "AIR"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Upgrades any synced turret, radar vehicle, remote designator, tripod, or fenAIS_moduleGroup into an automated High-Energy Laser (HEL) C-UAS defense. Silent, zero ammunition, defeats RF-immune Fiber-Optic drones, visible brightly in NVGs/IR, attenuated by fog/rain/smoke, and manages capacitor heat.";
            sync[] = {"AnyVehicle"};
        };
    };

    // ========================================================================
    // 12. Anti-Drone Net Barrier (Custom Objects / Torn-Net Setup)
    // ========================================================================
    class MDU_Module_DroneNet: Module_F {
        scope = 2;
        scopeCurator = 2;
        curatorCanAttach = 1;
        author = "Maxwa";
        displayName = "MDU: Anti-Drone Net Barrier";
        icon = "\A3\ui_f\data\map\markers\military\box_ca.paa";
        category = "MDU_Modules";

        function = "MDU_fnc_moduleDroneNet";
        functionPriority = 1;
        isGlobal = 0;
        isTriggerActivated = 0;
        isDisposable = 1;
        is3DEN = 0;

        class Attributes: AttributesBase {
            class NetState: Combo {
                property = "MDU_DroneNet_State";
                displayName = "Net Barrier State";
                tooltip = "INTACT marks synced structures/nets as physical anti-drone barriers (catches or triggers standoff detonation). TORN marks a net panel as pre-torn/open so smart FPV drones can thread through the gap!";
                typeName = "STRING";
                defaultValue = """INTACT""";
                class Values {
                    class Intact { name = "Intact Anti-Drone Net (Blocks / Catches Drones)"; value = "INTACT"; };
                    class Torn   { name = "Pre-Torn / Open Gap (Smart FPVs Thread Through)"; value = "TORN"; };
                };
            };
            class ModuleDescription: ModuleDescription {};
        };

        class ModuleDescription: ModuleDescription {
            description = "Note: Vanilla Arma 3 CamoNets (CamoNet_*) and Wire Fences (Land_Net_Fence_*) work automatically as Anti-Drone Nets when CBA mdu_ai_camoNetsBlockDrones is enabled. Use this module to mark custom props as nets or pre-tear specific net panels to create tactical breach gaps.";
            sync[] = {"AnyVehicle"};
        };
    };
};
