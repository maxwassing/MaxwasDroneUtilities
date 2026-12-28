/*
 * Author: Maxwa
 * Returns the active MDU EW Spectrum Gun power/range profile adjusted via
 * standard Arma weapon zeroing/range keys (Page Up / Page Down).
 *
 * Return Value:
 * [Label <STRING>, RangeMultiplier <NUMBER>, DrainMultiplier <NUMBER>, Index <NUMBER>]
 *   0 = ECO   (50% range, 0.50x battery drain -> 200m EMP/Hijack, 600m Scanner)
 *   1 = STD   (100% range, 1.00x battery drain -> 400m EMP/Hijack, 1200m Scanner - default)
 *   2 = BOOST (150% range, 2.25x battery drain -> 600m EMP/Hijack, 1800m Scanner)
 */

private _idx = ((missionNamespace getVariable ["mdu_jam_gunPowerIdx", 1]) max 0) min 2;

[
    ["ECO",   0.50, 0.50, 0],
    ["STD",   1.00, 1.00, 1],
    ["BOOST", 1.50, 2.25, 2]
] select _idx
