class CfgPatches {
    class mdu_compat_gm {
        name = "Maxwa's Drone Utilities - GM MZF512 Visual Compat";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.14;
        requiredAddons[] = {"mdu_jammer", "gm_weapons_rifles_hk512"};
        skipWhenMissingDependencies = 1;
    };
};

// Automatically applies authentic Global Mobilization 7-shell MZF512 3D ground models & reload proxies when GM is loaded
// while preserving MDU's color-coded yellow/gold/amber C-UAS inventory icons!
// Silently skipped by Arma 3 (skipWhenMissingDependencies = 1) when GM is not loaded (0 errors, 0 dependencies).
class CfgMagazines {
    class 2Rnd_12Gauge_Pellets;
    class MDU_7Rnd_12GA_CUAS_Tungsten: 2Rnd_12Gauge_Pellets {
        model = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_red";
        modelSpecial = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_modelspecial";
        modelSpecialIsProxy = 1;
    };
    class MDU_7Rnd_12GA_CUAS_Flak: 2Rnd_12Gauge_Pellets {
        model = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_red";
        modelSpecial = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_modelspecial";
        modelSpecialIsProxy = 1;
    };
    class MDU_7Rnd_12GA_CUAS_FlakLR: 2Rnd_12Gauge_Pellets {
        model = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_red";
        modelSpecial = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_modelspecial";
        modelSpecialIsProxy = 1;
    };
    class MDU_7Rnd_12GA_CUAS_Slug: 2Rnd_12Gauge_Pellets {
        model = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_grn";
        modelSpecial = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_modelspecial";
        modelSpecialIsProxy = 1;
    };
    class MDU_7Rnd_12GA_CUAS_FRAG12: 2Rnd_12Gauge_Pellets {
        model = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_grn";
        modelSpecial = "\gm\gm_weapons\gm_rifles\gm_hk512\gm_7rnd_12ga_hk512_modelspecial";
        modelSpecialIsProxy = 1;
    };
};
