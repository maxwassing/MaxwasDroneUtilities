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

    class MDU_PvpJam_Overlay {
        idd = 94706;
        duration = 1e+011;
        fadeIn = 0;
        fadeOut = 0.2;
        movingEnable = 0;
        enableSimulation = 1;
        onLoad = "uiNamespace setVariable ['MDU_PvpJam_Overlay', _this select 0];";
        onUnload = "uiNamespace setVariable ['MDU_PvpJam_Overlay', displayNull];";
        class controls {};
    };
};

class RscInGameUI {
    class RscWeaponZeroing;
    class RscOptics_MDU_CUAS: RscWeaponZeroing {
        idd = 94708;
        controlsBackground[] = {};
        controls[] = {};
        onLoad = "uiNamespace setVariable ['MDU_CuasOptics_Display', _this select 0]; [_this select 0] call MDU_fnc_buildCuasOptics;";
        onUnload = "uiNamespace setVariable ['MDU_CuasOptics_Display', displayNull];";
    };
};

class MDU_DroneCmd_Dialog {
    idd = 94707;
    movingEnable = 1;
    enableSimulation = 1;
    onLoad = "uiNamespace setVariable ['MDU_DroneCmd_Dialog', _this select 0]; with missionNamespace do {[_this select 0] call MDU_fnc_buildDroneCommand;};";
    onUnload = "uiNamespace setVariable ['MDU_DroneCmd_Dialog', displayNull];";
    class controls {};
};
