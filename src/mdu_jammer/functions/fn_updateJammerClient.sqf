/*
 * Author: Maxwa
 * Client ~6.6 Hz tick for equipped Jammer Backpack:
 * - Manual ON vs SMART (Auto-Reactive RD-1 pairing with 0.10x standby drain)
 * - Battery drain by power level + auto-shutdown on 0% / drop / death
 * - Optional zero-dependency @LT_TRE voice distortion ONLY while transmitting
 * - Subtle 3D operational RF hum while transmitting
 */

if (isNull player) exitWith {};

// Safety guard: never leave LMB transmit stuck if player went unconscious, opened map/menu/Zeus, or holstered EW gun
if (
    mdu_jam_esdFireDown && {
        !alive player ||
        {lifeState player == "INCAPACITATED"} ||
        {player getVariable ["ACE_isUnconscious", false]} ||
        {visibleMap} ||
        {dialog} ||
        {!isNull (findDisplay 49)} ||
        {!isNull (findDisplay 312)} ||
        {!([currentWeapon player] call MDU_fnc_isEwGun)}
    }
) then {
    mdu_jam_esdFireDown = false;
};

private _curBagCls = toLower (backpack player);
private _hasBagNow = _curBagCls find "mdu_jammer_bag_" == 0;
if (_hasBagNow) then {
    private _bc0 = backpackContainer player;
    if (!isNull _bc0) then {
        // Fallback for TakeBag action (in case Take EH did not fire): pop stored charge off nearby holder!
        if ((missionNamespace getVariable ["mdu_jam_lastBagCls", ""]) == "" && {isNil {_bc0 getVariable "mdu_jammerCharge"}} && {(diag_tickTime - (missionNamespace getVariable ["mdu_jam_lastBagTakeAt", -10])) > 0.5}) then {
            private _nearH = nearestObjects [player, ["WeaponHolder", "WeaponHolderSimulated", "GroundWeaponHolder"], 4.5];
            {
                private _h = _x;
                private _q = +(_h getVariable ["mdu_jammerBagCharges", []]);
                private _qi = -1;
                for "_k" from ((count _q) - 1) to 0 step -1 do {
                    if (((_q select _k) param [0, ""]) == _curBagCls) exitWith {_qi = _k;};
                };
                if (_qi >= 0) exitWith {
                    private _v = (_q select _qi) param [1, 100];
                    _q deleteAt _qi;
                    _h setVariable ["mdu_jammerBagCharges", _q, true];
                    _bc0 setVariable ["mdu_jammerCharge", _v, false];
                };
            } forEach _nearH;
        };
        mdu_jam_lastBagCls = _curBagCls;
        mdu_jam_lastCharge = _bc0 getVariable ["mdu_jammerCharge", 100];
    };
} else {
    // Fallback for DropBag action (which may skip Put EH or animate 0.2s before spawning GroundWeaponHolder):
    private _prevCls = missionNamespace getVariable ["mdu_jam_lastBagCls", ""];
    if (_prevCls != "") then {
        mdu_jam_lastBagCls = "";
        if ((diag_tickTime - (missionNamespace getVariable ["mdu_jam_lastBagPutAt", -10])) > 0.5) then {
            [_prevCls, missionNamespace getVariable ["mdu_jam_lastCharge", 100], getPosATL player] spawn {
                params ["_clsL", "_chgDrop", "_dropPos"];
                sleep 0.25;
                if ((diag_tickTime - (missionNamespace getVariable ["mdu_jam_lastBagPutAt", -10])) <= 0.6) exitWith {};
                private _holders = nearestObjects [_dropPos, ["WeaponHolder", "WeaponHolderSimulated", "GroundWeaponHolder"], 5.0];
                {
                    private _h = _x;
                    private _hasCls = (((backpackCargo _h) findIf {(toLower _x) == _clsL}) >= 0) ||
                        {((everyBackpack _h) findIf {(toLower (typeOf _x)) == _clsL}) >= 0};
                    if (_hasCls) exitWith {
                        private _q = +(_h getVariable ["mdu_jammerBagCharges", []]);
                        _q pushBack [_clsL, _chgDrop];
                        _h setVariable ["mdu_jammerBagCharges", _q, true];
                    };
                } forEach _holders;
            };
        };
    };
};

private _canRun = (alive player) &&
    {missionNamespace getVariable ["mdu_jammer_enabled", true]} &&
    {_hasBagNow} &&
    {lifeState player != "INCAPACITATED"} &&
    {!(player getVariable ["ACE_isUnconscious", false])};

private _isSmart = missionNamespace getVariable ["mdu_jam_smartMode", false];

if (!mdu_jam_active && {!_isSmart}) exitWith {
    if ((player getVariable ["mdu_jammerState", [false]]) select 0) then {
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
    };
    ["BAG", false] call MDU_fnc_syncTreJammer;
};

if (!_canRun) exitWith {
    mdu_jam_active = false;
    mdu_jam_smartMode = false;
    mdu_jam_smartTxUntil = 0;
    player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
    ["BAG", false] call MDU_fnc_syncTreJammer;
};

// If player dropped RD-1 while in SMART mode, disarm cleanly
if (_isSmart && {!((!isNil "MDU_fnc_hasDetector") && {[] call MDU_fnc_hasDetector})}) exitWith {
    mdu_jam_smartMode = false;
    mdu_jam_smartTxUntil = 0;
    player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
    ["BAG", false] call MDU_fnc_syncTreJammer;
    hintSilent parseText "<t color='#FFAA33'>MDU SMART Jammer disarmed (RD-1 Detector removed).</t>";
};

private _now = diag_tickTime;
private _ranges = [
    missionNamespace getVariable ["mdu_jammer_lowRange", 50],
    missionNamespace getVariable ["mdu_jammer_medRange", 100],
    missionNamespace getVariable ["mdu_jammer_highRange", 200]
];
private _rad = _ranges select mdu_jam_powerIdx;
private _watts = [12, 45, 180] select mdu_jam_powerIdx;

// Determine whether the backpack is actively transmitting right now
private _txNow = mdu_jam_active;
if (_isSmart) then {
    private _triggerDist = _rad + 20;
    private _threat = false;
    if (missionNamespace getVariable ["mdu_det_powerOn", true]) then {
        {
            _x params ["_d", "_dist", "", "", "", "", "_isHostile"];
            if (
                _isHostile &&
                {_dist <= _triggerDist} &&
                {!isNull _d} &&
                {alive _d} &&
                {!(_d getVariable ["mdu_jammed", false])}
            ) exitWith {
                _threat = true;
            };
        } forEach (missionNamespace getVariable ["mdu_det_lastContacts", []]);
    };

    if (_threat) then {
        if (mdu_jam_smartTxUntil <= _now) then {
            playSound3D ["mdu_jammer\sounds\mdu_jammer_on.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.4, 1.08, 16];
            hintSilent parseText format [
                "<t color='#FFAA33' size='1.08'>SMART JAMMER AUTO-TRIGGERED!</t><br/>Hostile RF drone <=%1m — Jamming (%2m)",
                round _triggerDist, round _rad
            ];
        };
        mdu_jam_smartTxUntil = _now + 14;
    };
    _txNow = (_now < mdu_jam_smartTxUntil);
};

// Sync network jammer state ONLY when state or radius/power actually changes (0 network spam!)
private _wantState = [_txNow, if (_txNow) then {_rad} else {0}, mdu_jam_powerIdx];
if !((player getVariable ["mdu_jammerState", [false, 0, -1]]) isEqualTo _wantState) then {
    player setVariable ["mdu_jammerState", _wantState, true];
};

// Optional @LT_TRE realistic radio distortion (ONLY while actively transmitting!)
["BAG", _txNow, _watts] call MDU_fnc_syncTreJammer;

// Battery drain per 0.15s tick:
// - Active TX: LOW=0.5x (~6 min), MED=1.0x (~3 min), HIGH Overdrive=3.0x (~1 min)
// - SMART Standby: 0.10x (~30 min/battery — very low trickle draw!)
private _unlimBag = missionNamespace getVariable ["mdu_jammer_bagUnlimitedBattery", false];
private _bagObj = backpackContainer player;
private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};
mdu_jam_lastCharge = _charge;

if (!_unlimBag) then {
    private _medMin = (missionNamespace getVariable ["mdu_jammer_batteryMinutesMed", 3.0]) max 0.25;
    private _baseDrainPerSec = 100 / (_medMin * 60);
    private _mult = if (_txNow) then {[0.5, 1.0, 3.0] select mdu_jam_powerIdx} else {0.10};
    _charge = (_charge - (_baseDrainPerSec * _mult * 0.15)) max 0;
    mdu_jam_lastCharge = _charge;
    if (!isNull _bagObj) then {
        _bagObj setVariable ["mdu_jammerCharge", _charge, false];
    };

    if (_charge > 14.5 && {_charge <= 15.2}) then {
        hintSilent parseText "<t color='#FFAA33'>MDU Jammer: Battery LOW (15%)!</t>";
    };

    if (_charge <= 0) exitWith {
        mdu_jam_active = false;
        mdu_jam_smartMode = false;
        mdu_jam_smartTxUntil = 0;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        ["BAG", false] call MDU_fnc_syncTreJammer;
        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.8, 1.0, 20];
        hintSilent parseText "<t color='#EE4433' size='1.1'>JAMMER BACKPACK BATTERY EMPTY (0%)!</t><br/>Reload with RCtrl+R or ACE Self-Interact.";
    };
};

// Subtle 3D industrial RF transformer hum every 3.4s ONLY when actively transmitting (silent in SMART standby!)
if (_txNow && {_now - mdu_jam_lastHumTime >= 3.4}) then {
    mdu_jam_lastHumTime = _now;
    private _humPitch = [0.88, 1.0, 1.18] select mdu_jam_powerIdx;
    playSound3D ["mdu_jammer\sounds\mdu_jammer_hum.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 0.65, _humPitch, 11];
};
