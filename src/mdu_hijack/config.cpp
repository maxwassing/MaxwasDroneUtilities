class CfgPatches {
    class mdu_hijack {
        name = "Maxwa's Drone Utilities - Drone Hijacking (Optional)";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Data_F",
            "cba_common",
            "cba_keybinding",
            "cba_xeh",
            "mdu_core",
            "mdu_detector"
        };
    };
};

class CfgSounds {
    sounds[] = {};

    class MDU_Hijack_OK {
        name = "MDU Drone Hijack Confirmed";
        sound[] = {"mdu_hijack\sounds\mdu_hijack_ok.wav", 1.4, 1, 18};
        titles[] = {};
    };
    class MDU_Hijack_Tx {
        name = "MDU EW Gun Hijack Data Handshake";
        sound[] = {"mdu_hijack\sounds\mdu_hijack_tx.wav", 1.15, 1, 18};
        titles[] = {};
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class Hijack {
            file = "\mdu_hijack\functions";
            class preInitHijack {};
            class initHijackClient {};
            class hasUavTerminal {};
            class toggleEsdHijackMode {};
            class startTerminalHijack {};
            class updateEsdHijack {};
            class hijackDroneServer {};
            class onHijackComplete {};
            class setupHijackActions {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_hijackDroneServer { allowedTargets = 2; };
        class MDU_fnc_onHijackComplete  { allowedTargets = 1; };
    };
};

class Extended_PreInit_EventHandlers {
    class mdu_hijack {
        init = "call compile preprocessFileLineNumbers '\mdu_hijack\functions\fn_preInitHijack.sqf';";
    };
};

class Extended_PostInit_EventHandlers {
    class mdu_hijack {
        init = "if (hasInterface) then {call compile preprocessFileLineNumbers '\mdu_hijack\functions\fn_initHijackClient.sqf';};";
    };
};
