<div align="center">

# Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

**Modular Electronic Warfare (EW) & Counter-UAS Mod for Arma 3**

[![Audit & Build CI](https://github.com/maxwassing/MaxwasDroneUtilities/actions/workflows/ci.yml/badge.svg)](https://github.com/maxwassing/MaxwasDroneUtilities/actions/workflows/ci.yml)
![Arma 3](https://img.shields.io/badge/Arma%203-2.06%2B-3b5998?style=flat)
![CBA_A3](https://img.shields.io/badge/Requires-CBA__A3-2e7d32?style=flat)
![Footprint](https://img.shields.io/badge/Custom%203D%20Assets-Zero-455a64?style=flat)
![AI-Assisted & MP Audited](.github/assets/ai-assisted-badge.svg)

*Lightweight, asset-free Counter-UAS tools built for Dedicated Servers, Headless Clients, and large-scale clan operations.*

**[Realism & Architecture (REALISM_AND_ARCHITECTURE.md)](REALISM_AND_ARCHITECTURE.md)** · **[Full Reference Manual (MANUAL.md)](MANUAL.md)** · **[Changelog (CHANGELOG.md)](CHANGELOG.md)** · **[Modules & fenAIS](#-eden-3den-zeus--fenais-modules)** · **[MP / HC Locality](#-multiplayer-locality--transparency)** · **[Installation](#-installation)**

</div>

---

## Overview

**Maxwa's Drone Utilities (MDU)** adds realistic, modular Counter-UAS and drone gameplay to Arma 3 **without adding heavy custom 3D `.p3d` models or physics overhauls**. Every component reuses native Arma 3 / Contact models enhanced with lightweight custom MDU `.paa` retextures & tactical inventory icons (`~2.4 MB` total across 8 PBOs, 100% pure-Python build pipeline) and scripts engineered for zero RPT spam, Dedicated Server performance, PvP symmetry, and conflict-free compatibility with modern clan modpacks (**CBA3, ACE3, ArmaFPV Crocus, Western Sahara, Global Mobilization, KVN Fiber-Optic, LAMBS Danger/WP, `@LT_TRE`, JSRS 2025, DUI Squad Radar, and `fenAIS`**).

---

## Modular Addon Architecture

Drop optional `.pbo` files cleanly if a community only wants specific subsystems (e.g., Detector-only):

| Addon PBO | Required | Role |
|---|---|---|
| `mdu_core.pbo` | **Yes** | RF/UGV/Fiber-Optic classification, CBA Addon Options, AI fuel keeper (`mdu_core_keepAiFueled`), and strict `CfgRemoteExec` helpers. |
| `mdu_detector.pbo` | **Yes** | **RD-1 Drone Detector** (`300 m` solo *Tsukorok* proximity detector + 1/2/3+ Squad Triangulation + `1000 m` Sensor Array on a fixed-size HUD draggable in Arma Layout Editor, 3-level 3D beeps, on-demand 16:9 PiP `CAM`), **MDU Sensor / Data-Relay Backpacks** (`MDU_Sensor_Bag_*`), **MDU C-UAS AR Visor** (`MDU_Goggles_AR` / `_Blk`), and **Static FOB Drone Alarm / Siren**. |
| `mdu_jammer.pbo` | Optional | Dedicated **`MDU EW Spectrum Gun`** (`MDU_EW_Gun` with interactive 3D LCD + 4 modular antennas incl. 450 nm Optical Laser Dazzler), **`MDU Drone Command Terminal`** (`MDU_UavTerminal_B/O/I` — drop-in UAV Terminal with `1500 m` / `6 km SATCOM` Swarm Escort/Strike/Intercept orders), 4 **RF Jammer Backpacks** (`50 / 100 / 200 m`, `SMART` auto-reactive mode & `@LT_TRE` radio distortion), **`MDU C-UAS Interceptor Launcher`** (`30–1000 m`, custom CLU-2 optics), **Disposable Net Tube**, **40 mm Drone40 & 2000 m Pike SAL**, **pure-config Anti-Drone Rifle, 12GA Flak & `FRAG-12` HEDP Magazines**, docked EW HUD, and **`MDU All-in-One EW Crate`**. |
| `mdu_hijack.pbo` | Optional | MP/HC-safe enemy RF drone & UGV capture — kills enemy AI, swaps crew side cleanly via native `createVehicleCrew + joinSilent` (preserving Fixed-Wing cruise speed & Heavy Heli flight controllers!), and auto-links your UAV Terminal for manual flight or immediate autonomous swarm re-tasking. |
| `mdu_ai.pbo` | Optional | **11 Platform-Aware Smart Swarm Drone AI playstyles** (`FIXED_WING` UCAV CAS/CAP/JTAC for MQ-9/Harpy/Sentinel/Greyhawk/Pchela, `HEAVY_HELI` gunship/JTAC for MQ-12 Falcon & AH-6X, `DROPPER` with physical onboard pylon bomb release on WS Tura + Heavy 14 kg `MDU_BUNKER_14KG` *Baba Yaga* & Building-Hunter roof bombing, `AMBUSH` silent roadside sleeper FPVs, `RELAY` high-altitude swarm coordinator, `BLITZ`, `STALKER`, `SKIRMISH` crossfire gun-drones, `INTERCEPTOR`, `SCOUT` with Friendly AR Visor Uplink & **LAMBS Danger/WP** integration, water-safe `UGV_HUNTER` for Stomper/ED-1D/ED-1E/Seafox USV), **AI EW Specialist (Counter-EW)**, **C-RAM / Anti-Drone Turret AI**, **HEL Laser Turret AI**, AI UAV Operator, and **Swarm / Safe Training Spawner**. |
| `mdu_modules.pbo` | Optional | **12 Eden 3DEN & Zeus Modules** (incl. Automated 450 nm HEL Anti-Drone Laser Turret & Anti-Drone Net Barrier) with native **`fenAIS`** (`fenAIS_moduleCreateLocation` & `fenAIS_moduleGroup`) integration. |
| `mdu_compat_gm.pbo` / `mdu_compat_ws.pbo` | Auto | Auto-skipping (`skipWhenMissingDependencies = 1`) visual compat patches that apply authentic **GM MZF512** 7-shell icons/models and **WS AA-40** drum icons whenever GM or Western Sahara are loaded (0 dependencies when absent). |

---

## Key Capabilities

### 1. Detection, Squad Triangulation & Early Warning
* **RD-1 Drone Detector (`MDU_DroneDetector`):** Fixed 312 px HUD (never jumps or resizes; draggable via **Arma Layout Editor** `Esc → Options → Layout`) with **Full / Half / Off** 3D teammate-audible beeps, live `256×256` PiP `CAM`, and unmistakable visual tier modes:
  * **Solo (`SIGNAL METER | 300m`):** Digital 12-segment *Tsukorok* RF Signal-Strength Meter (green/amber/red bars, active frequency bands, rough proximity & live PiP `CAM`, zero fake compass radar — lights up a vivid alliance `LOCK:` bar when any drone is LPDA-scanned).
  * **Squad Triangulation (`SECTOR | 350m` / `TRI-3 | 450m`):** 2 spaced RD-1 operators (`12–180 m` apart) switch the display into **45° directional sectors**; 3+ spaced operators unlock the **pinpoint 2D compass radar**.
  * **MDU Sensor / Data-Relay Backpack (`MDU_Sensor_Bag_*`, `DF RADAR | 1000m`, compact ~4.5 kg pouch):** Wearing or standing within `100 m` of a friendly Sensor Backpack transforms the RD-1 into the full **`1000 m` pinpoint DF compass radar**, halves LPDA scan time (`2.2 s → 1.0 s`), boosts shared AR tags to **`5 min / 1500 m`**, and enables **enemy helicopter/aircraft/vehicle tagging**.
* **MDU C-UAS AR Visor (`MDU_Goggles_AR` / `_Blk`):** Pure tactical datalink display (zero free OPFOR/BLUFOR IFF wallhack) — projects crisp 3D IFF diamonds onto **LPDA-tagged drones** (yours or shared by teammates) plus subtle `<` / `>` screen-edge chevrons for off-screen tagged targets, enables fast `0.25 s` hip-fire pre-lock on `MDU_Launcher_CUAS`, and when paired with a **Sensor Backpack** or **EW Gun LPDA Scanner** (`mdu_detector_arRfOverlay = true`), displays **realistic uncertain cyan RF probability halos** (`RF ~433MHz | ~225m (84%)`) and **pulsing magenta enemy Jammer ESM waves** (`EW JAM ~2.4GHz`).
* **Static FOB Drone Alarm / Siren (`MDU_Module_DroneAlarm`):** Sync to any loudspeaker (`Land_Loudspeakers_F`), antenna tower, or vehicle. Detects airborne RF drones within **`500 m`** (default) and sounds a 3D FOB/C-RAM klaxon (balanced **`300 m`** audible carry with natural rolloff) with a JIP-safe flashing red warning strobe, shutting down permanently if destroyed.

### 2. Electronic Warfare (`MDU EW Spectrum Gun`, Shared MDU AR Visor, SMART Jammer & `@LT_TRE`)
* **Dedicated `MDU_EW_Gun` with Interactive 3D Pistol LCD:** Leaves vanilla Contact DLC `hgun_esd_01_F` untouched (`weaponInfoType = "RscWeaponEmpty"` keeps Contact's heavy floating overlay permanently off, even under `-mod=contact`). Drives every element on the pistol's built-in 3D LCD directly in hipfire & clean ADS: **live idle RF frequency sweep**, brief `1.15 s` range/reload flashes (`PageUp/Dn` & `R`), **6-bar directional DF signal sweep**, **dual-mode green bar** (live Gun Battery `%` idle with `< 20%` low-bat blink → live Lock Progress `%` while firing), **glowing wireless TX icon**, **`ECO / STD / BOOST` bandwidth label**, **3 live sliding target blips** on the top compass strip, and clean **power-off at `0%` battery**. Swap carried antennas via scroll wheel (`GestureChangeAntenna`), scale range & power via `Page Up` / `Page Down` (`ECO 0.5×` / `STD 1.0×` / `BOOST 1.5×`), and reload with `R` (`< 50%` charge) using `MDU_Battery` or `ACE_UAVBattery`.
  * **LPDA Scanner Antenna (`800 / 1600 / 2400 m`, flat triangle `muzzle_antenna_01_f`) + Shared `MDU C-UAS AR Visor` (`MDU_Goggles_AR` / `_Blk`):** Passively sweeps raw RF frequencies & bearings (`0%` battery). **Hold `LMB` (`2.2 s` solo / `1.0 s` with Sensor Bag)** to decode & tag (`~4%` battery on `STD`) — revealing color-coded **Alliance + Exact Model, Distance, Altitude & Speed**, upgrading **RD-1 Radar**, and **sharing the 3D AR target diamond with teammates wearing MDU AR Visors within `500 m` (`1500 m` & `5 min` with Sensor Bag)** (zero map markers by default). Continue holding `LMB` for live PiP `CAM`.
  * **EMP Jammer Antenna (`200 / 400 / 600 m`, cylindrical rod `muzzle_antenna_03_f`):** 10° half-angle directional EMP cone (`~20%` battery per jammed drone on `STD` ≈ ~5 jams, ~3–4 on `BOOST 1.5×`). Jammed drones lose power and fall naturally (admins choose in CBA between **Natural Impact** or **Safe Disarm**).
  * **Hijack Antenna (`200 / 400 / 600 m`, multi-element `muzzle_antenna_02_f`):** High-power command-link takeover (`~33%` battery per hijacked drone on `STD` ≈ ~3 hijacks, ~2 on `BOOST 1.5×`) that captures enemy RF drones/UGVs to your side and auto-links your UAV Terminal.
  * **Optical Laser Dazzler (`150 / 300 / 450 m`, `MDU_Antenna_Dazzler` — 450 nm Blue-Violet Anti-Fiber-Optic & `100 m` Infantry Glare!):** Zero RF scanning / zero free detection (strictly visual LOS, LCD `450.0` default or `532.0` via CBA `mdu_jammer_dazzlerColor`), projecting a tight `3.0°` electric **450 nm blue-violet** (optional 532 nm *Glare MOUT* green) optical light-field (`drawLaser` + blazing IR in NVGs) that blinds AI drones for `6.5 s`, floods PvP UAV pilot cameras, and **blinds/suppresses hostile infantry within `100 m`** (`mdu_jammer_dazzlerBlindInfantry = true`, extra bright under NVGs!) — works on **RF AND Fiber-Optic drones**! Optional close-range (`≤ 180 m`, `3.5 s`) sensor burnout (`mdu_jammer_dazzlerCanKill`).
* **Automated Vehicle / Static HEL Anti-Drone Laser Turret (`MDU_Module_LaserTurret`, Module #11):** Sync to any AA turret, vehicle, tripod, or `fenAIS_moduleGroup`. Silently tracks & thermally burns through micro-UAVs and **RF-immune Fiber-Optic drones** (`700 m` default, `0` ammo, blazing IR + razor-sharp **450 nm blue-violet** thermal beam + ionization sparks/smoke) with realistic fog/rain attenuation, smoke blocking, `+4°` safe floor, and capacitor heat cooldown!
* **RF Jammer Backpacks (`LOW 50 m / ~6 min` · `MED 100 m / ~3 min` · `HIGH Overdrive 200 m / ~1 min`) + `SMART` Reactive Mode & `@LT_TRE`:** When carrying an RD-1 Detector, `Right Ctrl + J` cycles **`OFF → SMART (Auto-Reactive, 0.10× standby drain / ~30 min, silent until RD-1 spots a hostile drone within range+20m) → ON (Manual) → OFF`**. Active Jammer Backpacks & EW Gun EMP beams also natively distort nearby **`@LT_TRE` / ACRE2 radio voices ONLY during speech** (0% constant static, 0 hard dependencies, CBA toggleable) and induce `RF NOISE!` jitter on nearby RD-1 radars when running Overdrive (`≤ 45 m`).

### 3. Hard-Kill Counter-UAS Infantry Weapons (`mdu_jammer.pbo`)
* **MDU C-UAS Interceptor Launcher (`MDU_Launcher_CUAS` + Custom `RscOptics_MDU_CUAS` CLU Scope + 3 Specialized Optical Canisters):** Reuses Arma's compact Titan Compact 3D model (0 custom `.p3d` assets) paired with a bespoke **MDU C-UAS CLU-2** optical viewfinder (`2.5× / 5.0× / 9.4×`, `DAY / NVG / TI-WHOT / TI-BHOT`) that replaces vanilla Titan's `TOP / DIR / WFOV / MISSILE` clutter with a true-circle `6.5°` seeker gate, live CLU battery `%`, canister status, lock progress bar, and target range/altitude/speed (zero overlap with DUI Compass/Radar). Powered by an **`MDU_Battery` / `ACE_UAVBattery`** (load via **`Right Ctrl + T`** or Scroll/ACE; default **5 guided shots per battery**, dumbfire costs `0%` and flies **100% straight ahead**!).
  * **Standard Optical CLU (`GUNNER`):** Draws the 3D tracking/lock box strictly inside the optical sight (`1.35 s` lock) against **any airborne drone** — including cold `irTarget=0` Crocus FPVs, Tura, AP-5, Darter, Falcon, and **Fiber-Optic drones**.
  * **AR Visor Hip-Fire Pre-Lock (`mdu_jammer_cuasArPreLock = true`):** Wearing an **MDU AR Visor** with loaded CLU battery lets you rapidly pre-lock (`0.25 s`, `12°` cone) and **hip-fire** onto any Scanner-tagged drone (yours or shared by a teammate!).
  * **Realistic Kinematics:** Guided launches perform a `+8.5°` soft-launch pop-up, physical **G-limited turn rates (`95–115°/s`)**, **±70° forward seeker cone**, and **`0.65 s` optical LOS loss**.
  * **3 Canisters:** `MDU_Mag_CUAS_Micro` (`5.5 m` flak, `mass 28`), `MDU_Mag_CUAS_EMP` (**`100 m`** wide-area anti-swarm non-lethal RF EMP, `mass 50`, CBA `30–250 m`), and `MDU_Mag_CUAS_Swarm` (**`18 m`** triple-burst flak cloud incl. Fiber-Optic, `mass 45`).
* **Pure-Config Anti-Drone Full Red-Tracer Buckshot & 12GA Airburst Flak Ammunition (0 scripts, 0 weapon overrides!):** Works automatically on Vanilla, GM, WS, CUP, NiArms, JCA, and NAF rifles & shotguns (C7/C8/HK416/AKM/AK-74/MX/MZF512/AA-40/Kozlice) via native `CfgMagazineWells` & C++ `submunitionAmmo`:
  * **Rifle Full Red-Tracer Buckshot & 50/50 Hybrid Mix (all 4 calibers — 7.62 / 5.45 / 5.56 / 6.5):** `tracersEvery = 1` with 6 bright red-tracer tungsten micro-pellets per shot (clearly visible against daylight sky; lethal vs FPVs to ~65 m, weak vs armor at 150 m+): `MDU_30Rnd_*_CUAS_Shot` & `MDU_30Rnd_*_CUAS_Mix`.
  * **12-Gauge MZF512 & AA-40 Anti-Drone Suite (5 specialized red-tracer variants!):** Tight `1.15°` full-choke 12-pellet **Tungsten Buckshot** (`0–85 m`), **Airburst Flak 55 m** (14 flak pellets, `50–110 m`), **Long-Range Airburst Flak 100 m** (16 flak pellets, `95–165 m`), **Heavy Anti-Drone Tracer Slug** (`0–250 m`), and optional realistic **`FRAG-12` HEDP Anti-UGV Slug** (`0–220 m` — disables UGVs/light vehicles, damages APC tires/optics, ineffective vs tank hulls).
* **Disposable Anti-Drone Net Launcher Tube (`MDU_NetLauncher_Tube`, 35 m — Anti-Fiber-Optic Last Resort!):** *Ptashka / Osa / Setkomet*-style twist-to-fire throwable tube (`100×` in `MDU_Box_EW`; works natively with vanilla `Ctrl+G`/`G` AND **ACE Advanced Throwing `Shift+G`**). Fires a punchy 12GA-blank pyro-mortar boom + billowing `3–4 m` smoke cloud, brief tactile recoil (`0` HP damage), and an MP-synced expanding **`3.5 m` weighted 3D Kevlar net** out to `35 m` (`mdu_jammer_netRange`) that physically wraps around & drops diving micro-UAVs — **including RF-immune Fiber-Optic FPVs**!
* **40mm UGL Tube-Launched `Drone40` Suite & `40mm Pike SAL` Laser-Guided Mini-Missile (`2000 m`, zero weapon overrides!):** Works natively in every 40mm underbarrel & rotary GL (`UGL_40x36`, `CBA_40mm_M203`, `EGLM`, `M32`, `C7/C8 GL`):
  * **`MDU_1Rnd_40mm_Drone40_Recon / _HE / _Jammer`:** Unfolds mid-air at flight apex into a Recon/Laser UAV (auto-linked to UAV Terminal + AR Visor + optional **2-man Launch-Tube Camera**!), a loitering HE strike drone, or a `65 m` airborne RF jammer (`~95 s`).
  * **`MDU_1Rnd_40mm_Pike_SAL`:** 2-stage soft-launch 40mm Semi-Active Laser mini-missile that ignites `~14 m` clear of the barrel and steers onto any friendly laser spot (handheld, SOFLAM, or Drone40 Recon laser!) up to **`2000 m`**.

### 4. Friendly Drone Swarms (`MDU Drone Command Terminal`), PvP EW & Smart AI
* **`MDU Drone Command Terminal` (`MDU_UavTerminal_B/O/I`) + Integrated Terminal Button + Clickable Individual Roster (`Right Ctrl + O`):** Full drop-in replacement for Arma's vanilla UAV Terminal (injects 1-click **`MDU SWARM COMMAND`** & **`DRONE40 CAM`** buttons directly inside Arma's UAV Terminal!) with an interactive tactical command dialog (`Right Ctrl + O`, ACE `Equipment → MDU Drone Command`, or Scroll) featuring **clickable individual drone selection**, pagination, and 1-click **`LINK DRONE / OPEN CAM`**:
* **Anti-Drone Net Physics (`CamoNet_*` + `Land_Net_Fence_*`), Smart Torn-Net Gap Navigation & Module #12 (`MDU_Module_DroneNet`):** Intact Arma 3 camo nets and wire mesh fences physically entangle diving FPVs (`~66%`) OR trigger premature outer standoff detonations (`~34%` / heavy `AT`) that **tear the net panel open**! Smart FPVs detect intact nets, probe 8 bearings for open entrances or torn net gaps, drop low (`~1.9 m` AGL), and thread straight through the breach (`mdu_ai_camoNetsBlockDrones = true`).
  * **5 Live Target-Filter Checkmarks (`mdu_ai_targetMask`):** Toggle **`[X] INFANTRY`**, **`[X] LIGHT VEH`**, **`[ ] HEAVY ARMOR`**, **`[X] HELIS / AIR`**, and **`[X] DRONES`** live per drone or across your whole swarm!
  * **`HARD STRIKE (MAP)` & `STRIKE SCOUT CAM`:** `HARD STRIKE` flies straight to the clicked map coordinate FIRST, sweeps for matching target classes, and **hovers tightly on station if empty** (never drifting home). **`STRIKE SCOUT CAM`** captures your Scout UAV's crosshair world position (`lineIntersectsSurfaces`) and sends your swarm straight there as a Hard Strike while keeping your piloted Scout UAV safely overhead!
  * **`ESCORT ME` · `AIR-DEFENSE CAP` · `INTERCEPT LPDA` · `GUARD HERE` · `HOLD / FREE FIRE` · `MANUAL CONTROL`:** Full autonomous escort (Friendly **Scout** pushes spotted hostiles straight onto your **MDU AR Visor** within `1500 m`!) and instant manual takeover.
* **Full PvP Readiness & Live UAV Jamming Disruption:** All scanning, jamming, hijacking, shared AR datalinks, and terminal orders are 100% side-symmetrical (`BLUFOR / OPFOR / Independent`). When a human PvP UAV pilot is targeted by an enemy EMP Gun, Jammer Bubble, or Hijack Gun, their viewport displays **progressive analog RF static & scanlines (`25%–99%`)**, followed at `100%` by an immediate **hard camera eject** (`objNull remoteControl`, `switchCamera "INTERNAL"`, terminal disconnect) and a `1.35 s` **`NO SIGNAL — RF LINK SEVERED`** static flash. Actively firing EMP/Hijack guns also emit a transition-synced RF beacon detectable by enemy ESM!
* **Custom 3D Retextures & Tactical Inventory Icons (`0` Custom `.p3d` Models):** Matte graphite **`MDU_Launcher_CUAS`** with yellow/black C-UAS hazard bands, **yellow EW-banded** Jammer Backpacks vs **cyan DF-banded** Sensor Backpacks (all 4 camos), **yellow-taped** anti-drone rifle magazines with color-coded tracer dots/stripes, color-coded 12GA Tungsten/Flak/Slug/`FRAG-12` icons, and custom `MDU_EW_Gun` & `MDU_UavTerminal` icons for instant arsenal/crate identification.
* **Two-Way Jammer ESM (`Home-on-Jam`) & `MDU: AI EW Specialist`:**
  * Active broadband jammers act as loud RF beacons detectable at **`2.5×` (`LOW/MED`) to `3.25×` (`HIGH Overdrive`, `650 m`)** their jam radius on enemy **RD-1 Detectors** (magenta `warning` icon on TRI/DF radar), **LPDA Scanners** (`EW JAMMER`, AR-taggable!), and **`MDU: AI EW Specialist`** units.
  * Enemy **AI EW Specialists** passively direction-find players running Overdrive/MED jammers continuously, sharing fixes via **LAMBS Danger** (`lambs_main_fnc_doShareInformation`, zero hard dependency!) to nearby AI squads, relaying Home-on-Jam fixes to enemy UAV Operators/drones, and requesting **LAMBS WP counter-EW artillery** after 12+ seconds of continuous transmission (rewarding `SMART` burst jamming!).
* **Smart Anti-Chain-Reaction Swarm AI:** Explosive FPV drones (`BLITZ`/`STALKER`) enforce **`34 m` 3D Boids separation** + staggered target dive timers so one shotgun/flak kill never chain-detonates a swarm, while multiple `SKIRMISH` gun-drones coordinate offset azimuths for crossfire!
* **C-RAM / Anti-Drone Turret AI (`MDU_Module_CRAM`):** Upgrades **Praetorian 1C (`B_AAA_System_01_F`)** — which lacks a `VisualSensor` in vanilla Arma and ignores `radarTarget=0` Crocus FPVs — and any synced AA turret/vehicle (Cheetah, Tigris, ZU-23, HMG) to track micro-UAVs at configurable range (**`500 m` default**, 50% optical range on Fiber-Optic), enforce a **safe minimum firing elevation (`+5°`)**, consume real onboard ammo (with optional **Unlimited Ammo** per module or via CBA), sound an incoming klaxon, and fire 3D-lead bursts with optional **proximity airburst flak**.
* **11 Platform-Aware Autonomous Drone AI Styles:**
  * `FIXED_WING` — Dedicated fixed-wing UCAV AI (**MQ-9 Reaper, QAV-80 Harpy, XQ-47B Sentinel, Greyhawk, Pchela-1T**): 100% native plane aerodynamics (zero stall on swarm orders!), smart `AA` / `ATGM` / `BOMB` / `GUN` ordnance selection against air, armor & naval ships, live moving-target **JTAC `LaserTarget`** painting (feeds friendly 40 mm Pike SAL!), `3500 m` AR Visor uplink, `6 km` SATCOM Swarm Command reach, and automatic Winchester → high-alt Recon/JTAC transition.
  * `HEAVY_HELI` — Dedicated unmanned heavy helicopter AI (**MQ-12 Falcon, CUP AH-6X**): 100% native helicopter flight physics with **70 mm DAR rocket attack runs** vs infantry, **Scalpel ATGMs** vs armor, live moving-target JTAC laser designation, and Winchester → high-alt Scout/JTAC climb.
  * `DROPPER` — Physically activates & expends real onboard pylon bombs on Western Sahara **Tura** (`Bomb_40mm_HE_lxWS`, `4 → 0` → switches to `SCOUT`), includes **Building-Hunter roof bombing** against sheltered squads, and supports the **Heavy 14 kg "Baba Yaga" Bunker-Buster** (`MDU_BUNKER_14KG`) slung demolition payload that collapses houses & bunkers on impact!
  * `AMBUSH` — Silent roadside *Zhduchki* sleeper/mine FPV: sits parked on the ground with rotors OFF (**0 noise & 0 RF signature**), leaps `+12 m` vertically when enemies enter its ambush zone (`65–260 m`), and immediately launches a `BLITZ` dive!
  * `RELAY` — High-altitude (`145–190 m` AGL, tagged `RELAY` on LPDA) swarm coordinator that gives linked RF drones & UAV Operators within `1200 m` **`1.45×` spotting range**, round-robin multi-target distribution, and tighter strike/drop accuracy until shot down or jammed!
  * `BLITZ` — Aggressive direct intercept, overshoot recovery, and **building breach strikes** (if targets hide inside a building, slams into the exterior wall/roof and detonates — progressively collapsing buildings with `Crocus AT`!).
  * `STALKER` — Menacing low-altitude rotor-physics orbit with peek-hovers, sweeping fly-by feints, and **32–58 s patient cover loitering** outside buildings & forests waiting for exposure. Both styles use **5-ray 3D obstacle slalom** and **34 m Boids anti-chain-reaction swarm separation + target deconfliction**.
  * `SKIRMISH` — Armed gun-drone standoff bursts (armed AP-5 Bustard).
  * `INTERCEPTOR` — High-altitude (`85–130 m`) 3D-lead anti-drone & anti-helicopter hunter.
  * `SCOUT` — High-altitude spotter relaying enemy coordinates to nearby AI drones & UAV Operators across Server/HC.
  * `UGV_HUNTER` — Ground & naval AI for armed/unarmed UGVs (**Stomper RCWS** dual `HMG_127`/`GMG_40mm` switching, **ED-1D/ED-1E** tool-safe recon/escort, water-safe **`CUP_B_Seafox_USV_USMC`** naval patrol).

---

## Quick Controls Reference

*(All keybinds are customizable via **CBA Controls → Maxwa's Drone Utilities**. Right Ctrl protection prevents conflicts with Left Ctrl stance adjust.)*

| Keybind | Action |
|---|---|
| `Right Ctrl + D` | Open / Close RD-1 Radar HUD |
| `Right Ctrl + I` | Interactive Mouse Cursor on HUD |
| `Right Ctrl + B` | Cycle Detector 3D Audio (`FULL 100%` / `HALF 50%` / `OFF`) |
| `Right Ctrl + A` / `S` / `C` | Detector Power / Range Ring / PiP Live Camera (`CAM`) |
| `Right Ctrl + J` / `U` / `R` | Jammer Backpack Power / Power Mode (`LOW/MED/HIGH`) / Reload (`< 50%`) |
| `Right Ctrl + T` | Load C-UAS Launcher CLU Battery (`MDU_Battery` / `ACE_UAVBattery`) |
| `Right Ctrl + O` | MDU Drone Command Terminal: Open Clickable Swarm Command Panel *(5 Target-Filter Checkmarks, Hard Strike, Scout Camera Strike, Escort, Air-Def CAP)* |
| `LMB` *(holding EW Gun)* | Scanner: Lock PiP `CAM` · EMP: Jam Drone · Hijack: Capture Drone |
| `Page Up` / `Page Down` *(EW Gun)* | Scale EW Gun Range & Drain (`ECO` / `STD` / `BOOST`) |
| `R` *(holding EW Gun)* | Reload EW Gun Battery (`< 50%`) |
| Scroll Wheel *(holding EW Gun)* | Swap MDU Antenna |

> See **[MANUAL.md](MANUAL.md)** for the full CBA Addon Options reference, exact battery drain table, crate classnames, and mission-making guide.

---

## Eden 3DEN, Zeus & `fenAIS` Modules

All **12 modules** appear under **Systems (F5) → Modules → Maxwa's Drone Utilities** and in **Zeus**:

| Module | Purpose | `fenAIS` Native |
|---|---|---|
| `MDU: Give EW / Detector Gear` | Supply units, vehicles, or crates with RD-1, EW Gun, all 4 antennas (incl. 450 nm Dazzler) & Jammer Backpack | — |
| `MDU: Set Fiber-Optic (RF Immune)` | Make synced drones immune to RF radar, jamming, and hijacking | `fenAIS_moduleGroup` |
| `MDU: Configure Custom RF Drone` | Register any custom vehicle as an MDU RF drone with custom category/frequency | `fenAIS_moduleGroup` |
| `MDU: Vehicle / Static RF Jammer` | Turn any vehicle, tower, or position into an active RF jamming bubble | `fenAIS_moduleGroup` |
| `MDU: Static Drone Alarm / Siren` | Turn any loudspeaker, antenna tower, or vehicle into a FOB early warning alarm (`500 m` detect / `300 m` carry) | `fenAIS_moduleGroup` |
| `MDU: Assign Drone AI` | Assign any of the 11 platform-aware AI playstyles (`FIXED_WING`, `HEAVY_HELI`, `DROPPER` + 14 kg `MDU_BUNKER_14KG`, `AMBUSH`, `RELAY`, `BLITZ`, `STALKER`, `SKIRMISH`, `INTERCEPTOR`, `SCOUT`, `UGV_HUNTER`) | `fenAIS_moduleGroup` |
| `MDU: AI UAV Operator` | Turn AI soldiers into cover-hugging drone operators who launch waves until killed or ACE unconscious | `fenAIS_moduleGroup` |
| `MDU: AI EW Specialist (Counter-EW)` | Passively direction-finds active hostile jammers/drones & relays fixes via **LAMBS Danger/WP** and Home-on-Jam drones until killed | `fenAIS_moduleGroup` |
| `MDU: C-RAM / Anti-Drone Turret AI` | Upgrade Praetorian 1C or any AA turret/vehicle with micro-UAV tracking (`500 m` default) & airburst flak | `fenAIS_moduleGroup` |
| `MDU: Automated HEL Anti-Drone Laser Turret` | Silent, ammo-free 450 nm optical laser defense (`700 m` default, beats Fiber-Optic!) with NVG IR + blue-violet beam, rain/smoke attenuation & capacitor heat cooldown | `fenAIS_moduleGroup` |
| `MDU: Anti-Drone Net Barrier` | Mark custom props as physical anti-drone nets or pre-tear specific panels as tactical breach gaps for smart FPVs | — |
| `MDU: Drone Swarm / Training Spawner` | Launch inbound combat swarms (`≥ 1150 m` outside radar) or safe auto-respawning training drones | `fenAIS_moduleCreateLocation` |

---

## Multiplayer Locality & Transparency

> **AI-Assisted Development:** This project is built with AI assistance and explicitly audited and tested against real Arma 3 Dedicated Server & Headless Client constraints.

* **Strict `CfgRemoteExec` Whitelisting:** Every `remoteExecCall` targets an explicitly registered `MDU_fnc_*` function in `CfgRemoteExec` without overriding global server `mode` or `jip` policies (safe on strict `mode = 1` clan servers). Zero raw engine commands are ever remote-executed.
* **Headless Client (`HC`) Offloading:** Drone AI (`MDU_fnc_startDroneAI`, incl. `FIXED_WING` & `HEAVY_HELI`), UAV Operators (`MDU_fnc_startUAVOperator`), HEL Laser Turrets (`MDU_fnc_startLaserTurret`), and C-RAM Turret AI (`MDU_fnc_startCramAI`) execute strictly on the machine where the unit is **local** — offloading AI CPU automatically onto Headless Clients and cleanly handing off loops on Zeus/HC ownership transfers.
* **Async Ownership Safety:** Server-side hijacking pulls remote HC crew groups to the server (`setGroupOwner 2`), waits for crew removal (`crew == []`), async `setOwner 2` locality transfer, and a safe `0.15 s` C++ crew-slot delay (`CBA_fnc_waitUntilAndExecute`) before inserting native UAV crew (`createVehicleCrew + joinSilent`, preserving Heavy Heli flight controllers & Fixed-Wing cruise speed!) and running `AL` restoration commands; jammed crash-tumbles seamlessly hand off if UAV ownership bounces back after operator disconnect.
* **Zero Multi-Client Sound Stacking:** Server-side FOB alarms play `playSound3D` (`EG`) once from the server; client flashing lights and scanner map dots run locally (`createVehicleLocal` / `createMarkerLocal`) and are 100% JIP-safe.
* **Automated Live Multi-Machine Verification:** Verified with a 7-stage static/locality audit (`tests/audit_mod.py` — `142` CfgFunctions, `94` `remoteExecCall` vs `30` `CfgRemoteExec`), a real headless `arma3server_x64.exe` **32-test VR smoke suite** (`tests/smoke_test_server.py`), live 23-mod LowTac Showcase Endurance + 100-Drone Soak (`tests/live_showcase_endurance.py`), Stratis Ocean/Coastal torture testing, and a **[Shakedown](https://github.com/casvanluijtelaar/shakedown)** live multi-machine test suite (`tests/shakedown/`, **`MDU-01`–`MDU-13`**) covering Singleplayer, Dedicated Server + 2 Game Clients + Headless Client (`hc1`) + Late JIP (`p3`) with ACE3, Western Sahara, Global Mobilization, Expeditionary Forces, CUP, Crocus FPV, LAMBS Danger, `@LT_TRE`, and the full 23-mod Lowlands Tactical clan modpack — verified **0 MDU script errors across all 5 machines**.

---

## Installation

### Players & Clan Servers (Arma3Sync / Arma 3 Launcher)
**No Python or external tools are required.** All 22 synthesized `.wav` audio files, 44 custom `.paa` retextures & icons, configs, UI layouts, and scripts are packed & signed (`mdu_v1.bikey`, `verifySignatures = 2` ready) into the 8 `.pbo` archives (~2.6 MB total, including 2 auto-skipping GM/WS compat PBOs).

1. Download or build `@MaxwasDroneUtilities` containing `addons/*.pbo`, `addons/*.bisign`, `keys/mdu_v1.bikey`, and `mod.cpp`.
2. Load `@MaxwasDroneUtilities` together with `@CBA_A3` (both server & clients).

### Building & Verifying from Source (Developers)
```powershell
# Synthesize all 22 .wav audio assets & 44 .paa textures/icons, validate configs/SQF, pack & sign all 8 .pbo archives
python build.py

# 7-stage static SQF, CfgFunctions, XML-safety, WAV, PAA, fenAIS, PBO SHA-256 & MP/HC Locality audit
python tests/audit_mod.py

# Real headless Arma 3 Dedicated Server 32-test VR smoke test (requires local Arma 3 + CBA_A3)
python tests/smoke_test_server.py

# Live Multi-Machine Shakedown Tests (Singleplayer, Dedicated + 2 Clients + HC + JIP, ACE3/WS/Crocus/23-Mod LowTac)
# Create a local shakedown.local.toml (gitignored) with your Arma 3 & mod paths, then:
shakedown run --setup sp
shakedown run --setup dedicated
shakedown run --setup dedicated-ws
shakedown run --setup lowtac-2p
```

---

## Roadmap

* **Mobile Counter-UAS Radar / EMP Vehicle:** Dedicated vehicle/radar system capable of passive wide-area drone tracking and firing a directional or 360° **EMP shockwave blast** (with cooldown and 3D audio) against incoming swarms.
* **Visible Fiber-Optic Spool Trails:** Optional lightweight visual ground-glint cues for fiber-optic FPVs.
