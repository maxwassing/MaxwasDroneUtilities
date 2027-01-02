/*
 * Author: Maxwa
 * Client-side PvP Electronic Warfare visual & camera disruption for human UAV pilots!
 *   - "INTERFERENCE" (25%-99% jam/hijack buildup): renders flickering analog RF static bars
 *     and a progressive RF INTERFERENCE warning banner while the pilot is linked to that UAV;
 *     auto-clears cleanly after 0.95s if the UAV escapes the jamming zone.
 *   - "SEVERED" / "HIJACKED" (100%): forces immediate hard UAV camera eject (exits remoteControl
 *     gunner/driver views, returns camera to INTERNAL, disconnects UAV terminal) and displays a
 *     1.35s full-screen analog NO SIGNAL static flash + audio disconnect cue!
 *
 * Arguments:
 * 0: Affected UAV/Drone <OBJECT>
 * 1: Interference Strength 0..1 <NUMBER>
 * 2: Mode ("INTERFERENCE" / "SEVERED" / "HIJACKED") <STRING>
 * 3: Source Label ("EMP" / "BUBBLE" / "HIJACK" / "JAM") <STRING>
 */

params [
    ["_drone", objNull, [objNull]],
    ["_strength", 0.5, [0]],
    ["_mode", "INTERFERENCE", [""]],
    ["_srcLbl", "RF", [""]]
];

if (!hasInterface || {isNull player}) exitWith {};

private _modeU = toUpper _mode;
private _conn = getConnectedUAV player;

// For non-terminal buildup interference or optical dazzle, only disrupt the pilot if they are actively linked to this UAV
if (_modeU in ["INTERFERENCE", "DAZZLED"]) then {
    if (isNull _conn || {(!isNull _drone) && {_conn isNotEqualTo _drone}}) exitWith {};
};

private _isTerminal = (_modeU in ["SEVERED", "HIJACKED"]);

if (_isTerminal) then {
    // Hard PvP UAV camera eject: force out of remoteControl driver/gunner optics and sever terminal link!
    private _uavTarget = if (!isNull _drone) then {_drone} else {_conn};
    if (!isNull _uavTarget) then {
        private _drv = driver _uavTarget;
        private _gun = gunner _uavTarget;
        if (!isNull _drv) then {objNull remoteControl _drv;};
        if (!isNull _gun) then {objNull remoteControl _gun;};
    };
    player switchCamera "INTERNAL";
    player connectTerminalToUAV objNull;
    if (isClass (configFile >> "CfgSounds" >> "MDU_Jammer_Off")) then {
        playSound "MDU_Jammer_Off";
    };
};

// Create / refresh the RscTitles overlay layer cleanly (zero external UI dependencies!)
private _layer = ["MDU_PvpJam_Layer"] call BIS_fnc_rscLayer;
private _disp = uiNamespace getVariable ["MDU_PvpJam_Overlay", displayNull];
if (isNull _disp) then {
    _layer cutRsc ["MDU_PvpJam_Overlay", "PLAIN", 0, false];
    _disp = uiNamespace getVariable ["MDU_PvpJam_Overlay", displayNull];
};
if (isNull _disp) exitWith {};

// Build reusable control pool on first load (backdrop + 10 analog tear bars + center warning box)
private _bg = _disp displayCtrl 94760;
if (isNull _bg) then {
    _bg = _disp ctrlCreate ["MDU_RscText", 94760];
    _bg ctrlSetPosition [safeZoneX, safeZoneY, safeZoneW, safeZoneH];
    _bg ctrlCommit 0;

    for "_i" from 0 to 9 do {
        private _bar = _disp ctrlCreate ["MDU_RscText", 94761 + _i];
        _bar ctrlCommit 0;
    };

    private _box = _disp ctrlCreate ["MDU_RscText", 94775];
    _box ctrlSetPosition [safeZoneX + safeZoneW * 0.30, safeZoneY + safeZoneH * 0.41, safeZoneW * 0.40, safeZoneH * 0.14];
    _box ctrlCommit 0;

    private _title = _disp ctrlCreate ["MDU_RscTextCenter", 94776];
    _title ctrlSetPosition [safeZoneX + safeZoneW * 0.30, safeZoneY + safeZoneH * 0.425, safeZoneW * 0.40, safeZoneH * 0.055];
    _title ctrlSetFont "PuristaBold";
    _title ctrlSetFontHeight (0.044 * safeZoneH);
    _title ctrlCommit 0;

    private _sub = _disp ctrlCreate ["MDU_RscTextCenter", 94777];
    _sub ctrlSetPosition [safeZoneX + safeZoneW * 0.30, safeZoneY + safeZoneH * 0.488, safeZoneW * 0.40, safeZoneH * 0.042];
    _sub ctrlSetFont "PuristaSemiBold";
    _sub ctrlSetFontHeight (0.028 * safeZoneH);
    _sub ctrlCommit 0;
};

private _isDazzle = (_modeU == "DAZZLED");
private _dazGreen = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
private _lvl = (_strength max 0.25) min 1.0;
private _bgAlpha = if (_isTerminal) then {0.82} else {if (_isDazzle) then {0.58 + (0.28 * _lvl)} else {0.10 + (0.48 * _lvl)}};
_bg ctrlSetBackgroundColor (if (_isDazzle) then {
    if (_dazGreen) then {[0.18, 0.92, 0.36, _bgAlpha]} else {[0.36, 0.28, 1.0, _bgAlpha]}
} else {[0.05, 0.06, 0.07, _bgAlpha]});
_bg ctrlCommit 0;

// Animate flickering analog RF horizontal static/tearing scanlines (or intense 450nm blue-violet / 532nm emerald laser lens glare streaks!)
private _activeBars = if (_isTerminal || _isDazzle) then {10} else {3 + floor (_lvl * 7)};
for "_i" from 0 to 9 do {
    private _bar = _disp displayCtrl (94761 + _i);
    if (_i < _activeBars) then {
        private _by = safeZoneY + (random (safeZoneH * 0.94));
        private _bh = safeZoneH * (0.008 + (random (if (_isTerminal || _isDazzle) then {0.065} else {0.032 * _lvl})));
        if (_isDazzle) then {
            private _ba = 0.28 + (random 0.45);
            _bar ctrlSetPosition [safeZoneX, _by, safeZoneW, _bh];
            _bar ctrlSetBackgroundColor (if (_dazGreen) then {
                [0.72 + (random 0.28), 1.0, 0.78 + (random 0.22), _ba]
            } else {
                [0.76 + (random 0.24), 0.74 + (random 0.24), 1.0, _ba]
            });
        } else {
            private _shade = 0.28 + (random 0.52);
            private _ba = if (_isTerminal) then {0.35 + (random 0.45)} else {(0.14 + (random 0.38)) * _lvl};
            _bar ctrlSetPosition [safeZoneX, _by, safeZoneW, _bh];
            _bar ctrlSetBackgroundColor [_shade, _shade * 1.02, _shade * 1.06, _ba];
        };
        _bar ctrlShow true;
        _bar ctrlCommit 0;
    } else {
        _bar ctrlShow false;
        _bar ctrlCommit 0;
    };
};

private _box = _disp displayCtrl 94775;
private _title = _disp displayCtrl 94776;
private _sub = _disp displayCtrl 94777;

private _pct = round (_lvl * 100);
private _srcText = switch (toUpper _srcLbl) do {
    case "EMP":    {"HOSTILE DIRECTIONAL EMP BEAM"};
    case "BUBBLE": {"HOSTILE RF JAMMER FIELD"};
    case "HIJACK": {"HOSTILE RF LINK INJECTION"};
    default        {"ELECTRONIC WARFARE INTERFERENCE"};
};

if (_modeU == "SEVERED") then {
    _box ctrlSetBackgroundColor [0.16, 0.02, 0.02, 0.90];
    _title ctrlSetTextColor [1.0, 0.26, 0.22, 1];
    _title ctrlSetText "NO SIGNAL — RF LINK SEVERED";
    _sub ctrlSetTextColor [0.95, 0.78, 0.72, 1];
    _sub ctrlSetText "UAV DATALINK TERMINATED BY HOSTILE EW JAMMING";
    hintSilent parseText "<t color='#EE4433' size='1.1'>UAV SIGNAL LOST — RF JAMMED!</t>";
} else {
    if (_modeU == "DAZZLED") then {
        _box ctrlSetBackgroundColor (if (_dazGreen) then {[0.03, 0.16, 0.06, 0.86]} else {[0.08, 0.05, 0.22, 0.88]});
        _title ctrlSetTextColor (if (_dazGreen) then {[0.74, 1.00, 0.78, 1]} else {[0.82, 0.78, 1.00, 1]});
        _title ctrlSetText "OPTICAL SENSOR DAZZLED!";
        _sub ctrlSetTextColor (if (_dazGreen) then {[0.92, 1.00, 0.94, 1]} else {[0.92, 0.94, 1.00, 1]});
        _sub ctrlSetText "HOSTILE C-UAS LASER COUNTERMEASURE — CAMERA BLINDED";
    } else {
    if (_modeU == "HIJACKED") then {
        _box ctrlSetBackgroundColor [0.18, 0.03, 0.14, 0.90];
        _title ctrlSetTextColor [1.0, 0.32, 0.78, 1];
        _title ctrlSetText "LINK COMPROMISED — UAV HIJACKED";
        _sub ctrlSetTextColor [0.96, 0.80, 0.92, 1];
        _sub ctrlSetText "CONTROL OVERRIDDEN BY HOSTILE EW OPERATOR";
        hintSilent parseText "<t color='#EE4499' size='1.1'>UAV LINK COMPROMISED — DRONE HIJACKED!</t>";
    } else {
        // Progressive interference warning (amber <70%, red >=70%)
        private _warnCol = if (_lvl >= 0.70) then {[1.0, 0.28, 0.22, 1]} else {[1.0, 0.76, 0.18, 1]};
        _box ctrlSetBackgroundColor [0.06, 0.05, 0.04, 0.76];
        _title ctrlSetTextColor _warnCol;
        _title ctrlSetText format ["RF INTERFERENCE — %1%%", _pct];
        _sub ctrlSetTextColor [0.88, 0.92, 0.90, 0.95];
        _sub ctrlSetText format ["%1 — EVADE JAMMING ZONE!", _srcText];

        private _now = diag_tickTime;
        if ((_now - (missionNamespace getVariable ["mdu_pvp_lastStaticSnd", -10])) >= 0.48) then {
            mdu_pvp_lastStaticSnd = _now;
            if (isClass (configFile >> "CfgSounds" >> "MDU_UI_Click")) then {
                playSound "MDU_UI_Click";
            };
        };
    };
    };
};
_box ctrlCommit 0;
_title ctrlCommit 0;
_sub ctrlCommit 0;

// Schedule clean auto-clear (1.35s for terminal disconnect flash, 1.40s dazzle recovery, 0.95s interference)
private _holdSec = if (_isTerminal) then {1.35} else {if (_isDazzle) then {1.40} else {0.95}};
private _expAt = diag_tickTime + _holdSec;
mdu_pvp_jamExpireAt = _expAt;
mdu_pvp_jamActive = true;
mdu_pvp_lastMode = _modeU;
if (_modeU == "INTERFERENCE") then {mdu_pvp_seenInterference = true;};
if (_isTerminal) then {mdu_pvp_seenTerminal = true;};

if !(missionNamespace getVariable ["mdu_pvp_clearScheduled", false]) then {
    mdu_pvp_clearScheduled = true;
    [
        {
            private _exp = missionNamespace getVariable ["mdu_pvp_jamExpireAt", 0];
            diag_tickTime >= _exp
        },
        {
            mdu_pvp_clearScheduled = false;
            mdu_pvp_jamActive = false;
            private _lyr = ["MDU_PvpJam_Layer"] call BIS_fnc_rscLayer;
            _lyr cutText ["", "PLAIN", 0.2];
            uiNamespace setVariable ["MDU_PvpJam_Overlay", displayNull];
        },
        []
    ] call CBA_fnc_waitUntilAndExecute;
};
