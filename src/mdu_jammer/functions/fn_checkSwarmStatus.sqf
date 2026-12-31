/*
 * Author: Maxwa
 * Displays a concise tactical overview of all friendly drones within 1500m
 * (style, order, distance, weapons-hold state, and connected UAV indicator).
 */

if (!hasInterface || {isNull player} || {!alive player}) exitWith {};

private _pSide = side group player;
private _conn = getConnectedUAV player;
private _drones = allUnitsUAV select {
    !isNull _x && {alive _x} && {[_x] call MDU_fnc_isDrone} && {(player distance _x) <= 1500} && {
        private _s = side group _x;
        if (_s isEqualTo sideUnknown || {_s isEqualTo civilian}) then {
            _s = [east, west, independent, civilian] param [getNumber (configOf _x >> "side"), sideUnknown];
        };
        _s isEqualTo _pSide
    }
};

if (_drones isEqualTo []) exitWith {
    playSound "MDU_UI_Click";
    hintSilent parseText "<t color='#55DDFF' size='1.06'>MDU DRONE TERMINAL</t><br/><t size='0.9' color='#CCCCCC'>No friendly drones active within 1500m.</t>";
};

private _lines = [format ["<t color='#55EE99' size='1.06'>MDU DRONE SWARM (%1 ACTIVE)</t>", count _drones]];
{
    if (_forEachIndex >= 8) exitWith {
        _lines pushBack format ["<t size='0.85' color='#AAAAAA'>... +%1 more drones</t>", (count _drones) - 8];
    };
    private _dn = getText (configOf _x >> "displayName");
    private _st = if (_x getVariable ["mdu_ai_running", false]) then {_x getVariable ["mdu_ai_style", "AI"]} else {"MANUAL"};
    private _ord = _x getVariable ["mdu_ai_order", if (_x getVariable ["mdu_ai_running", false]) then {"GUARD"} else {"MANUAL"}];
    private _hf = if (_x getVariable ["mdu_ai_holdFire", false]) then {" [HOLD]"} else {""};
    private _mk = if (_x isEqualTo _conn) then {"<t color='#55EE99'>* </t>"} else {"  "};
    _lines pushBack format ["%1<t size='0.86' color='#EEEEEE'>%2</t> <t size='0.84' color='#55DDFF'>[%3/%4%5]</t> <t size='0.82' color='#BBBBBB'>%6m</t>", _mk, _dn, _st, _ord, _hf, round (player distance _x)];
} forEach _drones;

_lines pushBack "<t size='0.80' color='#999999'>Use ACE Equipment -> MDU Drone Command (or Scroll) to issue orders.</t>";
playSound "MDU_UI_Click";
hintSilent parseText (_lines joinString "<br/>");
