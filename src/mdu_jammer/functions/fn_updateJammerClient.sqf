/*
 * Author: Maxwa
 * Client 5 Hz tick for equipped Jammer Backpack: battery drain by power level,
 * auto-shutdown on 0% or drop/death, and subtle 3D operational RF hum.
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

private _canRun = (alive player) &&
    {missionNamespace getVariable ["mdu_jammer_enabled", true]} &&
    {[player] call MDU_fnc_hasJammerBag} &&
    {lifeState player != "INCAPACITATED"} &&
    {!(player getVariable ["ACE_isUnconscious", false])};

if (!mdu_jam_active) exitWith {
    // Ensure network state stays cleared if player died or dropped bag earlier
    if ((player getVariable ["mdu_jammerState", [false]]) select 0) then {
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
    };
};

if (!_canRun) exitWith {
    mdu_jam_active = false;
    player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
};

// Battery drain per 0.15s tick scaled by power mode (LOW = 0.5x / ~6 min, MED = 1.0x / ~3 min, HIGH Overdrive = 3.0x / ~1 min)
private _unlimBag = missionNamespace getVariable ["mdu_jammer_bagUnlimitedBattery", false];
private _bagObj = backpackContainer player;
private _charge = if (!isNull _bagObj) then {_bagObj getVariable ["mdu_jammerCharge", 100]} else {100};

if (!_unlimBag) then {
    private _medMin = (missionNamespace getVariable ["mdu_jammer_batteryMinutesMed", 3.0]) max 0.25;
    private _baseDrainPerSec = 100 / (_medMin * 60);
    private _mult = [0.5, 1.0, 3.0] select mdu_jam_powerIdx;
    _charge = (_charge - (_baseDrainPerSec * _mult * 0.15)) max 0;
    if (!isNull _bagObj) then {
        // Sync battery charge locally every tick; broadcast periodically or on depletion
        _bagObj setVariable ["mdu_jammerCharge", _charge, _charge <= 0.1];
    };

    // Low-battery warning at 15%
    if (_charge > 14.5 && {_charge <= 15.2}) then {
        hintSilent parseText "<t color='#FFAA33'>MDU Jammer: Battery LOW (15%)!</t>";
    };

    // Auto shutoff on empty battery with loud blocking 3D error buzzer!
    if (_charge <= 0) exitWith {
        mdu_jam_active = false;
        player setVariable ["mdu_jammerState", [false, 0, mdu_jam_powerIdx], true];
        playSound3D ["mdu_jammer\sounds\mdu_battery_empty.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 1.8, 1.0, 20];
        hintSilent parseText "<t color='#EE4433' size='1.1'>JAMMER BACKPACK BATTERY EMPTY (0%)!</t><br/>Reload with RCtrl+R or ACE Self-Interact.";
    };
};

// Subtle 3D industrial RF transformer hum every 3.4s (heard by close teammates)
private _now = diag_tickTime;
if (mdu_jam_active && {_now - mdu_jam_lastHumTime >= 3.4}) then {
    mdu_jam_lastHumTime = _now;
    private _humPitch = [0.88, 1.0, 1.18] select mdu_jam_powerIdx;
    playSound3D ["mdu_jammer\sounds\mdu_jammer_hum.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.35], 0.65, _humPitch, 11];
};
