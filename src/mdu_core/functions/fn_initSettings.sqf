/*
 * Author: Maxwa
 * Registers CBA Settings for Maxwa's Drone Utilities (Core & Detector).
 * Executed during PreInit on all machines.
 */

if (missionNamespace getVariable ["mdu_core_settingsInit", false]) exitWith {};
mdu_core_settingsInit = true;

private _catCore = ["Maxwa's Drone Utilities", "1. Core & Detection"];
private _catUI   = ["Maxwa's Drone Utilities", "2. Detector Radar & Camera"];
private _catAud  = ["Maxwa's Drone Utilities", "3. 3D Audio & Spectrum Device"];

// Helper to parse comma-separated classname lists into lowercase arrays
MDU_fnc_parseClassList = {
    params [["_str", "", [""]]];
    if (_str isEqualTo "") exitWith {[]};
    private _parts = _str splitString ",; ";
    private _out = [];
    {
        private _clean = toLower (trim _x);
        if (_clean != "") then {_out pushBackUnique _clean};
    } forEach _parts;
    _out
};

// ============================================================================
// 1. CORE & DETECTION SETTINGS
// ============================================================================
[
    "mdu_core_detectUGV",
    "CHECKBOX",
    ["Detect Ground UGVs & USVs", "Detect unmanned ground vehicles (Stomper, ED-1D/E, mod UGVs) and naval USVs in addition to flying UAVs."],
    _catCore,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_core_detectStaticTurrets",
    "CHECKBOX",
    ["Detect Autonomous Static Turrets", "Also detect autonomous static weapons / SAM launchers (e.g. Mk30A, Praetorian)."],
    _catCore,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_core_detectGroundDrones",
    "CHECKBOX",
    ["Detect Idle / Parked Drones", "When enabled, even powered-off drones parked on the ground will emit a detectable RF signal."],
    _catCore,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_core_fiberOpticImmune",
    "CHECKBOX",
    ["Fiber-Optic Drones Immune to RF", "Fiber-optic guided drones (e.g. KVN or drones marked via MDU module) emit no RF signal and cannot be detected."],
    _catCore,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_core_keepAiFueled",
    "CHECKBOX",
    ["Keep AI Drones Fueled (Unlimited AI Battery)", "Prevents AI-flown drones (such as Crocus FPVs) from running out of fuel/battery after ~14 min. Jammed and player-controlled drones still drain normally."],
    _catCore,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_core_extraDroneClasses",
    "EDITBOX",
    ["Extra Drone Classnames", "Comma-separated list of additional vehicle classnames to treat as RF drones."],
    _catCore,
    "",
    1,
    {
        params ["_value"];
        mdu_core_extraParsed = [_value] call MDU_fnc_parseClassList;
    }
] call CBA_fnc_addSetting;

[
    "mdu_core_blacklistClasses",
    "EDITBOX",
    ["Ignored Drone Classnames", "Comma-separated list of vehicle classnames that the detector should always ignore."],
    _catCore,
    "",
    1,
    {
        params ["_value"];
        mdu_core_blacklistParsed = [_value] call MDU_fnc_parseClassList;
    }
] call CBA_fnc_addSetting;

// ============================================================================
// 2. DETECTOR RADAR & CAMERA SETTINGS
// ============================================================================
[
    "mdu_detector_requireItem",
    "CHECKBOX",
    ["Require MDU Drone Detector Item", "Players must carry the MDU Drone Detector item in their uniform, vest, or backpack to use the radar and audio alerts."],
    _catUI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_soloRange",
    "SLIDER",
    ["Solo Pocket RD-1 Range (m)", "Detection range in meters for a lone player carrying only the pocket RD-1 Drone Detector without a Sensor/Relay Backpack (default 300m; Sensor Backpack boosts to Max Range below)."],
    _catUI,
    [150, 1000, 300, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_maxRange",
    "SLIDER",
    ["Sensor Backpack / Full Radar Max Range (m)", "Maximum RF detection distance in meters when wearing or near an MDU Sensor/Data-Relay Backpack (or when triangulation is disabled)."],
    _catUI,
    [250, 2000, 1000, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_triangulation",
    "CHECKBOX",
    ["Realistic RD-1 Triangulation (1 / 2 / 3+ Players)", "Solo RD-1 acts like a real Tsukorok/Chuika (beeps + signal-strength rings + live CAM); 2 players unlock rough direction sectors; 3+ spaced players or a Sensor Backpack unlock pinpoint 2D radar blips."],
    _catUI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_allowCameraIntercept",
    "CHECKBOX",
    ["Allow Live Camera Intercept (PiP)", "Allow players to intercept and view live drone camera feeds via the CAM button (requires Arma PiP enabled)."],
    _catUI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_rightCtrlOnly",
    "CHECKBOX",
    ["Right-Ctrl Guard (Protect Stance Adjust)", "When Ctrl keybinds are used, ignore Left Ctrl so Arma stance adjust (Left Ctrl + W/A/S/D) never triggers the detector."],
    _catUI,
    true,
    0
] call CBA_fnc_addSetting;

[
    "mdu_detector_hudCorner",
    "LIST",
    ["Radar HUD Screen Position", "Choose a quick corner preset OR select Arma Layout Editor to drag the MDU HUD freely under Esc -> Options -> Layout."],
    _catUI,
    [["BOTTOM_RIGHT", "BOTTOM_LEFT", "TOP_RIGHT", "TOP_LEFT", "LAYOUT_EDITOR"], ["Bottom Right", "Bottom Left", "Top Right", "Top Left", "Arma Layout Editor"], 0],
    0,
    {
        if (hasInterface && {!isNil "MDU_fnc_rebuildHudIfOpen"}) then {
            call MDU_fnc_rebuildHudIfOpen;
        };
    }
] call CBA_fnc_addSetting;

[
    "mdu_detector_hudScale",
    "SLIDER",
    ["Radar HUD Scale", "Visual size multiplier of the MDU Drone Detector display."],
    _catUI,
    [0.75, 1.5, 1.0, 2],
    0,
    {
        if (hasInterface && {!isNil "MDU_fnc_rebuildHudIfOpen"}) then {
            call MDU_fnc_rebuildHudIfOpen;
        };
    }
] call CBA_fnc_addSetting;

// ============================================================================
// 3. 3D AUDIO & CONTACT SPECTRUM DEVICE SETTINGS
// ============================================================================
[
    "mdu_detector_audioVolume",
    "SLIDER",
    ["3D Beep Volume", "Volume multiplier for 3D detector alert & proximity beeps heard by you and nearby teammates."],
    _catAud,
    [0.2, 5.0, 2.2, 1],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_audioDistance",
    "SLIDER",
    ["3D Beep Audible Distance (m)", "Maximum distance in meters at which teammates can hear your detector beeping."],
    _catAud,
    [5, 50, 22, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_spectrumEnabled",
    "CHECKBOX",
    ["Enable Contact Spectrum Device Scanning", "Show live directional RF peaks for drones & UGVs on the Contact Spectrum Device (hgun_esd_01_F) 3D screen."],
    _catAud,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_spectrumRange",
    "SLIDER",
    ["Spectrum Device Scanner Standard Range (m)", "Standard (STD) range in meters for the MDU Scanner Antenna (ECO = 50%, BOOST = 150%; default 800 / 1600 / 2400 m)."],
    _catAud,
    [400, 3000, 1600, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_overrideContactEM",
    "CHECKBOX",
    ["Also Use Vanilla Contact Spectrum Device for MDU", "MDU EW Spectrum Gun (MDU_EW_Gun) ALWAYS works cleanly without breaking Contact DLC. Enable this if vanilla Contact hgun_esd_01_F should also act as an MDU EW Gun on non-Contact missions."],
    _catAud,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_scannerMapMarkers",
    "CHECKBOX",
    ["Scanner Antenna Client-Side Map Dot (Optional)", "Disabled by default for pure milsim. When enabled, scanning or pinging a drone places a temporary local dot on your own map & minimap."],
    _catAud,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_scannerPingDuration",
    "SLIDER",
    ["Scanner RF Ping / AR Tag Duration (s)", "How many seconds a Scanner Antenna active RF Ping stays locked on your EW strip, MDU AR Visor 3D tag, and RD-1 Radar IFF (default 60s)."],
    _catAud,
    [10, 180, 60, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_arRd1Link",
    "CHECKBOX",
    ["MDU AR Visor: Link Close-Range RD-1 Blips (Arcade)", "Disabled by default for realistic role separation (AR Visor displays LPDA Scanner-tagged drones and optional soft RF probability waves). Enable for arcade close-range (<=300m) exact LOS brackets from a solo RD-1."],
    _catAud,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_arRfOverlay",
    "CHECKBOX",
    ["MDU AR Visor: Soft RF & Jammer Wave Indicators", "When wearing MDU AR Visor with an MDU Sensor Backpack OR aiming the EW Gun LPDA Scanner, projects realistic uncertain RF bearing/frequency probability halos (NO free IFF) and magenta enemy jammer waves."],
    _catAud,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_arShareMode",
    "LIST",
    ["MDU AR Visor: Share Scanner Tags With", "Controls who receives your Scanner Antenna 3D AR tags when wearing an MDU C-UAS AR Visor (default: Friendly Team / Side within datalink range)."],
    _catAud,
    [["SIDE", "GROUP", "SELF"], ["Friendly Team / Side (Default)", "Squad / Group Only", "Self Only"], 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_arShareRange",
    "SLIDER",
    ["MDU AR Visor: Solo Tag Datalink Range (m)", "Maximum distance in meters from a Spotter WITHOUT a Sensor Backpack at which teammates receive shared Scanner tags (default 500m)."],
    _catAud,
    [100, 1500, 500, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_sensorTagDuration",
    "SLIDER",
    ["Sensor Backpack: Extended AR Tag Duration (s)", "How many seconds Scanner tags persist when scanned by a Spotter carrying an MDU Sensor/Data-Relay Backpack (default 300s / 5 min)."],
    _catAud,
    [60, 600, 300, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_sensorShareRange",
    "SLIDER",
    ["Sensor Backpack: Extended AR Datalink Range (m)", "Extended team AR datalink radius in meters when the Spotter carries an MDU Sensor/Data-Relay Backpack (default 1500m)."],
    _catAud,
    [500, 3000, 1500, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_sensorTagVehicles",
    "CHECKBOX",
    ["Sensor Backpack: Tag Enemy Helicopters & Vehicles", "Allows Spotters wearing an MDU Sensor/Data-Relay Backpack to also scan & share 3D AR tags on active enemy helicopters, aircraft, and armored vehicles."],
    _catAud,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_detector_jammerEsm",
    "CHECKBOX",
    ["Jammer ESM Detection (Home-on-Jam)", "Allows RD-1 Detectors and LPDA Scanners to detect and bear on active enemy RF Jammer Backpacks and Static/Vehicle Jammers at 2.5x their jamming radius."],
    _catAud,
    true,
    1
] call CBA_fnc_addSetting;

// ============================================================================
// 4. JAMMER BACKPACK & DIRECTIONAL ANTI-DRONE GUN SETTINGS
// ============================================================================
private _catJam = ["Maxwa's Drone Utilities", "4. Jammer & Anti-Drone Gun"];

[
    "mdu_jammer_enabled",
    "CHECKBOX",
    ["Enable Jammer System", "Master toggle for MDU Jammer Backpacks, Static/Vehicle Jammers, and Directional Anti-Drone Gun."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_lowRange",
    "SLIDER",
    ["Jammer Backpack: LOW Range (m)", "Effective jamming bubble radius on LOW power mode (lowest battery drain)."],
    _catJam,
    [20, 150, 50, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_medRange",
    "SLIDER",
    ["Jammer Backpack: MED Range (m)", "Effective jamming bubble radius on MEDIUM power mode (balanced battery drain)."],
    _catJam,
    [40, 250, 100, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_highRange",
    "SLIDER",
    ["Jammer Backpack: HIGH / Overdrive Range (m)", "Effective jamming bubble radius on HIGH / OVERDRIVE power mode (~1 min battery at default 3x drain)."],
    _catJam,
    [80, 400, 200, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_batteryMinutesMed",
    "SLIDER",
    ["Battery Duration at MED Power (min)", "Minutes one UAV battery lasts on MED power (LOW = 0.5x drain / ~6 min, HIGH Overdrive = 3.0x drain / ~1 min)."],
    _catJam,
    [0.5, 20, 3.0, 1],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_affectFriendly",
    "CHECKBOX",
    ["Jammer Affects Friendly RF Drones", "Realistic broadband RF jamming: friendly UAVs/UGVs inside the active jamming bubble also lose control."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_treInterference",
    "CHECKBOX",
    ["TRE / ACRE2 Radio Voice Distortion on Jamming", "When @LT_TRE (or ACRE2) is loaded, active Jammer Backpacks and EW Gun EMP beams realistically distort nearby radio voices during speech (zero constant background static!)."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_gunRange",
    "SLIDER",
    ["Anti-Drone Gun Standard Range (m)", "Standard (STD) directional EMP/RF jamming range in meters (ECO = 50%, BOOST = 150%; default 200/400/600m)."],
    _catJam,
    [100, 800, 400, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_gunCone",
    "SLIDER",
    ["EW Spectrum Gun Aim Cone (deg per side)", "Half-angle width (degrees per side) of the directional beam cone for ALL MDU EW Spectrum Gun antennas (EMP Jammer, Hijack, and Scanner). Default 10 deg per side (20 deg total cone)."],
    _catJam,
    [4, 35, 10, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_gunTimeToJam",
    "SLIDER",
    ["Anti-Drone Gun Time to Disable (s)", "Seconds of continuous RF beam needed to knock a drone or UGV out of control."],
    _catJam,
    [0.5, 8.0, 2.2, 1],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_requireJammerAntenna",
    "CHECKBOX",
    ["Anti-Drone Gun Requires Jammer Antenna", "When enabled, directional jamming requires muzzle_antenna_03_f (SD Jammer Antenna). Disable to allow any Spectrum Device antenna."],
    _catJam,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_defaultEffect",
    "LIST",
    ["Jammed Drone Crash Behavior (Admin Choice)", "Controls what happens when a jammed drone hits the ground: Natural Impact (armed FPVs detonate on crash; normal recon UAVs land dead) or Safe Disarm (all jammed drones fall without exploding)."],
    _catJam,
    [["IMPACT", "CRASH"], ["Natural Impact (FPVs Explode on Crash, UAVs Safe)", "Safe Disarm (All Jammed Drones Fall Safely)"], 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_reloadThreshold",
    "SLIDER",
    ["Max Battery % Allowed to Reload", "Prevents accidentally wasting a fresh battery: devices can only be reloaded when charge is below this percentage (default 50%)."],
    _catJam,
    [10, 99, 50, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_gunUnlimitedBattery",
    "CHECKBOX",
    ["EW Spectrum Gun: Unlimited Battery (Optional)", "When enabled, the handheld MDU EW Spectrum Gun does not consume battery while jamming, hijacking, or using Scanner BOOST."],
    _catJam,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_bagUnlimitedBattery",
    "CHECKBOX",
    ["Jammer Backpack: Unlimited Battery (Optional)", "When enabled, equipped MDU RF Jammer Backpacks do not consume battery charge while active."],
    _catJam,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasRange",
    "SLIDER",
    ["C-UAS Micro-Interceptor Max Range (m)", "Maximum optical lock-on range in meters for the MDU C-UAS Interceptor Launcher (default 1000m)."],
    _catJam,
    [200, 1500, 1000, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasMinRange",
    "SLIDER",
    ["C-UAS Micro-Interceptor Min Range (m)", "Minimum optical lock-on engagement range in meters for the MDU C-UAS Interceptor Launcher (default 30m)."],
    _catJam,
    [15, 100, 30, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasLockTime",
    "SLIDER",
    ["C-UAS Micro-Interceptor Optical Lock Time (s)", "Seconds of optical sight alignment needed to lock onto a drone before firing (default 1.35s)."],
    _catJam,
    [0.5, 4.0, 1.35, 2],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasRequireLock",
    "CHECKBOX",
    ["C-UAS Launcher: Require Optical Lock to Fire", "When enabled, prevents dumbfire without an optical drone lock (like a real Stinger). Disabled by default so straight dumbfire is allowed."],
    _catJam,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasArPreLock",
    "CHECKBOX",
    ["C-UAS Launcher: AR Visor Hip-Fire Pre-Lock", "When wearing MDU AR Visor with CLU battery loaded, Scanner-tagged drones (yours or shared by teammates) acquire rapid datalink hip-fire lock without entering CLU optics."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasShotsPerBattery",
    "SLIDER",
    ["C-UAS Launcher CLU: Guided Shots per Battery", "How many optically guided launches one MDU_Battery / ACE_UAVBattery powers in the C-UAS Launcher CLU (default 5 shots = 20% per guided shot; dumbfire uses 0%)."],
    _catJam,
    [1, 10, 5, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasUnlimitedBattery",
    "CHECKBOX",
    ["C-UAS Launcher CLU: Unlimited Battery (Optional)", "When enabled, the C-UAS Launcher optical CLU does not require loading an MDU_Battery / ACE_UAVBattery."],
    _catJam,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_cuasEmpRadius",
    "SLIDER",
    ["C-UAS EMP-Pulse Rocket Blast Radius (m)", "Wide-area RF EMP shutdown radius in meters for the MDU_Mag_CUAS_EMP anti-swarm canister (default 100m; drops all RF drones in FALL mode, respects Fiber-Optic immunity)."],
    _catJam,
    [30, 250, 100, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_laserVisMode",
    "LIST",
    ["C-UAS Laser Visibility Mode", "Controls how MDU Optical Dazzler and HEL Laser Turret beams appear to the naked eye (NVG/IR beams ALWAYS render brightly through Night Vision!)."],
    _catJam,
    [[0, 1, 2], ["IR-Only + Target Sparks (Realistic)", "Subtle Visible Beam + Bright IR (Hybrid)", "Full Visible Beam (2035)"], 1],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_dazzlerColor",
    "LIST",
    ["Optical Dazzler Wavelength / Color", "Select the handheld MDU Optical Laser Dazzler beam & glare wavelength: modern 450nm Blue-Violet InGaN anti-drone diode (default) or classic 532nm Tactical Green (GLARE MOUT)."],
    _catJam,
    [["VIOLET", "GREEN"], ["Blue-Violet 450nm (C-UAS Default)", "Tactical Green 532nm (GLARE MOUT)"], 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_dazzlerRange",
    "SLIDER",
    ["Optical Dazzler Standard Range (m)", "Standard (STD) optical dazzler range on MDU EW Gun (ECO = 50%, BOOST = 150%; default 150 / 300 / 450 m). Works on RF and Fiber-Optic drones!"],
    _catJam,
    [100, 600, 300, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_dazzlerCanKill",
    "CHECKBOX",
    ["Optical Dazzler: Close-Range Sensor Burnout (180m)", "If enabled, holding the Optical Dazzler steadily on a drone within 180m for 3.5s fries its optics/rotors (~35% battery). Disable for strictly non-lethal 2025 camera blinding only."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_dazzlerBlindInfantry",
    "CHECKBOX",
    ["Optical Dazzler: Blind & Suppress Infantry (100m)", "Realistic 450nm blue-violet / 532nm green optical light field: shining the Optical Dazzler into enemy AI or PvP soldiers within 100m temporarily blinds/suppresses them (brighter bloom under NVGs!)."],
    _catJam,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_netRange",
    "SLIDER",
    ["Anti-Drone Net Tube Max Range (m)", "Maximum effective reach in meters for the disposable twist-to-fire MDU Anti-Drone Net Tube (default 35m; catches RF and Fiber-Optic FPV drones)."],
    _catJam,
    [15, 50, 35, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_pikeMaxRange",
    "SLIDER",
    ["40mm Pike SAL Laser-Guided Max Range (m)", "Maximum Semi-Active Laser guidance acquisition range in meters for the UGL-fired MDU 40mm Pike SAL mini-missile (default 2000m)."],
    _catJam,
    [400, 2500, 2000, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_jammer_drone40JamDuration",
    "SLIDER",
    ["40mm Drone40 Airborne Jammer Endurance (s)", "How many seconds a tube-launched 40mm Drone40 Airborne Jammer radiates its 65m RF bubble before its micro-battery runs out (default 95s)."],
    _catJam,
    [30, 300, 95, 0],
    1
] call CBA_fnc_addSetting;

// ============================================================================
// 5. DRONE HIJACKING (OPTIONAL MODULE)
// ============================================================================
private _catHij = ["Maxwa's Drone Utilities", "5. Drone Hijacking"];

[
    "mdu_hijack_enabled",
    "CHECKBOX",
    ["Enable Drone Hijacking", "Allows players to capture enemy RF drones/UGVs via Spectrum Device or UAV Terminal (manual flight + map waypoints)."],
    _catHij,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_hijack_range",
    "SLIDER",
    ["Hijack Standard Range (m)", "Standard (STD) distance in meters from which a player can hijack an enemy RF drone or UGV (ECO = 50%, BOOST = 150%; default 200/400/600m)."],
    _catHij,
    [100, 800, 400, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_hijack_duration",
    "SLIDER",
    ["Hijack Lock Duration (s)", "Seconds of sustained RF capture needed to override an enemy drone's control link."],
    _catHij,
    [1.0, 15.0, 3.2, 1],
    1
] call CBA_fnc_addSetting;

[
    "mdu_hijack_requireTerminal",
    "CHECKBOX",
    ["Require UAV Terminal for Non-ESD Hijack", "Require a BLUFOR/OPFOR/IND UAV Terminal to hijack without the Contact Spectrum Device."],
    _catHij,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_hijack_autoConnect",
    "CHECKBOX",
    ["Auto-Connect Terminal After Hijack", "Automatically link the hijacked drone to the player's UAV Terminal if they carry one."],
    _catHij,
    true,
    1
] call CBA_fnc_addSetting;

// ============================================================================
// 6. DRONE AI & AI UAV OPERATOR SETTINGS
// ============================================================================
private _catAI = ["Maxwa's Drone Utilities", "6. Drone AI & UAV Operator"];

[
    "mdu_ai_lodDistance",
    "SLIDER",
    ["Drone AI Active Physics LOD (m)", "Only run high-frequency obstacle/steering AI for drones within this distance of any player (preserves server FPS)."],
    _catAI,
    [250, 1500, 650, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_dropperCooldown",
    "SLIDER",
    ["Grenade Dropper Reload Delay (s)", "Seconds between consecutive grenade drops by a Tura/Dropper drone."],
    _catAI,
    [2, 30, 7, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_scoutAlertRange",
    "SLIDER",
    ["Scout Drone Relay Radius (m)", "Radius within which a Scout drone automatically relays spotted targets to friendly Blitz/Stalker/Dropper drones and LAMBS squads."],
    _catAI,
    [150, 2000, 800, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_scoutArUplink",
    "CHECKBOX",
    ["Friendly Scout Drone: AR Visor Target Uplink", "Friendly Scout drones automatically push spotted hostile units, vehicles, drones, and jammers onto teammates' MDU C-UAS AR Visors within 1500m."],
    _catAI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_lambsIntegration",
    "CHECKBOX",
    ["LAMBS Danger AI Intel Sharing (Zero-Dep)", "When LAMBS Danger is loaded, MDU Scout drones and AI EW Specialists automatically share spotted targets and RF jammer fixes through LAMBS radio networks."],
    _catAI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_lambsArtillery",
    "CHECKBOX",
    ["LAMBS WP Artillery Call-In by Scout / EW AI", "When LAMBS WP is loaded and friendly artillery exists in the mission, Scout drones and AI EW Specialists can request fire on confirmed targets (90s side cooldown)."],
    _catAI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_detectRangeBase",
    "SLIDER",
    ["Drone AI Base Detection Range (m)", "Average target spot range for AI drones (default 350m; combined with variance below for ~280-420m organic variation)."],
    _catAI,
    [150, 800, 350, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_detectVariancePct",
    "SLIDER",
    ["Drone AI Detection Range Variance (%)", "Random per-drone +/- percentage variance on detection range so individual drones spot targets at naturally different distances (default +/-20%)."],
    _catAI,
    [0, 40, 20, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_cramDefaultRange",
    "SLIDER",
    ["C-RAM / Anti-Drone Turret Default Range (m)", "Default engagement range in meters for MDU C-RAM / Anti-Drone Turrets & Vehicles (default 500m; overridable per Eden/Zeus module)."],
    _catAI,
    [200, 2500, 500, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_cramUnlimitedAmmo",
    "CHECKBOX",
    ["C-RAM / Anti-Drone Turret: Unlimited Ammo (Optional)", "When enabled, all MDU C-RAM / Anti-Drone turrets automatically replenish ammunition when low (can also be toggled per module)."],
    _catAI,
    false,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_laserTurretRange",
    "SLIDER",
    ["HEL Laser Turret Default Range (m)", "Default engagement range in meters for automated MDU HEL Anti-Drone Laser Turrets and Vehicles (default 700m; overridable per module)."],
    _catAI,
    [250, 1500, 700, 0],
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_groundReveal",
    "CHECKBOX",
    ["Nearby Ground AI Spot & Engage Drones", "Allows hostile infantry and armed vehicles within realistic close visual/audible range (~140-220m with LOS) to spot active attacking MDU drones and return fire instead of ignoring radarTarget=0 Crocus FPVs."],
    _catAI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_camoNetsBlockDrones",
    "CHECKBOX",
    ["Anti-Drone Net Physics (Camo Nets & Mesh Fences)", "Intact Arma 3 camouflage nets (CamoNet_*) and wire mesh fences physically catch/entangle colliding drones or trigger premature outer detonation that tears the net open; smart FPVs probe for open entrances and torn gaps!"],
    _catAI,
    true,
    1
] call CBA_fnc_addSetting;

[
    "mdu_ai_debugChat",
    "CHECKBOX",
    ["Drone AI Debug Notifications", "Show diagnostic chat messages for MDU Drone AI & UAV Operator state changes (useful while testing in Eden)."],
    _catAI,
    false,
    1
] call CBA_fnc_addSetting;

// Ensure parsed caches exist immediately
if (isNil "mdu_core_extraParsed") then {mdu_core_extraParsed = [];};
if (isNil "mdu_core_blacklistParsed") then {mdu_core_blacklistParsed = [];};
