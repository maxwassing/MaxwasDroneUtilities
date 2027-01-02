// Shared MDU Shakedown test helpers (compiled on every machine as skd_lib_mdu)
createHashMapFromArray [
    ["spawnAirDrone", {
        params ["_cls", "_posASL", ["_side", east], ["_fiberOptic", false]];
        private _d = createVehicle [_cls, ASLToAGL _posASL, [], 0, "FLY"];
        _d setPosASL _posASL;
        _d engineOn true;

        private _aiCls = switch (_side) do {
            case west:        {"B_UAV_AI"};
            case independent: {"I_UAV_AI"};
            default           {"O_UAV_AI"};
        };
        private _grp = createGroup [_side, true];
        createVehicleCrew _d;
        private _tmpGrp = group driver _d;
        if (count (crew _d) > 0) then {
            (crew _d) joinSilent _grp;
        };
        if (!isNull _tmpGrp && {_tmpGrp != _grp} && {count (units _tmpGrp) == 0}) then {
            deleteGroup _tmpGrp;
        };
        if (isNull (driver _d)) then {
            private _drv = _grp createUnit [_aiCls, [0, 0, 0], [], 0, "NONE"];
            _drv moveInDriver _d;
        };
        if ((count (allTurrets _d)) > 0 && {isNull (gunner _d)}) then {
            private _gun = _grp createUnit [_aiCls, [0, 0, 0], [], 0, "NONE"];
            _gun moveInGunner _d;
            if (vehicle _gun != _d) then {deleteVehicle _gun;};
        };
        if (_fiberOptic) then {
            _d setVariable ["mdu_isFiberOptic", true, true];
        };
        _d
    }],
    ["cleanupVehicles", {
        params ["_objs"];
        {
            if (!isNull _x) then {
                _x setVariable ["mdu_ai_stop", true, true];
                _x setVariable ["mdu_cram_stop", true, true];
                _x setVariable ["mdu_alarm_active", false, true];
                _x setVariable ["mdu_hel_running", false, true];
                _x setVariable ["mdu_ew_specActive", false, true];
                _x setVariable ["mdu_laser_beam", [false], true];
                {deleteVehicle _x;} forEach (crew _x);
                deleteVehicle _x;
            };
        } forEach _objs;
    }]
]
