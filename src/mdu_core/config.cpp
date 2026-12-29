class CfgPatches {
    class mdu_core {
        name = "Maxwa's Drone Utilities - Core";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Data_F",
            "cba_main",
            "cba_settings",
            "cba_xeh"
        };
    };
};

class CfgSounds {
    sounds[] = {};

    class MDU_Drone_Buzz_FPV_Low {
        name = "MDU FPV Buzz (Subtle)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_fpv.wav", 0.60, 1, 220};
        titles[] = {};
    };
    class MDU_Drone_Buzz_FPV_Med {
        name = "MDU FPV Buzz (Standard)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_fpv.wav", 1.25, 1, 240};
        titles[] = {};
    };
    class MDU_Drone_Buzz_FPV_High {
        name = "MDU FPV Buzz (Loud)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_fpv.wav", 2.10, 1, 280};
        titles[] = {};
    };
    class MDU_Drone_Buzz_UAV_Low {
        name = "MDU UAV Buzz (Subtle)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_uav.wav", 0.52, 1, 180};
        titles[] = {};
    };
    class MDU_Drone_Buzz_UAV_Med {
        name = "MDU UAV Buzz (Standard)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_uav.wav", 1.05, 1, 200};
        titles[] = {};
    };
    class MDU_Drone_Buzz_UAV_High {
        name = "MDU UAV Buzz (Loud)";
        sound[] = {"mdu_core\sounds\mdu_drone_buzz_uav.wav", 1.75, 1, 240};
        titles[] = {};
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Core {
            file = "\mdu_core\functions";
            class initSettings {};
            class initCoreServer {};
            class initDroneAudioClient {};
            class isDrone {};
            class isFiberOptic {};
            class isDroneActive {};
            class getDroneCategory {};
            class getDroneFrequency {};
            class scanDrones {};
            class getCompassDir {};
            class isEwGun {};
            class getAntennaRole {};
            class getGunPowerProfile {};
            class refuelDroneLocal {};
            class damageEngineLocal {};
            class deleteGroupLocal {};
            class debugChat {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_refuelDroneLocal  { allowedTargets = 0; };
        class MDU_fnc_damageEngineLocal { allowedTargets = 0; };
        class MDU_fnc_deleteGroupLocal  { allowedTargets = 0; };
        class MDU_fnc_debugChat         { allowedTargets = 1; };
    };
};

class Extended_PreInit_EventHandlers {
    class mdu_core {
        init = "call compile preprocessFileLineNumbers '\mdu_core\functions\fn_initSettings.sqf';";
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_core {
        init = "if (isServer) then {call compile preprocessFileLineNumbers '\mdu_core\functions\fn_initCoreServer.sqf';}; if (hasInterface) then {call compile preprocessFileLineNumbers '\mdu_core\functions\fn_initDroneAudioClient.sqf';};";
    };
};
