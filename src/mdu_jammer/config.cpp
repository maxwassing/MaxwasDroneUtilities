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
            "MDU_Antenna_Dazzler",
            "MDU_Launcher_CUAS",
            "MDU_UavTerminal_B",
            "MDU_UavTerminal_O",
            "MDU_UavTerminal_I"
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
            "A3_Weapons_F_Items",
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
    // 1) Compact C-UAS Micro-Interceptor Missiles (30-1000m optical lock, soft-launch, realistic G-limit & 3 specialized payloads!)
    class M_Titan_AA;
    class MDU_Ammo_CUAS_Micro: M_Titan_AA {
        hit = 28;
        indirectHit = 12;
        indirectHitRange = 3.5;
        fuseDistance = 12;
        thrust = 170;
        thrustTime = 6.5;
        maxSpeed = 190;
        maneuvrability = 28;
        timeToLive = 10;
        weaponLockSystem = 0;
        cmImmunity = 0.95;
    };

    // Non-lethal Wide-Area Anti-Swarm EMP-Pulse Interceptor (100m default RF EMP blast via CBA!)
    class MDU_Ammo_CUAS_EMP: MDU_Ammo_CUAS_Micro {
        hit = 12;
        indirectHit = 2;
        indirectHitRange = 1.5;
        maxSpeed = 175;
    };

    // Heavy Swarm-Flak Canister (heavier slower airframe, 18m triple-burst proximity flak cloud against drone swarms!)
    class MDU_Ammo_CUAS_Swarm: MDU_Ammo_CUAS_Micro {
        hit = 34;
        indirectHit = 16;
        indirectHitRange = 5.0;
        thrust = 155;
        maxSpeed = 170;
    };

    // 2) Pure Config-Only Anti-Drone Full Red-Tracer Buckshot ("Multiball") Rifle & 12GA Shotgun Ammo (0 scripts, 0 CPU!)
    class B_762x39_Ball_F;
    class B_762x51_Tracer_Red;
    class B_545x39_Ball_F;
    class B_556x45_Ball;
    class B_556x45_Ball_Tracer_Red;
    class B_65x39_Caseless;
    class B_12Gauge_Pellets_Submunition;

    // Bright red-tracer FMJ ball rounds used in 50/50 Mix magazines so EVERY shot is 100% red tracer
    class MDU_B_CUAS_FMJ_762: B_762x39_Ball_F {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.35;
        tracerStartTime = 0.005;
        tracerEndTime = 1.8;
        nvgOnly = 0;
    };

    class MDU_B_CUAS_FMJ_545: B_545x39_Ball_F {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.35;
        tracerStartTime = 0.005;
        tracerEndTime = 1.8;
        nvgOnly = 0;
    };

    class MDU_B_CUAS_FMJ_65: B_65x39_Caseless {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.35;
        tracerStartTime = 0.005;
        tracerEndTime = 1.8;
        nvgOnly = 0;
    };

    class MDU_B_CUAS_Pellet_762: B_762x39_Ball_F {
        hit = 3.4;
        caliber = 0.35;
        typicalSpeed = 630;
        airFriction = -0.0052;
        deflectionSlowDown = 0.45;
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.45;
        tracerStartTime = 0.005;
        tracerEndTime = 1.8;
        nvgOnly = 0;
    };

    class MDU_B_CUAS_Pellet_762_Yel: MDU_B_CUAS_Pellet_762 {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_yellow";
    };

    class MDU_B_CUAS_Pellet_762_Grn: MDU_B_CUAS_Pellet_762 {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_green";
    };

    class MDU_B_CUAS_Pellet_762_Wht: MDU_B_CUAS_Pellet_762 {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_white";
    };

    class MDU_B_CUAS_Pellet_556: B_556x45_Ball_Tracer_Red {
        hit = 3.0;
        caliber = 0.32;
        typicalSpeed = 650;
        airFriction = -0.0054;
        deflectionSlowDown = 0.45;
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.40;
        tracerStartTime = 0.005;
        tracerEndTime = 1.8;
        nvgOnly = 0;
    };

    // High-density 12-Gauge tungsten anti-drone pellets (inherits native BIS red-tracer class for vivid daylight visibility!)
    class MDU_B_CUAS_Pellet_12GA: B_762x51_Tracer_Red {
        hit = 3.8;
        caliber = 0.38;
        typicalSpeed = 548;
        airFriction = -0.0038;
        deflectionSlowDown = 0.45;
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 2.20;
        tracerStartTime = 0.001;
        tracerEndTime = 2.4;
        nvgOnly = 0;
    };

    // Heavy high-velocity 12-Gauge Anti-Drone & Anti-UGV Red-Tracer Tungsten Slug (0-250m, boosted penetration!)
    class MDU_Ammo_12GA_CUAS_Slug: B_762x51_Tracer_Red {
        hit = 28;
        caliber = 1.40;
        typicalSpeed = 600;
        airFriction = -0.0018;
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 2.60;
        tracerStartTime = 0.001;
        tracerEndTime = 2.6;
        nvgOnly = 0;
    };

    // Realistic FRAG-12 HEDP 12-Gauge Fin-Stabilized Micro-Shaped-Charge Slug (0-220m):
    // Disables UGVs & unarmored vehicles, damages APC tires/optics/light armor on repeated hits, ineffective vs MBT hull!
    class MDU_Ammo_12GA_FRAG12: MDU_Ammo_12GA_CUAS_Slug {
        hit = 52;
        caliber = 2.60;
        explosive = 0.55;
        indirectHit = 14;
        indirectHitRange = 2.8;
        typicalSpeed = 480;
        airFriction = -0.0014;
        craterEffects = "ExploAmmoCrater";
        explosionEffects = "ExploAmmoExplosion";
        SoundSetExplosion[] = {"Shell19mm25mm_Exp_SoundSet"};
        tracerScale = 2.70;
    };

    // Rifle 6-pellet Full Red-Tracer Buckshot (parent ALSO carries red tracer flags so submunitions always render tracers!)
    class MDU_Ammo_762x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo = "MDU_B_CUAS_Pellet_762";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 630;
    };

    class MDU_Ammo_762x39_CUAS_Shot_Yel: MDU_Ammo_762x39_CUAS_Shot {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_yellow";
        submunitionAmmo = "MDU_B_CUAS_Pellet_762_Yel";
    };

    class MDU_Ammo_762x39_CUAS_Shot_Grn: MDU_Ammo_762x39_CUAS_Shot {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_green";
        submunitionAmmo = "MDU_B_CUAS_Pellet_762_Grn";
    };

    class MDU_Ammo_762x39_CUAS_Shot_Wht: MDU_Ammo_762x39_CUAS_Shot {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_white";
        submunitionAmmo = "MDU_B_CUAS_Pellet_762_Wht";
    };

    class MDU_Ammo_545x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo = "MDU_B_CUAS_Pellet_556";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 650;
    };

    class MDU_Ammo_556x45_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo = "MDU_B_CUAS_Pellet_556";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 650;
    };

    class MDU_Ammo_65x39_CUAS_Shot: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo = "MDU_B_CUAS_Pellet_762";
        submunitionConeType[] = {"poissondisc", 6};
        submunitionConeAngle = 1.45;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 640;
    };

    // Pure C++ 0-script Hybrid Mixed (50/50 Red-Tracer FMJ Ball & 6-pellet Full Red-Tracer Buckshot) for ALL 4 rifle calibers!
    class MDU_Ammo_762x39_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo[] = {"MDU_B_CUAS_FMJ_762", 0.5, "MDU_Ammo_762x39_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 670;
    };

    class MDU_Ammo_545x39_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo[] = {"MDU_B_CUAS_FMJ_545", 0.5, "MDU_Ammo_545x39_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 720;
    };

    class MDU_Ammo_556x45_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo[] = {"B_556x45_Ball_Tracer_Red", 0.5, "MDU_Ammo_556x45_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 720;
    };

    class MDU_Ammo_65x39_CUAS_Mix: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 1.30;
        tracerStartTime = 0.001;
        tracerEndTime = 1.6;
        nvgOnly = 0;
        submunitionAmmo[] = {"MDU_B_CUAS_FMJ_65", 0.5, "MDU_Ammo_65x39_CUAS_Shot", 0.5};
        submunitionConeType[] = {"random", 1};
        submunitionConeAngle = 0.04;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 710;
    };

    // 12-Gauge C-UAS Tungsten Full-Choke Red-Tracer Buckshot (12 bright red-tracer pellets, 1.15 deg -> lethal vs FPVs 0-85m!)
    class MDU_Ammo_12GA_CUAS_Tungsten: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        tracerScale = 2.10;
        tracerStartTime = 0.001;
        tracerEndTime = 2.0;
        nvgOnly = 0;
        submunitionAmmo = "MDU_B_CUAS_Pellet_12GA";
        submunitionConeType[] = {"poissondisc", 12};
        submunitionConeAngle = 1.15;
        triggerTime = 0.0005;
        simulationStep = 0.0005;
        typicalSpeed = 548;
    };

    // 12-Gauge C-UAS Airburst Flak 55m (flies ~55m as bright red tracer slug, then bursts mid-air into 14 bright red tungsten flak pellets!)
    class MDU_Ammo_12GA_CUAS_FlakSlug: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        hit = 14;
        caliber = 0.6;
        tracerScale = 2.40;
        tracerStartTime = 0.001;
        tracerEndTime = 0.50;
        nvgOnly = 0;
        airFriction = -0.0022;
        typicalSpeed = 548;
        submunitionAmmo = "MDU_B_CUAS_Pellet_12GA";
        submunitionConeType[] = {"poissondisc", 14};
        submunitionConeAngle = 3.0;
        triggerTime = 0.10;
        simulationStep = 0.005;
    };

    // 12-Gauge C-UAS Long-Range Airburst Flak 100m (flies ~100m as bright red tracer slug, then bursts into 16 tungsten flak pellets for 95-165m!)
    class MDU_Ammo_12GA_CUAS_FlakLR: B_12Gauge_Pellets_Submunition {
        model = "\A3\Weapons_f\Data\bullettracer\tracer_red";
        hit = 16;
        caliber = 0.65;
        tracerScale = 2.50;
        tracerStartTime = 0.001;
        tracerEndTime = 0.60;
        nvgOnly = 0;
        airFriction = -0.0019;
        typicalSpeed = 560;
        submunitionAmmo = "MDU_B_CUAS_Pellet_12GA";
        submunitionConeType[] = {"poissondisc", 16};
        submunitionConeAngle = 2.7;
        triggerTime = 0.185;
        simulationStep = 0.005;
    };

    // 3) Disposable Anti-Drone Net Launcher Tube (Ptashka / Osa / Setkomet style, 35m weighted Kevlar net!)
    class SmokeShell;
    class MDU_Ammo_NetLauncher: SmokeShell {
        model = "\A3\Weapons_F\Ammo\flare_yellow.p3d";
        hit = 0;
        indirectHit = 0;
        indirectHitRange = 0;
        timeToLive = 1.0;
        smokeColor[] = {0, 0, 0, 0};
        effectsSmoke = "";
        explosionEffects = "";
        craterEffects = "";
        soundHit[] = {"", 0, 1};
        SoundSetExplosion[] = {};
        ace_advanced_throwing_enablePickUp = 0;
        ace_frag_enabled = 0;
    };

    // 4) 40mm UGL Tube-Launched Drones (DefendTex Drone40 style) & Raytheon Pike SAL Laser-Guided Mini-Missile!
    class G_40mm_Smoke;
    class MDU_Ammo_40mm_Drone40_Recon: G_40mm_Smoke {
        hit = 0;
        indirectHit = 0;
        indirectHitRange = 0;
        timeToLive = 6.0;
        smokeColor[] = {0, 0, 0, 0};
        effectsSmoke = "";
        explosionEffects = "";
        craterEffects = "";
        soundHit[] = {"", 0, 1};
        SoundSetExplosion[] = {};
        ace_frag_enabled = 0;
    };
    class MDU_Ammo_40mm_Drone40_HE: MDU_Ammo_40mm_Drone40_Recon {};
    class MDU_Ammo_40mm_Drone40_Jammer: MDU_Ammo_40mm_Drone40_Recon {};

    // Soft-launch 40mm Pike carrier shell (ignites rocket motor ~14m ahead of barrel for 0 backblast!)
    class MDU_Ammo_40mm_Pike_Launch: MDU_Ammo_40mm_Drone40_Recon {
        timeToLive = 1.5;
    };

    // 2nd-stage Raytheon Pike 40mm Semi-Active Laser (SAL) Mini-Missile (up to 2000m range, precision HEDP bunker/MRAP!)
    class MDU_Ammo_40mm_Pike_Motor: M_Titan_AA {
        hit = 210;
        indirectHit = 55;
        indirectHitRange = 6.0;
        caliber = 4.5;
        explosive = 0.55;
        fuseDistance = 12;
        thrust = 140;
        thrustTime = 14;
        maxSpeed = 165;
        maneuvrability = 26;
        timeToLive = 16;
        weaponLockSystem = 0;
        cmImmunity = 1.0;
    };
};

class CfgMagazines {
    class SmokeShell;
    class MDU_NetLauncher_Tube: SmokeShell {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Anti-Drone Net Tube (35m)";
        displayNameShort = "NET TUBE";
        descriptionShort = "Disposable twist-to-fire anti-drone net launcher tube (Ptashka / Setkomet style, 35m). Select via Ctrl+G and press G (or ACE Shift+G) while aiming at a drone to launch a 3.5m weighted Kevlar net that tangles RF and Fiber-Optic FPVs.";
        model = "\A3\Weapons_F\Ammo\flare_yellow.p3d";
        picture = "\mdu_jammer\data\mdu_net_tube_ca.paa";
        ammo = "MDU_Ammo_NetLauncher";
        count = 1;
        mass = 11;
        initSpeed = 24;
        nameSound = "smokeshell";
    };

    class Titan_AA;
    class MDU_Mag_CUAS_Micro: Titan_AA {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS Micro-Missile (30-1000m)";
        displayNameShort = "MDU Micro";
        descriptionShort = "Lightweight optical-guided micro-interceptor canister for MDU C-UAS Launcher. 5.5m proximity airburst flak kills micro-UAVs, Crocus FPVs, Tura, AP-5 and Fiber-Optic drones (30-1000m).";
        picture = "\mdu_jammer\data\mdu_cuas_micro_ca.paa";
        ammo = "MDU_Ammo_CUAS_Micro";
        mass = 28;
        initSpeed = 48;
    };

    class MDU_Mag_CUAS_EMP: MDU_Mag_CUAS_Micro {
        displayName = "MDU C-UAS EMP-Pulse Canister (100m Anti-Swarm)";
        displayNameShort = "MDU EMP 100m";
        descriptionShort = "Heavy non-lethal wide-area RF EMP interceptor canister (mass 50). Triggers a 100m RF EMP airburst (CBA adjustable) dropping entire RF drone swarms safely in FALL mode. Fiber-Optic drones remain RF-immune.";
        picture = "\mdu_jammer\data\mdu_cuas_emp_ca.paa";
        ammo = "MDU_Ammo_CUAS_EMP";
        mass = 50;
        initSpeed = 44;
    };

    class MDU_Mag_CUAS_Swarm: MDU_Mag_CUAS_Micro {
        displayName = "MDU C-UAS Swarm-Flak Canister (18m Anti-Cluster)";
        displayNameShort = "MDU Flak 18m";
        descriptionShort = "Heavy anti-swarm optical-guided canister (mass 45). Detonates in an 18m triple-burst airburst flak cloud to clear clustered FPV and UAV swarms (including Fiber-Optic).";
        picture = "\mdu_jammer\data\mdu_cuas_swarm_ca.paa";
        ammo = "MDU_Ammo_CUAS_Swarm";
        mass = 45;
        initSpeed = 44;
    };

    class 30Rnd_762x39_Mag_F;
    class MDU_30Rnd_762x39_CUAS_Shot: 30Rnd_762x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 7.62mm Red-Tracer Buckshot (AK-47/AKM/AK-12)";
        displayNameShort = "MDU Tr.Red";
        descriptionShort = "30Rnd 7.62x39mm anti-drone tungsten red-tracer buckshot (6 full red-tracer pellets per shot, effective to ~65m vs FPVs; reduced armor penetration at long range).";
        picture = "\mdu_jammer\data\mdu_mag_ak762_shot_ca.paa";
        ammo = "MDU_Ammo_762x39_CUAS_Shot";
        initSpeed = 630;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class MDU_30Rnd_762x39_CUAS_Shot_Yel: MDU_30Rnd_762x39_CUAS_Shot {
        displayName = "MDU 7.62mm Yellow-Tracer Buckshot (AK-47/AKM/AK-12)";
        displayNameShort = "MDU Tr.Yel";
        descriptionShort = "30Rnd 7.62x39mm anti-drone tungsten yellow/gold-tracer buckshot (6 full yellow-tracer pellets per shot, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_ak762_yel_ca.paa";
        ammo = "MDU_Ammo_762x39_CUAS_Shot_Yel";
    };

    class MDU_30Rnd_762x39_CUAS_Shot_Grn: MDU_30Rnd_762x39_CUAS_Shot {
        displayName = "MDU 7.62mm Green-Tracer Buckshot (AK-47/AKM/AK-12)";
        displayNameShort = "MDU Tr.Grn";
        descriptionShort = "30Rnd 7.62x39mm anti-drone tungsten green-tracer buckshot (6 full green-tracer pellets per shot, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_ak762_grn_ca.paa";
        ammo = "MDU_Ammo_762x39_CUAS_Shot_Grn";
    };

    class MDU_30Rnd_762x39_CUAS_Shot_Wht: MDU_30Rnd_762x39_CUAS_Shot {
        displayName = "MDU 7.62mm White-Tracer Buckshot (AK-47/AKM/AK-12)";
        displayNameShort = "MDU Tr.Wht";
        descriptionShort = "30Rnd 7.62x39mm anti-drone tungsten white-tracer buckshot (6 full white-tracer pellets per shot, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_ak762_wht_ca.paa";
        ammo = "MDU_Ammo_762x39_CUAS_Shot_Wht";
    };

    class MDU_30Rnd_762x39_CUAS_Mix: 30Rnd_762x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 7.62mm 50/50 Red-Tracer FMJ+Buckshot (AK-47/AK-12)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 7.62x39mm combat-mixed magazine combining red-tracer FMJ ball and 6-pellet full red-tracer buckshot (100% native engine ballistics, 0 scripts).";
        picture = "\mdu_jammer\data\mdu_mag_ak762_mix_ca.paa";
        ammo = "MDU_Ammo_762x39_CUAS_Mix";
        initSpeed = 670;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class 30Rnd_545x39_Mag_F;
    class MDU_30Rnd_545x39_CUAS_Shot: 30Rnd_545x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.45mm Red-Tracer Buckshot (AK-74/AKS-74U)";
        displayNameShort = "MDU Tr.Buck";
        descriptionShort = "30Rnd 5.45x39mm anti-drone tungsten red-tracer buckshot (6 full red-tracer pellets per shot, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_ak545_shot_ca.paa";
        ammo = "MDU_Ammo_545x39_CUAS_Shot";
        initSpeed = 650;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class MDU_30Rnd_545x39_CUAS_Mix: 30Rnd_545x39_Mag_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.45mm 50/50 Red-Tracer FMJ+Buckshot (AK-74/AKS-74U)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 5.45x39mm combat-mixed magazine combining red-tracer FMJ ball and 6-pellet full red-tracer buckshot (100% native engine ballistics, 0 scripts).";
        picture = "\mdu_jammer\data\mdu_mag_ak545_mix_ca.paa";
        ammo = "MDU_Ammo_545x39_CUAS_Mix";
        initSpeed = 720;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class 30Rnd_556x45_Stanag;
    class MDU_30Rnd_556x45_CUAS_Shot: 30Rnd_556x45_Stanag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.56mm Red-Tracer Buckshot (STANAG/M4/C7/SPAR)";
        displayNameShort = "MDU Tr.Buck";
        descriptionShort = "30Rnd 5.56x45mm STANAG anti-drone tungsten red-tracer buckshot (6 full red-tracer pellets per shot, fits M4/HK416/NAF C7/C8/SPAR, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_stanag_shot_ca.paa";
        ammo = "MDU_Ammo_556x45_CUAS_Shot";
        initSpeed = 650;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class MDU_30Rnd_556x45_CUAS_Mix: 30Rnd_556x45_Stanag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 5.56mm 50/50 Red-Tracer FMJ+Buckshot (STANAG/M4/C7)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 5.56x45mm STANAG combat-mixed magazine combining red-tracer FMJ ball and 6-pellet full red-tracer buckshot (100% native engine ballistics, 0 scripts).";
        picture = "\mdu_jammer\data\mdu_mag_stanag_mix_ca.paa";
        ammo = "MDU_Ammo_556x45_CUAS_Mix";
        initSpeed = 720;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class 30Rnd_65x39_caseless_mag;
    class MDU_30Rnd_65x39_CUAS_Shot: 30Rnd_65x39_caseless_mag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 6.5mm Red-Tracer Buckshot (MX)";
        displayNameShort = "MDU Tr.Buck";
        descriptionShort = "30Rnd 6.5x39mm anti-drone tungsten red-tracer buckshot (6 full red-tracer pellets per shot, effective to ~65m vs FPVs).";
        picture = "\mdu_jammer\data\mdu_mag_mx65_shot_ca.paa";
        ammo = "MDU_Ammo_65x39_CUAS_Shot";
        initSpeed = 640;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    class MDU_30Rnd_65x39_CUAS_Mix: 30Rnd_65x39_caseless_mag {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 6.5mm 50/50 Red-Tracer FMJ+Buckshot (MX)";
        displayNameShort = "MDU 50/50 Mix";
        descriptionShort = "30Rnd 6.5x39mm combat-mixed magazine combining red-tracer FMJ ball and 6-pellet full red-tracer buckshot (100% native engine ballistics, 0 scripts).";
        picture = "\mdu_jammer\data\mdu_mag_mx65_mix_ca.paa";
        ammo = "MDU_Ammo_65x39_CUAS_Mix";
        initSpeed = 710;
        tracersEvery = 1;
        lastRoundsTracer = 4;
    };

    // 12-Gauge Anti-Drone Full Red-Tracer Tungsten Buckshot, Airburst Flak (55m & 100m), Heavy Slug & FRAG-12 HEDP
    class 2Rnd_12Gauge_Pellets;
    class MDU_2Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 2Rnd Red-Tracer Tungsten Buckshot (Kozlice)";
        displayNameShort = "12G Tungsten";
        descriptionShort = "2Rnd 12GA full-choke tungsten anti-drone buckshot (12 full red-tracer pellets, tight spread lethal vs FPVs up to ~85m).";
        picture = "\mdu_jammer\data\mdu_12ga_tungsten_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_Tungsten";
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 2;
    };

    class MDU_2Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 2Rnd Airburst Flak 55m (Kozlice, 50-110m)";
        displayNameShort = "12G Flak 55m";
        descriptionShort = "2Rnd 12GA timed airburst anti-drone slug. Flies ~55m as a bright red tracer slug then bursts mid-air into 14 red-tracer tungsten flak pellets (50-110m!).";
        picture = "\mdu_jammer\data\mdu_12ga_flak_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_FlakSlug";
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 2;
    };

    // --- MZF512 (GM HK 512) 7-Round Anti-Drone Suite (5 specialized C-UAS variants!) ---
    class MDU_7Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 7Rnd Red-Tracer Tungsten Buckshot (MZF512, 0-85m)";
        displayNameShort = "12G Tungsten";
        descriptionShort = "7Rnd 12GA full-choke tungsten anti-drone buckshot for MZF512 (12 full red-tracer pellets, lethal vs FPVs 0-85m).";
        picture = "\mdu_jammer\data\mdu_12ga_tungsten_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_Tungsten";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 7;
        mass = 12;
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 7;
    };

    class MDU_7Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 7Rnd Airburst Flak 55m (MZF512, 50-110m)";
        displayNameShort = "12G Flak 55m";
        descriptionShort = "7Rnd 12GA timed airburst anti-drone flak for MZF512. Flies ~55m as a bright red tracer slug then bursts mid-air into 14 red-tracer tungsten flak pellets (50-110m!).";
        picture = "\mdu_jammer\data\mdu_12ga_flak_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_FlakSlug";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 7;
        mass = 12;
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 7;
    };

    class MDU_7Rnd_12GA_CUAS_FlakLR: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 7Rnd Airburst Flak 100m (MZF512, 95-165m)";
        displayNameShort = "12G Flak 100m";
        descriptionShort = "7Rnd 12GA long-range timed airburst anti-drone flak for MZF512. Flies ~100m as a bright red tracer slug then bursts mid-air into 16 red-tracer tungsten flak pellets (95-165m!).";
        picture = "\mdu_jammer\data\mdu_12ga_flaklr_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_FlakLR";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 7;
        mass = 12;
        initSpeed = 560;
        tracersEvery = 1;
        lastRoundsTracer = 7;
    };

    class MDU_7Rnd_12GA_CUAS_Slug: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 7Rnd Heavy Anti-Drone Tracer Slug (MZF512, 0-250m)";
        displayNameShort = "12G Tr.Slug";
        descriptionShort = "7Rnd 12GA high-velocity bright red tracer precision anti-drone slug for MZF512 (600 m/s, effective 0-250m vs hover drones and medium UAVs).";
        picture = "\mdu_jammer\data\mdu_12ga_slug_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_Slug";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 7;
        mass = 12;
        initSpeed = 600;
        tracersEvery = 1;
        lastRoundsTracer = 7;
    };

    class MDU_7Rnd_12GA_CUAS_FRAG12: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 7Rnd FRAG-12 HEDP Anti-UGV Slug (MZF512, 0-220m)";
        displayNameShort = "12G FRAG-12";
        descriptionShort = "7Rnd 12GA fin-stabilized FRAG-12 HEDP micro-shaped-charge slug for MZF512 (0-220m). Disables UGVs and light vehicles, damages light APC tires and optics, ineffective against main battle tanks.";
        picture = "\mdu_jammer\data\mdu_12ga_frag12_ca.paa";
        ammo = "MDU_Ammo_12GA_FRAG12";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 7;
        mass = 14;
        initSpeed = 480;
        tracersEvery = 1;
        lastRoundsTracer = 7;
    };

    // --- Western Sahara AA-40 20-Round Drum Anti-Drone Suite ---
    class MDU_20Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 20Rnd Red-Tracer Tungsten Buckshot (AA-40, 0-85m)";
        displayNameShort = "12G Tungsten";
        descriptionShort = "20Rnd drum of 12GA full-choke tungsten anti-drone buckshot for AA-40 (12 full red-tracer pellets, lethal vs FPVs 0-85m).";
        picture = "\mdu_jammer\data\mdu_12ga_drum_tungsten_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_Tungsten";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 20;
        mass = 36;
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 20;
    };

    class MDU_20Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 20Rnd Airburst Flak 55m (AA-40, 50-110m)";
        displayNameShort = "12G Flak 55m";
        descriptionShort = "20Rnd drum of 12GA timed airburst anti-drone flak slugs for AA-40. Bursts at ~55m into 14 red-tracer tungsten flak pellets (50-110m!).";
        picture = "\mdu_jammer\data\mdu_12ga_drum_flak_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_FlakSlug";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 20;
        mass = 36;
        initSpeed = 548;
        tracersEvery = 1;
        lastRoundsTracer = 20;
    };

    class MDU_20Rnd_12GA_CUAS_FlakLR: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 20Rnd Airburst Flak 100m (AA-40, 95-165m)";
        displayNameShort = "12G Flak 100m";
        descriptionShort = "20Rnd drum of 12GA long-range timed airburst anti-drone flak slugs for AA-40. Bursts at ~100m into 16 red-tracer tungsten flak pellets (95-165m!).";
        picture = "\mdu_jammer\data\mdu_12ga_drum_flaklr_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_FlakLR";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 20;
        mass = 36;
        initSpeed = 560;
        tracersEvery = 1;
        lastRoundsTracer = 20;
    };

    class MDU_20Rnd_12GA_CUAS_Slug: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 20Rnd Heavy Anti-Drone Tracer Slug (AA-40, 0-250m)";
        displayNameShort = "12G Tr.Slug";
        descriptionShort = "20Rnd drum of 12GA high-velocity bright red tracer precision anti-drone slugs for AA-40 (0-250m).";
        picture = "\mdu_jammer\data\mdu_12ga_drum_slug_ca.paa";
        ammo = "MDU_Ammo_12GA_CUAS_Slug";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 20;
        mass = 36;
        initSpeed = 600;
        tracersEvery = 1;
        lastRoundsTracer = 20;
    };

    class MDU_20Rnd_12GA_CUAS_FRAG12: 2Rnd_12Gauge_Pellets {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 12GA 20Rnd FRAG-12 HEDP Anti-UGV Slug (AA-40, 0-220m)";
        displayNameShort = "12G FRAG-12";
        descriptionShort = "20Rnd drum of 12GA fin-stabilized FRAG-12 HEDP micro-shaped-charge slugs for AA-40 (0-220m). Disables UGVs and light vehicles, light damage vs APCs, ineffective vs tanks.";
        picture = "\mdu_jammer\data\mdu_12ga_drum_frag12_ca.paa";
        ammo = "MDU_Ammo_12GA_FRAG12";
        modelSpecial = "";
        modelSpecialIsProxy = 0;
        count = 20;
        mass = 42;
        initSpeed = 480;
        tracersEvery = 1;
        lastRoundsTracer = 20;
    };
    // --- 40mm UGL Tube-Launched Drones (Drone40) & Pike SAL Laser Mini-Missile ---
    class 1Rnd_HE_Grenade_shell;
    class MDU_1Rnd_40mm_Drone40_Recon: 1Rnd_HE_Grenade_shell {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 40mm Drone40 Recon/Laser (UGL)";
        displayNameShort = "Drone40 ISR";
        descriptionShort = "Tube-launched 40mm folding quadcopter (DefendTex Drone40). Unfolds at flight apex into an EO/TI Recon and Laser Designator UAV that streams targets to your AR Visor and auto-links your UAV Terminal.";
        picture = "\mdu_jammer\data\mdu_40mm_drone_recon_ca.paa";
        ammo = "MDU_Ammo_40mm_Drone40_Recon";
        count = 1;
        mass = 6;
        initSpeed = 76;
    };

    class MDU_1Rnd_40mm_Drone40_HE: MDU_1Rnd_40mm_Drone40_Recon {
        displayName = "MDU 40mm Drone40 HE Loitering Strike (UGL)";
        displayNameShort = "Drone40 HE";
        descriptionShort = "Tube-launched 40mm folding loitering munition (Drone40 HE). Unfolds at apex into a compact strike drone that hunts enemies ahead or dives onto an active friendly laser spot.";
        picture = "\mdu_jammer\data\mdu_40mm_drone_he_ca.paa";
        ammo = "MDU_Ammo_40mm_Drone40_HE";
        mass = 7;
        initSpeed = 74;
    };

    class MDU_1Rnd_40mm_Drone40_Jammer: MDU_1Rnd_40mm_Drone40_Recon {
        displayName = "MDU 40mm Drone40 Airborne RF Jammer 65m (UGL)";
        displayNameShort = "Drone40 EW";
        descriptionShort = "Tube-launched 40mm folding EW drone (Drone40 Jammer). Unfolds over the target area and radiates a 65m airborne RF jamming bubble for ~95 seconds to suppress enemy drones overhead.";
        picture = "\mdu_jammer\data\mdu_40mm_drone_jam_ca.paa";
        ammo = "MDU_Ammo_40mm_Drone40_Jammer";
        mass = 7;
        initSpeed = 74;
    };

    class MDU_1Rnd_40mm_Pike_SAL: 1Rnd_HE_Grenade_shell {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU 40mm Pike SAL Laser Mini-Missile (2000m, UGL)";
        displayNameShort = "40mm Pike";
        descriptionShort = "40mm Semi-Active Laser (SAL) guided mini-missile fired from any standard UGL (Raytheon Pike). Soft-launches ~14m ahead, ignites its rocket motor, and homes onto any active laser target up to 2000m (or flies flat unguided).";
        picture = "\mdu_jammer\data\mdu_40mm_pike_sal_ca.paa";
        ammo = "MDU_Ammo_40mm_Pike_Launch";
        count = 1;
        mass = 8;
        initSpeed = 52;
    };
};

// Zero weapon overrides — automatically compatible with Vanilla, GM, WS, CUP, NiArms, JCA and NAF rifles & shotguns via MagazineWells!
class CfgMagazineWells {
    class UGL_40x36 {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class 3UGL_40x36 {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class CBA_40mm_M203 {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class CBA_40mm_M203_6rnds {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class CBA_40mm_EGLM {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class CBA_40mm_3GL {
        MDU_Magazines[] = {"MDU_1Rnd_40mm_Drone40_Recon", "MDU_1Rnd_40mm_Drone40_HE", "MDU_1Rnd_40mm_Drone40_Jammer", "MDU_1Rnd_40mm_Pike_SAL"};
    };
    class AK_762x39 {
        MDU_Magazines[] = {"MDU_30Rnd_762x39_CUAS_Shot", "MDU_30Rnd_762x39_CUAS_Shot_Yel", "MDU_30Rnd_762x39_CUAS_Shot_Grn", "MDU_30Rnd_762x39_CUAS_Shot_Wht", "MDU_30Rnd_762x39_CUAS_Mix"};
    };
    class CBA_762x39_AK {
        MDU_Magazines[] = {"MDU_30Rnd_762x39_CUAS_Shot", "MDU_30Rnd_762x39_CUAS_Shot_Yel", "MDU_30Rnd_762x39_CUAS_Shot_Grn", "MDU_30Rnd_762x39_CUAS_Shot_Wht", "MDU_30Rnd_762x39_CUAS_Mix"};
    };
    class AK_545x39 {
        MDU_Magazines[] = {"MDU_30Rnd_545x39_CUAS_Shot", "MDU_30Rnd_545x39_CUAS_Mix"};
    };
    class CBA_545x39_AK {
        MDU_Magazines[] = {"MDU_30Rnd_545x39_CUAS_Shot", "MDU_30Rnd_545x39_CUAS_Mix"};
    };
    class STANAG_556x45 {
        MDU_Magazines[] = {"MDU_30Rnd_556x45_CUAS_Shot", "MDU_30Rnd_556x45_CUAS_Mix"};
    };
    class CBA_556x45_STANAG {
        MDU_Magazines[] = {"MDU_30Rnd_556x45_CUAS_Shot", "MDU_30Rnd_556x45_CUAS_Mix"};
    };
    class MX_65x39 {
        MDU_Magazines[] = {"MDU_30Rnd_65x39_CUAS_Shot", "MDU_30Rnd_65x39_CUAS_Mix"};
    };
    class CBA_65x39_MX {
        MDU_Magazines[] = {"MDU_30Rnd_65x39_CUAS_Shot", "MDU_30Rnd_65x39_CUAS_Mix"};
    };
    class HunterShotgun_01_12GA {
        MDU_Magazines[] = {"MDU_2Rnd_12GA_CUAS_Tungsten", "MDU_2Rnd_12GA_CUAS_Flak"};
    };
    class CBA_12g_2rnds {
        MDU_Magazines[] = {"MDU_2Rnd_12GA_CUAS_Tungsten", "MDU_2Rnd_12GA_CUAS_Flak"};
    };
    class gm_magazineWell_12ga_7rnd {
        MDU_Magazines[] = {"MDU_7Rnd_12GA_CUAS_Tungsten", "MDU_7Rnd_12GA_CUAS_Flak", "MDU_7Rnd_12GA_CUAS_FlakLR", "MDU_7Rnd_12GA_CUAS_Slug", "MDU_7Rnd_12GA_CUAS_FRAG12"};
    };
    class CBA_12g_7rnds {
        MDU_Magazines[] = {"MDU_7Rnd_12GA_CUAS_Tungsten", "MDU_7Rnd_12GA_CUAS_Flak", "MDU_7Rnd_12GA_CUAS_FlakLR", "MDU_7Rnd_12GA_CUAS_Slug", "MDU_7Rnd_12GA_CUAS_FRAG12"};
    };
    class AA40_12Gauge {
        MDU_Magazines[] = {"MDU_20Rnd_12GA_CUAS_Tungsten", "MDU_20Rnd_12GA_CUAS_Flak", "MDU_20Rnd_12GA_CUAS_FlakLR", "MDU_20Rnd_12GA_CUAS_Slug", "MDU_20Rnd_12GA_CUAS_FRAG12"};
    };
};

class CfgWeapons {
    class CBA_MiscItem;
    class CBA_MiscItem_ItemInfo;

    // Register MDU Disposable Net Launcher Tube in vanilla + ACE Throw weapon
    class GrenadeLauncher;
    class Throw: GrenadeLauncher {
        muzzles[] += {"MDU_NetLauncher_Muzzle"};
        class ThrowMuzzle;
        class MDU_NetLauncher_Muzzle: ThrowMuzzle {
            magazines[] = {"MDU_NetLauncher_Tube"};
        };
    };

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

    // Custom MDU Antennas matching authentic RF hardware silhouettes:
    //   - MDU_Antenna_Scanner : flat triangular LPDA wideband directional scanner (muzzle_antenna_01_f)
    //   - MDU_Antenna_Hijack  : multi-element command-link transceiver (muzzle_antenna_02_f)
    //   - MDU_Antenna_Jammer  : high-power cylindrical radome EMP jammer (muzzle_antenna_03_f)
    class muzzle_antenna_01_f;
    class muzzle_antenna_02_f;
    class muzzle_antenna_03_f;

    class MDU_Antenna_Scanner: muzzle_antenna_01_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Scanner Antenna (LPDA 1600m)";
        descriptionShort = "Flat triangular LPDA wideband directional RF scanner for MDU EW Spectrum Gun (800/1600/2400m via PageUp/PageDown). Hold LMB to decode IFF and share 3D AR tags with your team (faster and 5-min persistence with Sensor Backpack).";
    };

    class MDU_Antenna_Hijack: muzzle_antenna_02_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Hijack Antenna (400m)";
        descriptionShort = "Multi-element command-link RF capture antenna for MDU EW Spectrum Gun (200/400/600m via PageUp/PageDown). Hold Fire while aiming at an enemy RF drone/UGV to hijack it.";
    };

    class MDU_Antenna_Jammer: muzzle_antenna_03_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU EMP Jammer Antenna (400m)";
        descriptionShort = "Cylindrical directional EMP/RF anti-drone antenna for MDU EW Spectrum Gun (200/400/600m via PageUp/PageDown). Hold Fire to knock drones/UGVs out of control.";
    };

    class MDU_Antenna_Dazzler: muzzle_antenna_03_f {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Optical Laser Dazzler (450nm, Anti-Fiber)";
        picture = "\mdu_jammer\data\mdu_ant_dazzler_ca.paa";
        descriptionShort = "Directional 450nm blue-violet (optional 532nm green) optical/IR laser dazzler module for MDU EW Spectrum Gun (150/300/450m via PageUp/PageDown). Blinds AI and PvP drone optics INCLUDING Fiber-Optic FPVs and suppresses infantry within 100m; sustained close-range beam (180m) can burn out drone sensors.";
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
        picture = "\mdu_jammer\data\mdu_ew_gun_ca.paa";
        // Use RscWeaponEmpty so Contact DLC's heavy RscWeaponSpectrumAnalyzer / BIN_fnc_addSignal / floating ADS screen
        // NEVER loads (even with -mod=contact!). MDU drives the physical 3D pistol LCD (Muzzle_1..10) directly instead!
        weaponInfoType = "RscWeaponEmpty";
        discreteDistance[] = {};
        discreteDistanceInitIndex = 0;
        optics = 0;
        inertia = 0.2;
        aimTransitionSpeed = 1.5;
        descriptionShort = "Modular Electronic Warfare Spectrum Gun. Attach MDU Scanner, EMP Jammer, Hijack, or Optical Laser Dazzler modules (scroll-wheel swap, R to reload battery below 50%).";
        class WeaponSlotsInfo: WeaponSlotsInfo {
            class MuzzleSlot: MuzzleSlot {
                compatibleItems[] = {"MDU_Antenna_Scanner", "muzzle_antenna_01_f"};
            };
            class MuzzleSlot2: MuzzleSlot2 {
                compatibleItems[] = {"MDU_Antenna_Hijack", "muzzle_antenna_02_f"};
            };
            class MuzzleSlot3: MuzzleSlot3 {
                compatibleItems[] = {"MDU_Antenna_Jammer", "MDU_Antenna_Dazzler", "muzzle_antenna_03_f"};
            };
        };
    };

    // Compact Short/Medium-Range Optical Anti-Drone Micro-Interceptor Launcher (reuses native Titan Compact 3D model + custom MDU yellow-banded C-UAS texture!)
    class launch_B_Titan_short_F;
    class MDU_Launcher_CUAS: launch_B_Titan_short_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU C-UAS Interceptor Launcher";
        baseWeapon = "MDU_Launcher_CUAS";
        descriptionShort = "Optical-guided anti-drone micro-missile launcher (30-1000m). Tracks and intercepts Crocus FPVs, Tura, AP-5, Darter and Fiber-Optic drones with proximity airburst flak.";
        picture = "\mdu_jammer\data\mdu_cuas_launcher_ca.paa";
        hiddenSelections[] = {"camo_launcher", "camo_tube"};
        hiddenSelectionsTextures[] = {
            "\mdu_jammer\data\mdu_cuas_launcher_co.paa",
            "\mdu_jammer\data\mdu_cuas_tube_co.paa"
        };
        magazines[] = {"MDU_Mag_CUAS_Micro", "MDU_Mag_CUAS_EMP", "MDU_Mag_CUAS_Swarm"};
        magazineWell[] = {};
        modes[] = {"Single"};
        canLock = 0;
        weaponLockDelay = 0.1;
        modelOptics = "\A3\Weapons_F\empty";
        weaponInfoType = "RscOptics_MDU_CUAS";
        class OpticsModes {
            class StepScope {
                opticsID = 1;
                useModelOptics = 1;
                opticsPPEffects[] = {"OpticsCHAbera1", "OpticsBlur1"};
                opticsFlare = 0;
                opticsZoomMin = 0.08;
                opticsZoomMax = 0.30;
                opticsZoomInit = 0.30;
                discretefov[] = {0.30, 0.15, 0.08};
                discreteInitIndex = 0;
                distanceZoomMin = 300;
                distanceZoomMax = 300;
                memoryPointCamera = "eye";
                cameraDir = "look";
                visionMode[] = {"Normal", "NVG", "Ti"};
                thermalMode[] = {0, 1};
                opticsDisablePeripherialVision = 1;
            };
        };
    };

    // MDU Drone Command Terminals — full drop-in replacement for vanilla UAV Terminals + autonomous Swarm/Escort/Strike orders!
    class B_UavTerminal;
    class O_UavTerminal;
    class I_UavTerminal;

    class MDU_UavTerminal_B: B_UavTerminal {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Drone Command Terminal [NATO]";
        descriptionShort = "Upgraded BLUFOR UAV Terminal with full vanilla manual flight plus autonomous MDU Drone Swarm commands (Escort Squad, Air-Defense CAP, Map Strike Waypoint, Intercept LPDA Tag, Hold Fire).";
        picture = "\mdu_jammer\data\mdu_terminal_ca.paa";
    };
    class MDU_UavTerminal_O: O_UavTerminal {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Drone Command Terminal [CSAT]";
        descriptionShort = "Upgraded OPFOR UAV Terminal with full vanilla manual flight plus autonomous MDU Drone Swarm commands (Escort Squad, Air-Defense CAP, Map Strike Waypoint, Intercept LPDA Tag, Hold Fire).";
        picture = "\mdu_jammer\data\mdu_terminal_ca.paa";
    };
    class MDU_UavTerminal_I: I_UavTerminal {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU Drone Command Terminal [AAF]";
        descriptionShort = "Upgraded Independent UAV Terminal with full vanilla manual flight plus autonomous MDU Drone Swarm commands (Escort Squad, Air-Defense CAP, Map Strike Waypoint, Intercept LPDA Tag, Hold Fire).";
        picture = "\mdu_jammer\data\mdu_terminal_ca.paa";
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
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH and SMART modes. Heavy RF internals leave compact side-pouch space (~4 kg) for spare batteries and small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_jammer\data\mdu_bag_jammer_blk_co.paa"};
        mass = 80;
        maximumLoad = 90;
    };
    class MDU_Jammer_Bag_WDL: B_RadioBag_01_wdl_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (Woodland)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH and SMART modes. Heavy RF internals leave compact side-pouch space (~4 kg) for spare batteries and small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_jammer\data\mdu_bag_jammer_wdl_co.paa"};
        mass = 80;
        maximumLoad = 90;
    };
    class MDU_Jammer_Bag_MTP: B_RadioBag_01_mtp_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (MTP)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH and SMART modes. Heavy RF internals leave compact side-pouch space (~4 kg) for spare batteries and small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_jammer\data\mdu_bag_jammer_mtp_co.paa"};
        mass = 80;
        maximumLoad = 90;
    };
    class MDU_Jammer_Bag_EAF: B_RadioBag_01_eaf_F {
        scope = 2;
        author = "Maxwa";
        displayName = "MDU RF Jammer Backpack (Geometric)";
        descriptionShort = "Man-portable broadband RF drone jammer with LOW/MED/HIGH and SMART modes. Heavy RF internals leave compact side-pouch space (~4 kg) for spare batteries and small gear only.";
        hiddenSelectionsTextures[] = {"\mdu_jammer\data\mdu_bag_jammer_eaf_co.paa"};
        mass = 80;
        maximumLoad = 90;
    };

    class Box_NATO_Support_F;
    class MDU_Box_EW: Box_NATO_Support_F {
        scope = 2;
        scopeCurator = 2;
        author = "Maxwa";
        displayName = "MDU All-in-One EW Crate";
        maximumLoad = 1000000;
        transportMaxWeapons = 2000;
        transportMaxMagazines = 25000;
        transportMaxItems = 10000;
        transportMaxBackpacks = 200;
        class TransportWeapons {
            class _xx_MDU_EW_Gun {
                weapon = "MDU_EW_Gun";
                count = 50;
            };
            class _xx_MDU_Launcher_CUAS {
                weapon = "MDU_Launcher_CUAS";
                count = 50;
            };
            class _xx_arifle_AKM_F {
                weapon = "arifle_AKM_F";
                count = 50;
            };
            class _xx_arifle_AK12_F {
                weapon = "arifle_AK12_F";
                count = 50;
            };
            class _xx_arifle_AKS_F {
                weapon = "arifle_AKS_F";
                count = 50;
            };
            class _xx_arifle_SPAR_01_blk_F {
                weapon = "arifle_SPAR_01_blk_F";
                count = 50;
            };
            class _xx_arifle_MX_Black_F {
                weapon = "arifle_MX_Black_F";
                count = 50;
            };
            class _xx_arifle_SPAR_01_GL_blk_F {
                weapon = "arifle_SPAR_01_GL_blk_F";
                count = 30;
            };
            class _xx_arifle_MX_GL_Black_F {
                weapon = "arifle_MX_GL_Black_F";
                count = 30;
            };
            class _xx_Laserdesignator {
                weapon = "Laserdesignator";
                count = 30;
            };
        };
        class TransportMagazines {
            class _xx_MDU_Mag_CUAS_Micro {
                magazine = "MDU_Mag_CUAS_Micro";
                count = 100;
            };
            class _xx_MDU_Mag_CUAS_EMP {
                magazine = "MDU_Mag_CUAS_EMP";
                count = 100;
            };
            class _xx_MDU_Mag_CUAS_Swarm {
                magazine = "MDU_Mag_CUAS_Swarm";
                count = 100;
            };
            class _xx_MDU_NetLauncher_Tube {
                magazine = "MDU_NetLauncher_Tube";
                count = 100;
            };
            class _xx_MDU_1Rnd_40mm_Drone40_Recon {
                magazine = "MDU_1Rnd_40mm_Drone40_Recon";
                count = 100;
            };
            class _xx_MDU_1Rnd_40mm_Drone40_HE {
                magazine = "MDU_1Rnd_40mm_Drone40_HE";
                count = 100;
            };
            class _xx_MDU_1Rnd_40mm_Drone40_Jammer {
                magazine = "MDU_1Rnd_40mm_Drone40_Jammer";
                count = 100;
            };
            class _xx_MDU_1Rnd_40mm_Pike_SAL {
                magazine = "MDU_1Rnd_40mm_Pike_SAL";
                count = 100;
            };
            class _xx_Laserbatteries {
                magazine = "Laserbatteries";
                count = 100;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Shot {
                magazine = "MDU_30Rnd_762x39_CUAS_Shot";
                count = 500;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Shot_Yel {
                magazine = "MDU_30Rnd_762x39_CUAS_Shot_Yel";
                count = 500;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Shot_Grn {
                magazine = "MDU_30Rnd_762x39_CUAS_Shot_Grn";
                count = 500;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Shot_Wht {
                magazine = "MDU_30Rnd_762x39_CUAS_Shot_Wht";
                count = 500;
            };
            class _xx_MDU_30Rnd_762x39_CUAS_Mix {
                magazine = "MDU_30Rnd_762x39_CUAS_Mix";
                count = 500;
            };
            class _xx_MDU_30Rnd_545x39_CUAS_Shot {
                magazine = "MDU_30Rnd_545x39_CUAS_Shot";
                count = 500;
            };
            class _xx_MDU_30Rnd_545x39_CUAS_Mix {
                magazine = "MDU_30Rnd_545x39_CUAS_Mix";
                count = 500;
            };
            class _xx_MDU_30Rnd_556x45_CUAS_Shot {
                magazine = "MDU_30Rnd_556x45_CUAS_Shot";
                count = 500;
            };
            class _xx_MDU_30Rnd_556x45_CUAS_Mix {
                magazine = "MDU_30Rnd_556x45_CUAS_Mix";
                count = 500;
            };
            class _xx_MDU_30Rnd_65x39_CUAS_Shot {
                magazine = "MDU_30Rnd_65x39_CUAS_Shot";
                count = 500;
            };
            class _xx_MDU_30Rnd_65x39_CUAS_Mix {
                magazine = "MDU_30Rnd_65x39_CUAS_Mix";
                count = 500;
            };
        };
        class TransportBackpacks {
            class _xx_MDU_Jammer_Black {
                backpack = "MDU_Jammer_Bag_Black";
                count = 5;
            };
            class _xx_MDU_Jammer_WDL {
                backpack = "MDU_Jammer_Bag_WDL";
                count = 5;
            };
            class _xx_MDU_Jammer_MTP {
                backpack = "MDU_Jammer_Bag_MTP";
                count = 5;
            };
            class _xx_MDU_Jammer_EAF {
                backpack = "MDU_Jammer_Bag_EAF";
                count = 5;
            };
            class _xx_MDU_Sensor_Black {
                backpack = "MDU_Sensor_Bag_Black";
                count = 5;
            };
            class _xx_MDU_Sensor_WDL {
                backpack = "MDU_Sensor_Bag_WDL";
                count = 5;
            };
            class _xx_MDU_Sensor_MTP {
                backpack = "MDU_Sensor_Bag_MTP";
                count = 5;
            };
            class _xx_MDU_Sensor_EAF {
                backpack = "MDU_Sensor_Bag_EAF";
                count = 5;
            };
            class _xx_B_Carryall_oli {
                backpack = "B_Carryall_oli";
                count = 10;
            };
        };
        class TransportItems {
            class _xx_MDU_Detector {
                name = "MDU_DroneDetector";
                count = 50;
            };
            class _xx_MDU_Goggles_AR {
                name = "MDU_Goggles_AR";
                count = 50;
            };
            class _xx_MDU_Goggles_AR_Blk {
                name = "MDU_Goggles_AR_Blk";
                count = 50;
            };
            class _xx_MDU_Battery {
                name = "MDU_Battery";
                count = 1000;
            };
            class _xx_MDU_Antenna_Scanner {
                name = "MDU_Antenna_Scanner";
                count = 50;
            };
            class _xx_MDU_Antenna_Jammer {
                name = "MDU_Antenna_Jammer";
                count = 50;
            };
            class _xx_MDU_Antenna_Hijack {
                name = "MDU_Antenna_Hijack";
                count = 50;
            };
            class _xx_MDU_Antenna_Dazzler {
                name = "MDU_Antenna_Dazzler";
                count = 50;
            };
            class _xx_optic_ACO_grn {
                name = "optic_ACO_grn";
                count = 40;
            };
            class _xx_optic_Holosight_blk_F {
                name = "optic_Holosight_blk_F";
                count = 40;
            };
            class _xx_optic_ERCO_blk_F {
                name = "optic_ERCO_blk_F";
                count = 40;
            };
            class _xx_MDU_UavTerminal_B {
                name = "MDU_UavTerminal_B";
                count = 50;
            };
            class _xx_MDU_UavTerminal_O {
                name = "MDU_UavTerminal_O";
                count = 50;
            };
            class _xx_MDU_UavTerminal_I {
                name = "MDU_UavTerminal_I";
                count = 50;
            };
            class _xx_B_UavTerminal {
                name = "B_UavTerminal";
                count = 50;
            };
            class _xx_O_UavTerminal {
                name = "O_UavTerminal";
                count = 50;
            };
            class _xx_I_UavTerminal {
                name = "I_UavTerminal";
                count = 50;
            };
            class _xx_ToolKit {
                name = "ToolKit";
                count = 50;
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
    class MDU_Laser_Hum {
        name = "MDU Optical Laser Capacitor Hum";
        sound[] = {"mdu_jammer\sounds\mdu_laser_hum.wav", 1.0, 1, 16};
        titles[] = {};
    };
    class MDU_Net_Launch {
        name = "MDU Anti-Drone Net Tube Launch Pop";
        sound[] = {"mdu_jammer\sounds\mdu_net_launch.wav", 3.6, 1, 95};
        titles[] = {};
    };
    class MDU_Pike_Ignite {
        name = "MDU 40mm Pike SAL Rocket Motor Ignition";
        sound[] = {"mdu_jammer\sounds\mdu_pike_ignite.wav", 3.4, 1, 180};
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
            class buildCuasOptics {};
            class updateCuasOptics {};
            class hasJammerBag {};
            class hasEwGun {};
            class hasMduTerminal {};
            class openDroneCommand {};
            class buildDroneCommand {};
            class orderFriendlyDrones {};
            class checkSwarmStatus {};
            class getBatteryItem {};
            class toggleJammerBag {};
            class cycleJammerPower {};
            class cycleGunPower {};
            class swapAntenna {};
            class reloadJammer {};
            class checkJammerStatus {};
            class setupJammerActions {};
            class updateJammerClient {};
            class updateEmpGun {};
            class updateLaserDazzler {};
            class drawLasers3D {};
            class dazzleDroneLocal {};
            class dazzleUnitLocal {};
            class fireNetLauncher {};
            class netVisualSync {};
            class drawNets3D {};
            class launchDrone40 {};
            class deployDrone40Server {};
            class drone40Fx {};
            class onDrone40Deployed {};
            class drone40LaunchCam {};
            class toggleDrone40CamLink {};
            class launchPikeMissile {};
            class updateCuasLauncher {};
            class guideCuasMissile {};
            class syncTreJammer {};
            class jamDroneLocal {};
            class jamDroneTumble {};
            class notifyJammedLink {};
            class onJamInterference {};
            class registerStaticJammer {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_jamDroneLocal        { allowedTargets = 0; };
        class MDU_fnc_jamDroneTumble       { allowedTargets = 0; };
        class MDU_fnc_dazzleDroneLocal     { allowedTargets = 0; };
        class MDU_fnc_dazzleUnitLocal      { allowedTargets = 0; };
        class MDU_fnc_netVisualSync        { allowedTargets = 0; };
        class MDU_fnc_drone40Fx            { allowedTargets = 0; };
        class MDU_fnc_onDrone40Deployed    { allowedTargets = 1; };
        class MDU_fnc_drone40LaunchCam     { allowedTargets = 1; };
        class MDU_fnc_notifyJammedLink     { allowedTargets = 1; };
        class MDU_fnc_onJamInterference    { allowedTargets = 1; };
        class MDU_fnc_registerStaticJammer { allowedTargets = 2; };
        class MDU_fnc_deployDrone40Server  { allowedTargets = 2; };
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
