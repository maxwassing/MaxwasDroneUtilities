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

// Keeps MDU's color-coded yellow/gold/amber drum icons on AA-40 magazines while marking WS compat loaded cleanly!
// Silently skipped by Arma 3 (skipWhenMissingDependencies = 1) when WS is not loaded (0 errors, 0 dependencies).
class CfgMagazines {
    class 2Rnd_12Gauge_Pellets;
    class MDU_20Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        picture = "\mdu_jammer\data\mdu_12ga_drum_tungsten_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        picture = "\mdu_jammer\data\mdu_12ga_drum_flak_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_FlakLR: 2Rnd_12Gauge_Pellets {
        picture = "\mdu_jammer\data\mdu_12ga_drum_flaklr_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_Slug: 2Rnd_12Gauge_Pellets {
        picture = "\mdu_jammer\data\mdu_12ga_drum_slug_ca.paa";
    };
    class MDU_20Rnd_12GA_CUAS_FRAG12: 2Rnd_12Gauge_Pellets {
        picture = "\mdu_jammer\data\mdu_12ga_drum_frag12_ca.paa";
    };
};
