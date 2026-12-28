/*
 * Author: Maxwa
 * Invoked via onUnload when MDU_Detector_Dialog closes.
 * Restores the compact corner HUD seamlessly if it was open before.
 */

[
    {
        if (mdu_det_hudWasOpen && {alive player} && {[] call MDU_fnc_hasDetector}) then {
            mdu_det_hudOpen = true;
            ("MDU_Detector_Layer" call BIS_fnc_rscLayer) cutRsc ["MDU_Detector_HUD", "PLAIN", 0, false];
        } else {
            if (!mdu_det_hudOpen && {!isNull mdu_det_camera}) then {
                [false] call MDU_fnc_updateCamera;
            };
        };
    }
] call CBA_fnc_execNextFrame;
