class CfgPatches {
    class mdu_ai {
        name = "Maxwa's Drone Utilities - Drone AI & UAV Operator (Optional)";
        author = "Maxwa";
        units[] = {};
        weapons[] = {};
        requiredVersion = 2.06;
        requiredAddons[] = {
            "A3_Data_F",
            "cba_common",
            "cba_xeh",
            "mdu_core"
        };
    };
};

class CfgSounds {
    sounds[] = {};

    class MDU_Grenade_Drop {
        name = "MDU Drone Grenade Drop";
        sound[] = {"mdu_ai\sounds\mdu_grenade_drop.wav", 1.1, 1, 55};
        titles[] = {};
    };
};

class CfgFunctions {
    class MDU {
        tag = "MDU";
        class AI {
            file = "\mdu_ai\functions";
            class startDroneAI {};
            class aiGetAnchor {};
            class aiAlertGround {};
            class revealDroneLocal {};
            class aiShareIntel {};
            class aiFindTarget {};
            class aiClassifyWeapons {};
            class aiSteerTo {};
            class aiCheckDroneNet {};
            class aiDropper {};
            class aiFpvStyle {};
            class aiScout {};
            class aiRelay {};
            class aiAmbush {};
            class aiSkirmish {};
            class aiInterceptor {};
            class aiFixedWing {};
            class aiHeavyHeli {};
            class aiUgvHunter {};
            class issueDroneOrder {};
            class startUAVOperator {};
            class startEwSpecialist {};
            class spawnDroneWave {};
            class startCramAI {};
            class startLaserTurret {};
        };
    };
};

class CfgRemoteExec {
    class Functions {
        class MDU_fnc_startDroneAI      { allowedTargets = 0; };
        class MDU_fnc_revealDroneLocal  { allowedTargets = 0; };
        class MDU_fnc_issueDroneOrder   { allowedTargets = 0; };
        class MDU_fnc_startUAVOperator  { allowedTargets = 0; };
        class MDU_fnc_startEwSpecialist { allowedTargets = 0; };
        class MDU_fnc_spawnDroneWave    { allowedTargets = 2; };
        class MDU_fnc_startCramAI       { allowedTargets = 0; };
        class MDU_fnc_startLaserTurret  { allowedTargets = 0; };
    };
};
