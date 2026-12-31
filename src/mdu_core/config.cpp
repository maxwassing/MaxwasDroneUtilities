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

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Core {
            file = "\mdu_core\functions";
            class initSettings {};
            class initCoreServer {};
            class isDrone {};
            class isFiberOptic {};
            class isDroneActive {};
            class getDroneCategory {};
            class getDroneFrequency {};
            class scanDrones {};
            class scanJammers {};
            class getUavOperators {};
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
        init = "if (isServer) then {call compile preprocessFileLineNumbers '\mdu_core\functions\fn_initCoreServer.sqf';};";
    };
};
