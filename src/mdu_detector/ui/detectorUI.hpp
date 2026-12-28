/*
 * Author: Maxwa
 * Self-contained GUI control base classes, RscTitles HUD, and Interactive Dialog
 * for MDU Drone Detector (RD-1). Zero external UI base-class dependencies.
 */

class MDU_RscText {
    idc = -1;
    type = 0;
    style = 0;
    x = 0;
    y = 0;
    w = 0.1;
    h = 0.03;
    text = "";
    font = "PuristaMedium";
    sizeEx = 0.028;
    colorText[] = {0.86, 0.96, 0.88, 1};
    colorBackground[] = {0, 0, 0, 0};
    colorShadow[] = {0, 0, 0, 0.5};
    shadow = 1;
    lineSpacing = 1;
    fixedWidth = 0;
    deletable = 0;
    fade = 0;
    access = 0;
    tooltipColorText[] = {1, 1, 1, 1};
    tooltipColorBox[] = {0.2, 0.85, 0.45, 0.8};
    tooltipColorShade[] = {0.03, 0.06, 0.05, 0.92};
};

class MDU_RscTextCenter: MDU_RscText {
    style = 2; // ST_CENTER
};

class MDU_RscTextRight: MDU_RscText {
    style = 1; // ST_RIGHT
};

class MDU_RscPicture: MDU_RscText {
    style = 48; // ST_PICTURE
    shadow = 0;
    colorText[] = {1, 1, 1, 1};
};

class MDU_RscPictureKeepAspect: MDU_RscPicture {
    style = 2096; // ST_PICTURE (48) + ST_KEEP_ASPECT_RATIO (2048)
};

class MDU_RscLine: MDU_RscText {
    style = 176; // ST_LINE
    shadow = 0;
    colorText[] = {0.22, 0.78, 0.45, 0.55};
    colorBackground[] = {0, 0, 0, 0};
};

class MDU_RscButton {
    idc = -1;
    type = 1; // CT_BUTTON
    style = 2; // ST_CENTER
    x = 0;
    y = 0;
    w = 0.06;
    h = 0.03;
    text = "";
    font = "PuristaSemiBold";
    sizeEx = 0.025;
    colorText[] = {0.88, 0.98, 0.90, 1};
    colorDisabled[] = {0.45, 0.50, 0.47, 0.7};
    colorBackground[] = {0.07, 0.14, 0.10, 0.92};
    colorBackgroundDisabled[] = {0.05, 0.07, 0.06, 0.7};
    colorBackgroundActive[] = {0.14, 0.34, 0.22, 0.98};
    colorFocused[] = {0.10, 0.24, 0.16, 0.95};
    colorShadow[] = {0, 0, 0, 0};
    colorBorder[] = {0.24, 0.65, 0.38, 0.85};
    borderSize = 0;
    offsetX = 0;
    offsetY = 0;
    offsetPressedX = 0.001;
    offsetPressedY = 0.001;
    shadow = 0;
    deletable = 0;
    fade = 0;
    access = 0;
    soundEnter[] = {"\A3\ui_f\data\sound\RscButton\soundEnter", 0.09, 1};
    soundPush[] = {"\A3\ui_f\data\sound\RscButton\soundPush", 0.09, 1};
    soundClick[] = {"\A3\ui_f\data\sound\RscButton\soundClick", 0.09, 1};
    soundEscape[] = {"\A3\ui_f\data\sound\RscButton\soundEscape", 0.09, 1};
    tooltipColorText[] = {1, 1, 1, 1};
    tooltipColorBox[] = {0.2, 0.85, 0.45, 0.8};
    tooltipColorShade[] = {0.03, 0.06, 0.05, 0.92};
};

class RscTitles {
    class MDU_Detector_HUD {
        idd = 94701;
        duration = 1e+011;
        fadeIn = 0;
        fadeOut = 0;
        movingEnable = 0;
        enableSimulation = 1;
        onLoad = "uiNamespace setVariable ['MDU_Detector_HUD', _this select 0]; [_this select 0, false] call MDU_fnc_buildRadarGraphics;";
        onUnload = "uiNamespace setVariable ['MDU_Detector_HUD', displayNull];";
        class controls {};
    };
};

class MDU_Detector_Dialog {
    idd = 94702;
    movingEnable = 0;
    enableSimulation = 1;
    onLoad = "uiNamespace setVariable ['MDU_Detector_Dialog', _this select 0]; [_this select 0, true] call MDU_fnc_buildRadarGraphics;";
    onUnload = "uiNamespace setVariable ['MDU_Detector_Dialog', displayNull]; [] call MDU_fnc_onInteractiveClosed;";
    class controls {};
};
