class CfgPatches {
    class mdu_compat_ws {
        name = "Maxwa's Drone Utilities - Western Sahara AA-40 Visual Compat";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"mdu_jammer", "Weapons_1_F_lxWS"};
        skipWhenMissingDependencies = 1;
    };
};

// Automatically applies authentic Western Sahara 20-round drum icons to AA-40 C-UAS magazines when WS is loaded!
// Silently skipped by Arma 3 (skipWhenMissingDependencies = 1) when WS is not loaded (0 errors, 0 dependencies).
class CfgMagazines {
    class 2Rnd_12Gauge_Pellets;
    class MDU_20Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        picture = "\lxWS\weapons_1_f_lxws\Shotguns\AA40\Data\ui\icon_20Rnd_12gauge_pellet_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        picture = "\lxWS\weapons_1_f_lxws\Shotguns\AA40\Data\ui\icon_20Rnd_12gauge_pellet_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_FlakLR: 2Rnd_12Gauge_Pellets {
        picture = "\lxWS\weapons_1_f_lxws\Shotguns\AA40\Data\ui\icon_20Rnd_12gauge_pellet_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_Slug: 2Rnd_12Gauge_Pellets {
        picture = "\lxWS\weapons_1_f_lxws\Shotguns\AA40\Data\ui\icon_20Rnd_12gauge_pellet_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_FRAG12: 2Rnd_12Gauge_Pellets {
        picture = "\lxWS\weapons_1_f_lxws\Shotguns\AA40\Data\ui\icon_20Rnd_12gauge_pellet_ca.paa";
    };
};
