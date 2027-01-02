/*
 * Author: Maxwa
 * Local handler when a soldier (AI or PvP human player) is struck by an MDU Optical Laser Dazzler
 * light field within ~100m (Glare MOUT style non-lethal optical dazzle & suppression!).
 *
 * Arguments:
 * 0: Target Soldier <OBJECT>
 * 1: Dazzler Emitter Unit <OBJECT>
 * 2: Duration (s) <NUMBER> (default 4.5)
 */

params [
    ["_unit", objNull, [objNull]],
    ["_emitter", objNull, [objNull]],
    ["_dur", 4.5, [0]]
];

if (isNull _unit || {!alive _unit}) exitWith {};
if (!local _unit) exitWith {
    [_unit, _emitter, _dur] remoteExecCall ["MDU_fnc_dazzleUnitLocal", _unit];
};

// 1) Human PvP / MP Player: 450nm blue-violet (or 532nm green) optical glare washout (only if facing toward emitter; brighter under NVGs!)
if (hasInterface && {_unit == player}) exitWith {
    if (!isNull _emitter && {alive _emitter}) then {
        private _camDir = vectorNormalized (getCameraViewDirection player);
        private _toEmit = vectorNormalized ((eyePos _emitter) vectorDiff (eyePos player));
        if ((_camDir vectorDotProduct _toEmit) > 0.25) then {
            private _nvgBoost = if ((currentVisionMode player) == 1) then {1.35} else {1.0};
            private _dist = (player distance _emitter) max 5;
            private _str = (((1.0 - (_dist / 120)) max 0.32) * _nvgBoost) min 1.0;
            private _expUntil = diag_tickTime + ((_dur min 2.2) max 0.8);
            mdu_dazzle_infGlareUntil = _expUntil;
            mdu_dazzle_infGlareStr = _str;

            if !(missionNamespace getVariable ["mdu_dazzle_infLoopOn", false]) then {
                mdu_dazzle_infLoopOn = true;
                [] spawn {
                    private _layer = ["MDU_InfDazzle_Layer"] call BIS_fnc_rscLayer;
                    _layer cutRsc ["MDU_PvpJam_Overlay", "PLAIN", 0, false];
                    while {alive player && {diag_tickTime < (missionNamespace getVariable ["mdu_dazzle_infGlareUntil", 0])}} do {
                        private _disp = uiNamespace getVariable ["MDU_PvpJam_Overlay", displayNull];
                        if (!isNull _disp) then {
                            private _s = missionNamespace getVariable ["mdu_dazzle_infGlareStr", 0.5];
                            private _remF = (((missionNamespace getVariable ["mdu_dazzle_infGlareUntil", 0]) - diag_tickTime) min 0.9) / 0.9;
                            private _a = (_s * _remF * 0.72) max 0;
                            private _dazGreen = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
                            private _bg = _disp displayCtrl 94760;
                            if (isNull _bg) then {
                                _bg = _disp ctrlCreate ["MDU_RscText", 94760];
                                _bg ctrlSetPosition [safeZoneX, safeZoneY, safeZoneW, safeZoneH];
                            };
                            if (!isNull _bg) then {
                                _bg ctrlSetBackgroundColor (if (_dazGreen) then {[0.12, 0.96, 0.34, _a]} else {[0.38, 0.30, 1.00, _a]});
                                _bg ctrlCommit 0;
                            };
                            for "_i" from 0 to 9 do {
                                private _bar = _disp displayCtrl (94761 + _i);
                                if (!isNull _bar) then {_bar ctrlShow false;};
                            };
                            private _box = _disp displayCtrl 94775;
                            private _ttl = _disp displayCtrl 94776;
                            private _sub = _disp displayCtrl 94777;
                            if (!isNull _box) then {_box ctrlShow false;};
                            if (!isNull _ttl) then {_ttl ctrlShow false;};
                            if (!isNull _sub) then {_sub ctrlShow false;};
                        };
                        uiSleep 0.08;
                    };
                    _layer cutText ["", "PLAIN"];
                    mdu_dazzle_infLoopOn = false;
                };
            };
        };
    };
};

// 2) AI Soldier: realistic optical squint / suppression / temporary aiming degradation (restored cleanly after _dur!)
if (!isPlayer _unit) then {
    private _already = time < (_unit getVariable ["mdu_ai_unitDazzledUntil", -999]);
    _unit setVariable ["mdu_ai_unitDazzledUntil", time + _dur, false];
    _unit setSuppression 1.0;
    _unit doWatch objNull;

    if (!_already) then {
        private _origAcc = _unit skill "aimingAccuracy";
        private _origSpd = _unit skill "aimingSpeed";
        _unit setVariable ["mdu_ai_origAcc", _origAcc, false];
        _unit setVariable ["mdu_ai_origSpd", _origSpd, false];
        _unit setSkill ["aimingAccuracy", (_origAcc * 0.18) min 0.12];
        _unit setSkill ["aimingSpeed", (_origSpd * 0.30) min 0.15];

        [_unit] spawn {
            params ["_u"];
            while {!isNull _u && {alive _u} && {time < (_u getVariable ["mdu_ai_unitDazzledUntil", -999])}} do {
                _u setSuppression ((getSuppression _u) max 0.85);
                sleep 0.6;
            };
            if (!isNull _u && {alive _u}) then {
                _u setSkill ["aimingAccuracy", _u getVariable ["mdu_ai_origAcc", 0.45]];
                _u setSkill ["aimingSpeed", _u getVariable ["mdu_ai_origSpd", 0.45]];
            };
        };
    };
};
