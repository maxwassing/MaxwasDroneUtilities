/*
 * Author: Maxwa
 * Inspects any drone, fixed-wing UCAV, heavy helicopter UAV, ground UGV, or naval USV
 * across ALL driver/pilot ([-1]) and gunner turrets ([0], etc.) to separate real combat
 * weapons from non-combat tools (Laserdesignator, CMFlareLauncher, SmokeLauncher,
 * DeminingDisruptor, ProbingWeapon, Horns).
 *
 * Arguments:
 * 0: Vehicle / Drone <OBJECT>
 *
 * Return Value:
 * [
 *   _combatWpns,     // ARRAY of [wpnClass, turretPath, roleCat, ammoLeft]
 *                    // roleCat in ["AA", "ATGM", "BOMB", "ROCKET", "GMG", "GUN"]
 *   _totalAmmo,      // NUMBER total live rounds/missiles across all combat weapons
 *   _laserInfo       // ARRAY [laserWpn, turretPath] or [] if none
 * ]
 */

params [["_veh", objNull, [objNull]]];

if (isNull _veh) exitWith {[[], 0, []]};

private _isNonCombat = {
    params ["_w"];
    private _wl = toLower _w;
    (_wl == "") ||
    {_wl find "laser" >= 0} ||
    {_wl find "designator" >= 0} ||
    {_wl find "flare" >= 0} ||
    {_wl find "chaff" >= 0} ||
    {_wl find "smoke" >= 0} ||
    {_wl find "horn" >= 0} ||
    {_wl find "probing" >= 0} ||
    {_wl find "demining" >= 0} ||
    {_wl find "disruptor" >= 0} ||
    {_wl find "camera" >= 0} ||
    {_wl find "safe" >= 0} ||
    {_wl find "fake" >= 0} ||
    {_wl find "marker" >= 0}
};

private _classifyRole = {
    params ["_w"];
    private _wl = toLower _w;
    if (
        _wl find "amraam" >= 0 || {_wl find "missile_aa" >= 0} || {_wl find "aa_04" >= 0} ||
        {_wl find "aa_03" >= 0} || {_wl find "aim9" >= 0} || {_wl find "aim120" >= 0} ||
        {_wl find "asraam" >= 0} || {_wl find "bim9x" >= 0} || {_wl find "zephyr" >= 0} ||
        {_wl find "falchion" >= 0} || {_wl find "stinger" >= 0} || {_wl find "igla" >= 0} ||
        {_wl find "r73" >= 0} || {_wl find "r77" >= 0}
    ) exitWith {"AA"};

    if (
        _wl find "gbu" >= 0 || {_wl find "bomb" >= 0} || {_wl find "mk82" >= 0} ||
        {_wl find "kab" >= 0} || {_wl find "sdb" >= 0} || {_wl find "cluster" >= 0}
    ) exitWith {"BOMB"};

    if (
        _wl find "scalpel" >= 0 || {_wl find "hellfire" >= 0} || {_wl find "agm114" >= 0} ||
        {_wl find "agm_65" >= 0} || {_wl find "agm65" >= 0} || {_wl find "maverick" >= 0} ||
        {_wl find "macer" >= 0} || {_wl find "sharur" >= 0} || {_wl find "vikhr" >= 0} ||
        {_wl find "ataka" >= 0} || {_wl find "kh25" >= 0} || {_wl find "kh29" >= 0} ||
        {_wl find "missile_agm" >= 0} || {_wl find "atgm" >= 0} || {_wl find "guided" >= 0}
    ) exitWith {"ATGM"};

    if (
        _wl find "dar" >= 0 || {_wl find "dagr" >= 0} || {_wl find "hydra" >= 0} ||
        {_wl find "skyfire" >= 0} || {_wl find "shrieker" >= 0} || {_wl find "tratnyr" >= 0} ||
        {_wl find "rocket" >= 0} || {_wl find "ffar" >= 0} || {_wl find "crv7" >= 0} ||
        {_wl find "s8" >= 0} || {_wl find "s5" >= 0}
    ) exitWith {"ROCKET"};

    if (
        _wl find "gmg" >= 0 || {_wl find "mk19" >= 0} || {_wl find "ags30" >= 0} ||
        {_wl find "40mm" >= 0} || {_wl find "grenade" >= 0}
    ) exitWith {"GMG"};

    "GUN"
};

private _magsAll = magazinesAmmo _veh;
private _countWeaponAmmo = {
    params ["_w", "_tp"];
    private _inW = (_veh ammo _w) max 0;
    private _cfgW = configFile >> "CfgWeapons" >> _w;
    private _comp = (getArray (_cfgW >> "magazines")) apply {toLower _x};
    {
        private _muzz = _x;
        if (_muzz != "this") then {
            { _comp pushBackUnique (toLower _x); } forEach (getArray (_cfgW >> _muzz >> "magazines"));
        };
    } forEach (getArray (_cfgW >> "muzzles"));

    private _mSum = 0;
    {
        if ((toLower (_x select 0)) in _comp) then {
            _mSum = _mSum + ((_x select 1) max 0);
        };
    } forEach _magsAll;

    // Also inspect pylon magazines for dynamicLoadout aircraft/helicopters
    private _pylMags = _veh magazinesTurret _tp;
    private _pSum = 0;
    {
        if ((toLower _x) in _comp) then {
            private _cnt = _veh magazineTurretAmmo [_x, _tp];
            if (_cnt > 0) then {_pSum = _pSum + _cnt;};
        };
    } forEach _pylMags;

    (_inW max _mSum) max _pSum
};

private _turrets = (allTurrets [_veh, false]) + [[-1]];
private _combatWpns = [];
private _seenKeys = [];
private _laserInfo = [];
private _totalAmmo = 0;

private _scanTurret = {
    params ["_tp", "_wList"];
    {
        private _w = _x;
        private _wl = toLower _w;
        if (_laserInfo isEqualTo [] && {_wl find "laserdesignator" >= 0}) then {
            _laserInfo = [_w, _tp];
        };
        if !([_w] call _isNonCombat) then {
            private _key = format ["%1|%2", _wl, _tp];
            if !(_key in _seenKeys) then {
                _seenKeys pushBack _key;
                private _roleCat = [_w] call _classifyRole;
                private _aLeft = [_w, _tp] call _countWeaponAmmo;
                _combatWpns pushBack [_w, _tp, _roleCat, _aLeft];
                _totalAmmo = _totalAmmo + _aLeft;
            };
        };
    } forEach _wList;
};

{
    private _tp = _x;
    [_tp, _veh weaponsTurret _tp] call _scanTurret;
} forEach _turrets;

// Legacy fallback ONLY if no turret (including [-1]) reported any combat weapons
if (_combatWpns isEqualTo []) then {
    [[-1], weapons _veh] call _scanTurret;
};

[_combatWpns, _totalAmmo, _laserInfo]
