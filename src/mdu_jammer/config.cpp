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
            "MDU_Antenna_Hijack",
            "MDU_Launcher_CUAS"
        };
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Data_F",
            "A3_Supplies_F_Enoch",
            "A3_Weapons_F",
            "A3_Weapons_F_Ammoboxes",
            "A3_Weapons_F_Enoch",
            "A3_Weapons_F_Enoch_Pistols_ESD",
            "A3_Weapons_F_Exp",
            "A3_Weapons_F_Launchers_Titan",
            "cba_common",
            "cba_keybinding",
            "cba_xeh",
            "mdu_core",
            "mdu_detector"
        };
    };
};

#include "ui\jammerUI.hpp"

class CfgAmmo {
    // 1) Compact C-UAS Micro-Interceptor Missile (30-1000m optical lock + proximity airburst flak!)
    class M_Titan_AA;
    class MDU_Ammo_CUAS_Micro: M_Titan_AA {
        hit = 42;
        indirectHit = 20;
        indirectHitRange = 4.5;
        fuseDistance = 12;
        thrust = 175;
        thrustTime = 6.5;
        maxSpeed = 190;
        maneuvrability = 36;
        timeToLive = 10;
        weaponLockSystem = 0;
        cmImmunity = 0.95;
    };

    // 2) Pure Config-Only Anti-Drone Shotgun-Pellet ("Multiball") Rifle Ammunition (0 scripts, 0 CPU!)
    class B_762x39_Ball_F;
    class B_556x45_Ball;
    class B_12Gauge_Pellets_Submunition;

    class MDU_B_CUAS_Pellet_762: B_762x39_Ball_F {
        hit = 3.4;
        caliber = 0.35;
        typicalSpeed = 630;
        airFriction = -0.0052;
        deflectionSlowDown = 0.45;
        tracerScale = 0.35;
    };

    class MDU_B_CUAS_Pellet_556: B_556x45_Ball {
        hit = 3.0;
        caliber = 0.32;
        typicalSpeed = 650;
        airFriction = -0.0054;
        deflectionSlowDown = 0.45;
        tracerScale = 0.35;
    };

    class MDU_Ammo_762x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        submunitionAmmo = "MDU_B_CUAS_Pellet_762";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 630;
    };

    class MDU_Ammo_545x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        submunitionAmmo = "MDU_B_CUAS_Pellet_556";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 650;
    };

    class MDU_Ammo_556x45_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        submunitionAmmo = "MDU_B_CUAS_Pellet_556";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 650;
    };

    class MDU_Ammo_65x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        submunitionAmmo = "MDU_B_CUAS_Pellet_762";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 640;
    };

    // Pure C++ 0-script experimental Mixed (50/50 FMJ Ball & 6-pellet Anti-Drone Shot)
    class MDU_Ammo_762x39_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        submunitionAmmo[] = {"B_762x39_Ball_F", 0.5, "MDU_Ammo_762x39_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 670;
    };

    class MDU_Ammo_556x45_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        submunitionAmmo[] = {"B_556x45_Ball", 0.5, "MDU_Ammo_556x45_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 720;
    };
};

class CfgMagazines {
    class Titan_AA;
    class MDU_Mag_CUAS_Micro: Titan_AA {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS Micro-Missile (30-1000m)";
        displayNameShort = "MDU Missile";
        descriptionShort = "Lightweight optical-guided micro-interceptor canister for MDU C-UAS Launcher. Proximity airburst flak kills micro-UAVs, Crocus FPVs, Tura, AP-5 and Fiber-Optic drones (30-1000m).";
        ammo = "MDU_Ammo_CUAS_Micro";
        mass = 28;
        initSpeed = 48;
    };

    class 30Rnd_762x39_Mag_F;
    class MDU_30Rnd_762x39_CUAS_Shot: 30Rnd_762x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 7.62mm Buckshot Mag (AK-47/AKM/AK-12)";
        displayNameShort = "MDU Buckshot";
        descriptionShort = "30Rnd 7.62x39mm anti-drone buckshot cartridges (6 tungsten micro-pellets per shot, effective to ~60m vs FPVs; reduced armor penetration at long range).";
        ammo = "MDU_Ammo_762x39_CUAS_Shot";
        initSpeed = 630;
        tracersEvery = 3;
    };

    class MDU_30Rnd_762x39_CUAS_Mix: 30Rnd_762x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 7.62mm 50/50 FMJ+Buckshot Mag (AK-47/AK-12)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 7.62x39mm combat-mixed magazine combining standard FMJ ball and 6-pellet anti-drone buckshot cartridges (100% native engine ballistics, 0 scripts).";
        ammo = "MDU_Ammo_762x39_CUAS_Mix";
        initSpeed = 670;
        tracersEvery = 4;
    };

    class 30Rnd_545x39_Mag_F;
    class MDU_30Rnd_545x39_CUAS_Shot: 30Rnd_545x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.45mm Buckshot Mag (AK-74/AKS-74U)";
        displayNameShort = "MDU Buckshot";
        descriptionShort = "30Rnd 5.45x39mm anti-drone buckshot cartridges (6 tungsten micro-pellets per shot, effective to ~60m vs FPVs).";
        ammo = "MDU_Ammo_545x39_CUAS_Shot";
        initSpeed = 650;
        tracersEvery = 3;
    };

    class 30Rnd_556x45_Stanag;
    class MDU_30Rnd_556x45_CUAS_Shot: 30Rnd_556x45_Stanag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.56mm Buckshot Mag (STANAG/M4/C7/SPAR)";
        displayNameShort = "MDU Buckshot";
        descriptionShort = "30Rnd 5.56x45mm STANAG anti-drone buckshot cartridges (6 tungsten micro-pellets per shot, fits M4/HK416/NAF C7/C8/SPAR, effective to ~60m vs FPVs).";
        ammo = "MDU_Ammo_556x45_CUAS_Shot";
        initSpeed = 650;
        tracersEvery = 3;
    };

    class MDU_30Rnd_556x45_CUAS_Mix: 30Rnd_556x45_Stanag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.56mm 50/50 FMJ+Buckshot Mag (STANAG/M4/C7)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 5.56x45mm STANAG combat-mixed magazine combining standard FMJ ball and 6-pellet anti-drone buckshot cartridges (100% native engine ballistics, 0 scripts).";
        ammo = "MDU_Ammo_556x45_CUAS_Mix";
        initSpeed = 720;
        tracersEvery = 4;
    };

    class 30Rnd_65x39_caseless_mag;
    class MDU_30Rnd_65x39_CUAS_Shot: 30Rnd_65x39_caseless_mag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 6.5mm Buckshot Mag (MX)";
        displayNameShort = "MDU Buckshot";
        descriptionShort = "30Rnd 6.5x39mm anti-drone buckshot cartridges (6 tungsten micro-pellets per shot, effective to ~60m vs FPVs).";
        ammo = "MDU_Ammo_65x39_CUAS_Shot";
        initSpeed = 640;
        tracersEvery = 3;
    };
};

// Zero weapon overrides — automatically compatible with Vanilla, CUP, NiArms, JCA & NAF rifles via MagazineWells!
class CfgMagazineWells {
    class AK_762x39 {
        MDU_Magazines[] = {"MDU_30Rnd_762x39_CUAS_Shot", "MDU_30Rnd_762x39_CUAS_Mix"};
    };
    class CBA_762x39_AK {
        MDU_Magazines[] = {"MDU_30Rnd_762x39_CUAS_Shot", "MDU_30Rnd_762x39_CUAS_Mix"};
    };
    class AK_545x39 {
        MDU_Magazines[] = {"MDU_30Rnd_545x39_CUAS_Shot"};
    };
    class CBA_545x39_AK {
        MDU_Magazines[] = {"MDU_30Rnd_545x39_CUAS_Shot"};
    };
    class STANAG_556x45 {
        MDU_Magazines[] = {"MDU_30Rnd_556x45_CUAS_Shot", "MDU_30Rnd_556x45_CUAS_Mix"};
    };
    class CBA_556x45_STANAG {
        MDU_Magazines[] = {"MDU_30Rnd_556x45_CUAS_Shot", "MDU_30Rnd_556x45_CUAS_Mix"};
    };
    class MX_65x39 {
        MDU_Magazines[] = {"MDU_30Rnd_65x39_CUAS_Shot"};
    };
    class CBA_65x39_MX {
        MDU_Magazines[] = {"MDU_30Rnd_65x39_CUAS_Shot"};
    };
};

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
        displayName = "MDU Scanner Antenna (1600m)";
        descriptionShort = "Long-range directional RF scanner for MDU EW Spectrum Gun (800/1600/2400m via PageUp/PageDown). Tap LMB for 60s RF Ping (IFF/Type/Alt), hold LMB for live PiP Video Intercept.";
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

    // Compact Short/Medium-Range Optical Anti-Drone Micro-Interceptor Launcher (reuses native Titan Compact 3D model!)
    class launch_B_Titan_short_F;
    class MDU_Launcher_CUAS: launch_B_Titan_short_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS Interceptor Launcher";
        baseWeapon = "MDU_Launcher_CUAS";
        descriptionShort = "Optical-guided anti-drone micro-missile launcher (30-1000m). Tracks and intercepts Crocus FPVs, Tura, AP-5, Darter and Fiber-Optic drones with proximity airburst flak.";
        magazines[] = {"MDU_Mag_CUAS_Micro"};
        magazineWell[] = {};
        modes[] = {"Single"};
        canLock = 0;
        weaponLockDelay = 0.1;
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
        maximumLoad = 100000;
        transportMaxWeapons = 500;
        transportMaxMagazines = 5000;
        transportMaxBackpacks = 100;
        class TransportWeapons {
            class _xx_MDU_EW_Gun {
                weapon = "MDU_EW_Gun";
                count = 4;
            };
            class _xx_MDU_Launcher_CUAS {
                weapon = "MDU_Launcher_CUAS";
                count = 4;
            };
            class _xx_arifle_AKM_F {
                weapon = "arifle_AKM_F";
                count = 2;
            };
            class _xx_arifle_AK12_F {
                weapon = "arifle_AK12_F";
                count = 2;
            };
            class _xx_arifle_AKS_F {
                weapon = "arifle_AKS_F";
                count = 2;
            };
            class _xx_arifle_SPAR_01_blk_F {
                weapon = "arifle_SPAR_01_blk_F";
                count = 2;
            };
            class _xx_arifle_MX_Black_F {
                weapon = "arifle_MX_Black_F";
                count = 2;
            };
            class _xx_sgun_HunterShotgun_01_F {
                weapon = "sgun_HunterShotgun_01_F";
                count = 2;
            };
        };
        class TransportMagazines {
            class _xx_MDU_Mag_CUAS_Micro {
                magazine = "MDU_Mag_CUAS_Micro";
                count = 100;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Shot {
                magazine = "MDU_30Rnd_762x39_CUAS_Shot";
                count = 100;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Mix {
                magazine = "MDU_30Rnd_762x39_CUAS_Mix";
                count = 100;
            };
            class _xx_MDU_30Rnd_545x39_CUAS_Shot {
                magazine = "MDU_30Rnd_545x39_CUAS_Shot";
                count = 100;
            };
            class _xx_MDU_30Rnd_556x45_CUAS_Shot {
                magazine = "MDU_30Rnd_556x45_CUAS_Shot";
                count = 100;
            };
            class _xx_MDU_30Rnd_556x45_CUAS_Mix {
                magazine = "MDU_30Rnd_556x45_CUAS_Mix";
                count = 100;
            };
            class _xx_MDU_30Rnd_65x39_CUAS_Shot {
                magazine = "MDU_30Rnd_65x39_CUAS_Shot";
                count = 100;
            };
            class _xx_2Rnd_12Gauge_Pellets {
                magazine = "2Rnd_12Gauge_Pellets";
                count = 100;
            };
        };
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
            class _xx_B_Carryall_oli {
                backpack = "B_Carryall_oli";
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
                count = 100;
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
            class _xx_optic_ACO_grn {
                name = "optic_ACO_grn";
                count = 8;
            };
            class _xx_optic_Holosight_blk_F {
                name = "optic_Holosight_blk_F";
                count = 4;
            };
            class _xx_optic_ERCO_blk_F {
                name = "optic_ERCO_blk_F";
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
    class MDU_CUAS_Seek {
        name = "MDU C-UAS Optical Seeker Growl";
        sound[] = {"mdu_jammer\sounds\mdu_cuas_seek.wav", 0.95, 1, 12};
        titles[] = {};
    };
    class MDU_CUAS_Lock {
        name = "MDU C-UAS Optical Lock Tone";
        sound[] = {"mdu_jammer\sounds\mdu_cuas_lock.wav", 1.05, 1, 14};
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
            class updateCuasLauncher {};
            class guideCuasMissile {};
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
