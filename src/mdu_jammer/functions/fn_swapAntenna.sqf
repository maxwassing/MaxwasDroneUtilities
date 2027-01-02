/*
 * Author: Maxwa
 * Swaps between carried MDU / Contact antennas on the MDU EW Spectrum Gun
 * via scroll-wheel action with Arma's native "GestureChangeAntenna" hand animation!
 */

if (mdu_jam_swappingAntenna) exitWith {};
if (isNull player || {!alive player}) exitWith {};
if !([currentWeapon player] call MDU_fnc_isEwGun) exitWith {};

private _allValid = [
    "MDU_Antenna_Scanner",
    "MDU_Antenna_Jammer",
    "MDU_Antenna_Hijack",
    "MDU_Antenna_Dazzler",
    "muzzle_antenna_01_f",
    "muzzle_antenna_03_f",
    "muzzle_antenna_02_f"
];
private _allValidL = _allValid apply {toLower _x};

private _cur = (handgunItems player) param [0, ""];
private _curL = toLower _cur;

// Find all compatible antennas carried in uniform/vest/backpack (excluding currently mounted)
private _carried = [];
{
    private _itL = toLower _x;
    if ((_itL in _allValidL) && {_itL != _curL}) then {
        _carried pushBackUnique _x;
    };
} forEach (items player);

if (_carried isEqualTo []) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText "<t color='#FFAA33'>No other MDU antenna in your inventory.</t>";
};

// Pick next antenna in deterministic order (Scanner -> EMP Jammer -> Hijack)
private _orderIdx = {
    params ["_cls"];
    private _idx = _allValidL find (toLower _cls);
    if (_idx < 0) then {99} else {_idx}
};
private _curIdx = if (_cur == "") then {-1} else {[_cur] call _orderIdx};

private _sorted = [_carried, [], {[_x] call _orderIdx}, "ASCEND"] call BIS_fnc_sortBy;
private _nextAnt = _sorted select 0;
{
    if (([_x] call _orderIdx) > _curIdx) exitWith {
        _nextAnt = _x;
    };
} forEach _sorted;

mdu_jam_swappingAntenna = true;

// Play Arma 3's built-in first-person antenna swap hand gesture!
player playActionNow "GestureChangeAntenna";
playSound "MDU_UI_Click";

[_cur, _nextAnt] spawn {
    params ["_oldAnt", "_newAnt"];

    sleep 0.70;

    if (!isNull player && {alive player} && {[currentWeapon player] call MDU_fnc_isEwGun}) then {
        if (_newAnt in (items player)) then {
            // Remove new antenna FIRST to guarantee inventory space for the swapped-out old antenna (never loses items on full 10kg Jammer Bags!)
            player removeItem _newAnt;
            if (_oldAnt != "") then {
                player removeHandgunItem _oldAnt;
            };
            player addHandgunItem _newAnt;

            if (_oldAnt != "") then {
                if (player canAdd _oldAnt) then {
                    player addItem _oldAnt;
                } else {
                    private _gwh = createVehicle ["GroundWeaponHolder", getPosATL player, [], 0, "CAN_COLLIDE"];
                    _gwh setPosATL (getPosATL player);
                    _gwh addItemCargoGlobal [_oldAnt, 1];
                };
            };

            playSound3D ["mdu_jammer\sounds\mdu_antenna_swap.wav", player, false, (eyePos player) vectorAdd [0, 0, -0.18], 1.05, 1.0, 10];

            private _dispName = getText (configFile >> "CfgWeapons" >> _newAnt >> "displayName");
            private _role = [_newAnt] call MDU_fnc_getAntennaRole;
            private _dazGreen = (missionNamespace getVariable ["mdu_jammer_dazzlerColor", "VIOLET"]) == "GREEN";
            private _col = switch (_role) do {
                case "EMP_GUN":  {"#FFAA33"};
                case "HIJACKER": {"#55DDFF"};
                case "DAZZLER":  {if (_dazGreen) then {"#44FF88"} else {"#9988FF"}};
                default          {"#55EE99"};
            };
            hintSilent parseText format ["<t color='%1' size='1.08'>ANTENNA SWAPPED</t><br/>%2", _col, _dispName];
        };
    };

    sleep 0.35;
    mdu_jam_swappingAntenna = false;
};
