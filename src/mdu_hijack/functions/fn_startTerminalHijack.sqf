/*
 * Author: Maxwa
 * Non-Spectrum-Device RF Hijack flow (via UAV Terminal or MDU Drone Detector).
 * Locks onto the hostile RF drone/UGV closest to screen center (or active CAM target)
 * and runs a clean live progress capture before transferring ownership on the server.
 */

if !(missionNamespace getVariable ["mdu_hijack_enabled", true]) exitWith {
    systemChat "[MDU Hijack] Drone hijacking is disabled in server/mission settings.";
};

if (mdu_hijack_inProgress) exitWith {
    mdu_hijack_inProgress = false;
    hintSilent parseText "<t color='#FFAA33'>MDU Hijack aborted.</t>";
};

if (missionNamespace getVariable ["mdu_hijack_requireTerminal", false] && {!([player] call MDU_fnc_hasUavTerminal)}) exitWith {
    hintSilent parseText "<t color='#EE5544'>You need a UAV Terminal to hijack without the Spectrum Device!</t>";
};

private _maxRange = missionNamespace getVariable ["mdu_hijack_range", 400];
private _contacts = [player, _maxRange, true] call MDU_fnc_scanDrones;
if (_contacts isEqualTo []) exitWith {
    hintSilent parseText format ["<t color='#FFAA33'>No hostile RF drones/UGVs within %1m to hijack.</t>", round _maxRange];
};

// Prefer currently locked CAM drone if valid & hostile, otherwise pick best-aimed visible drone
private _target = objNull;
if (!isNull (missionNamespace getVariable ["mdu_det_camTarget", objNull])) then {
    private _camD = mdu_det_camTarget;
    if ((_contacts findIf {(_x select 0) isEqualTo _camD}) >= 0) then {
        _target = _camD;
    };
};

if (isNull _target) then {
    private _eyePos = eyePos player;
    private _lookDir = getCameraViewDirection player;
    private _bestScore = -2;
    {
        _x params ["_d", "_dist"];
        private _dir = vectorNormalized ((getPosASL _d) vectorDiff _eyePos);
        private _dot = _lookDir vectorDotProduct _dir;
        private _score = _dot - (_dist / (_maxRange * 4));
        if (_score > _bestScore) then {
            _bestScore = _score;
            _target = _d;
        };
    } forEach _contacts;
};

if (isNull _target) exitWith {};

mdu_hijack_inProgress = true;
playSound "MDU_UI_Click";

[_target, _maxRange] spawn {
    params ["_drone", "_maxRange"];
    private _dur = (missionNamespace getVariable ["mdu_hijack_duration", 4.0]) max 0.8;
    private _elapsed = 0;
    private _name = getText (configOf _drone >> "displayName");

    while {mdu_hijack_inProgress && {alive player} && {!isNull _drone} && {alive _drone}} do {
        private _dist = (getPosASL player) distance (getPosASL _drone);
        if (_dist > (_maxRange * 1.15)) exitWith {
            hintSilent parseText "<t color='#EE5544'>Hijack failed: target left RF range!</t>";
        };
        if (lifeState player == "INCAPACITATED" || {player getVariable ["ACE_isUnconscious", false]}) exitWith {
            hintSilent "";
        };

        _elapsed = _elapsed + 0.15;
        private _pct = ((_elapsed / _dur) min 1.0);
        private _bars = round (_pct * 10);
        private _barStr = "";
        for "_b" from 1 to 10 do {
            _barStr = _barStr + (if (_b <= _bars) then {"#"} else {"-"});
        };

        hintSilent parseText format [
            "<t color='#55DDFF' size='1.08'>HIJACKING RF LINK...</t><br/>Target: %1 (%2m)<br/>[%3] %4%%<br/><t size='0.85' color='#AAAAAA'>Press RCtrl+N to abort</t>",
            _name, round _dist, _barStr, round (_pct * 100)
        ];

        if (_pct >= 1.0) exitWith {
            [_drone, player] remoteExecCall ["MDU_fnc_hijackDroneServer", 2];
        };

        sleep 0.15;
    };

    mdu_hijack_inProgress = false;
};
