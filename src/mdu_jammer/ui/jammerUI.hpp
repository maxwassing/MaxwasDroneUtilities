/*
 * Author: Maxwa
 * Live compact EW Status HUD (Jammer Backpack live battery drain + Contact Spectrum Device
 * live antenna role, battery %, target lock & EMP/Hijack progress bar).
 */

class RscTitles {
    class MDU_Jammer_HUD {
        idd = 94705;
        duration = 1e+011;
        fadeIn = 0;
        fadeOut = 0;
        movingEnable = 0;
        enableSimulation = 1;
        onLoad = "uiNamespace setVariable ['MDU_Jammer_HUD', _this select 0]; [_this select 0] call MDU_fnc_buildJammerHud;";
        onUnload = "uiNamespace setVariable ['MDU_Jammer_HUD', displayNull];";
        class controls {};
    };
};
