# Maxwa's Drone Utilities (`MDU`) — Complete Manual, Controls & CBA Reference

> **For Players & Arma3Sync:** No Python required. All 19 sounds, UI layouts, items, and scripts are packed inside the 8 `.pbo` files in `addons\` (6 core/modular + 2 auto-skipping GM/WS visual compat patches, ~1.15 MB total). Simply load `@MaxwasDroneUtilities` alongside `@CBA_A3`.

---

## 1. Controls Overview

All keybinds can be customized via **Esc → Options → Controls → Configure Addons → Maxwa's Drone Utilities**.  
> **Right-Ctrl Guard:** By default, `Left Ctrl` is ignored on MDU Ctrl keybinds so Arma's stance adjust (`Left Ctrl + W/A/S/D`) is never interrupted.

### Drone Detector (RD-1)
| Keybind | Action |
|---|---|
| **`Right Ctrl + D`** | Show / hide compact MW2-style semicircle Radar HUD *(3D beeps continue while closed)* |
| **`Right Ctrl + S`** | Open / close clickable interactive panel (`RNG`, `MOD`, `SND`, `PWR`, `CAM`) |
| **`Right Ctrl + B`** | Cycle 3D audio beep level: **`FULL (100%)`** → **`HALF (50%, radio-friendly)`** → **`OFF (0%)`** |
| **`Right Ctrl + A`** | Toggle live 16:9 analog PiP Camera Intercept (`CAM`) — works standalone without any gun antenna |
| **`Right Ctrl + Q`** | Previous camera channel (`< CH`), or decrease radar range when `CAM` is closed |
| **`Right Ctrl + E`** | Next camera channel (`CH >`), or increase radar range when `CAM` is closed |

### Jammer Backpack, MDU EW Spectrum Gun & Hijacking
| Keybind / Action | Function |
|---|---|
| **`Right Ctrl + J`** | Toggle **RF Jammer Backpack** ON / OFF *(amber status strip docks directly under radar)* |
| **`Right Ctrl + U`** | Cycle Jammer Backpack power: **`LOW (50m, ~6 min)`** → **`MED (100m, ~3 min)`** → **`HIGH / OVERDRIVE (200m, ~1 min)`** |
| **`Right Ctrl + R`** | Reload **C-UAS Launcher CLU** battery (when holding launcher) OR **Jammer Backpack** battery *(allowed below 50% threshold)* |
| **Standard `R`** *(holding MDU EW Gun)* | Reload **MDU EW Spectrum Gun** battery *(allowed below 50%; never interferes with rifles)* |
| **`Page Up` / `Page Down`** *(standard weapon zeroing keys, holding MDU EW Gun)* | Adjust MDU EW Gun range & power: **`ECO` (50% range, 0.5× drain)** → **`STD` (100%, 1.0×)** → **`BOOST` (150%, 2.25×)** |
| **Scroll Wheel (`MDU Gun \| Swap Antenna`)** | Cycle carried MDU antennas with native hand animation (`GestureChangeAntenna`) & 3D swap audio |
| **Scroll Wheel (`MDU EW \| Jam Mode`)** | Switch live between **`FALL`** *(dead silent crash)* and **`BOOM`** *(mid-air explosion)* — applies to both Jammer Backpack and EMP Gun |
| **Left Mouse Button (LMB)** *(holding MDU EW Gun)* | Trigger the mounted antenna's active function (within the directional **`10°` half-angle / `20°` total** aim cone) |
| **`Right Ctrl + N`** | Direct non-gun RF Hijack via UAV Terminal / Detector *(or manual role override when holding MDU Gun)* |

All actions are also available via **ACE Self-Interaction → Equipment → Drone Detector (RD-1) / RF Jammer / EW** (or vanilla scroll-wheel actions when ACE3 is absent).

---

## 2. All-in-One Crate (`MDU_Box_EW`) & Gear

Found in Eden under *Props → Supplies* and in Zeus:
* **`MDU All-in-One EW Crate`** (`MDU_Box_EW`):
  * **8× `MDU Drone Detector (RD-1)`** (`MDU_DroneDetector`) — fits in uniform/vest/backpack (keeps GPS/MicroDAGR slot free)
  * **8× `MDU C-UAS AR Visor`** (`4× MDU_Goggles_AR` Clear + `4× MDU_Goggles_AR_Blk` Tinted) — lightweight tactical eyewear projecting 3D target brackets onto Scanner-tagged drones (and optional close-range RD-1 LOS contacts)
  * **4× `MDU EW Spectrum Gun`** (`MDU_EW_Gun`) — dedicated weapon class (leaves Contact DLC 100% intact; strips Contact's floating RF UI & tilted ADS screen for crisp straight-ahead aiming)
  * **4× `MDU Scanner Antenna (1600m)`** (`MDU_Antenna_Scanner`)
  * **4× `MDU EMP Jammer Antenna (400m)`** (`MDU_Antenna_Jammer`)
  * **4× `MDU Hijack Antenna (400m)`** (`MDU_Antenna_Hijack`)
  * **4× `MDU C-UAS Interceptor Launcher`** (`MDU_Launcher_CUAS`) + **100× each of all 3 optical canisters:** `MDU_Mag_CUAS_Micro` (`5.5 m` flak), `MDU_Mag_CUAS_EMP` (`100 m` wide-area anti-swarm RF EMP pulse), and `MDU_Mag_CUAS_Swarm` (`18 m` triple-burst swarm flak)
  * **Complete Compatible Rifle & Shotgun Rack:** `2× AKM`, `2× AK-12`, `2× AKS-74U`, `2× SPAR-16 (HK416 5.56)`, `2× MX 6.5 Black`, `2× Kozlice 12G` *(+ automatically adds `2× GM HK 512` & `2× WS AA-40 12G` with `100×` MDU 12GA Tungsten Tracer Buckshot & Airburst Flak Slugs whenever GM/WS are loaded)*
  * **100× of EVERY C-UAS Magazine & Battery:** `100×` of ALL 8 rifle mags (**Tracer Buckshot** & **50/50 FMJ+Tracer Buckshot** for 7.62 / 5.45 / 5.56 / 6.5), `100×` 12GA Tungsten Tracer Buckshot & Airburst Flak Slugs, `100× MDU_Battery` *(+ `100× ACE_UAVBattery` & `40× DB_fpv_battery` if loaded)*
  * **Green & Anti-Drone Optics:** `8× ACO (Green)` (`optic_Aco_grn`), `4× Mk17 Holosight`, `4× ERCO`
  * **9× MDU RF Jammer Backpacks** (`3× Black`, `2× Woodland`, `2× MTP`, `2× Geometric`) + `2× Carryall`
  * **16× `MDU EW Power Cell`** (`MDU_Battery`) **+ 16× `ACE_UAVBattery`** *(if ACE3 loaded)* **+ 8× `DB_fpv_battery`** *(if ArmaFPV loaded)*
  * **8× UAV Terminals** (`4× BLUFOR`, `2× OPFOR`, `2× INDFOR`) + **2× `ToolKit`**

---

## 3. `MDU EW Spectrum Gun` — 3 Specialized Antennas

Directional aim cone is **`10°` per side (`20°` total cone)** across all 3 antennas by default (fully configurable from `4°` to `35°` via CBA `mdu_jammer_gunCone`).

| Antenna (Classname) | Role | Range (`ECO` / `STD` / `BOOST`) | Active Behavior, Telemetry & 3D Audio |
|---|---|---|---|
| **MDU Scanner Antenna (1600m)** (`MDU_Antenna_Scanner`) | **LR SCANNER** | **800 / 1600 / 2400 m** | Passively sweeps raw RF frequencies & bearings (`RF 442 MHz | NW ~280m`). **Click LMB** to interrogate & tag the drone for **`60 s`**: decodes alliance + exact drone name, altitude & speed, upgrades your **RD-1 Radar** with zero-jitter IFF, and (when wearing **`MDU C-UAS AR Visor`**) projects a **3D AR target diamond** onto the drone that stays visible after switching to your shotgun/rifle! Zero map markers by default (`mdu_detector_scannerMapMarkers = false`). **Hold LMB (`≥ 0.85 s`)** to intercept live PiP `CAM`. *(Passive 0% battery on `ECO`/`STD`; `BOOST` lasts ~2 min.)* |
| **MDU EMP Jammer Antenna (400m)** (`MDU_Antenna_Jammer`) | **EMP GUN** | **200 / 400 / 600 m** | Fires directional EMP pulses (~2.2 s lock) dropping drones (`FALL` or `BOOM`) and halting UGVs. Battery life: **`ECO` (~40 s)**, **`STD` (~20 s)**, **`BOOST` (~9 s)**. 3D EMP pulse audio scales dynamically in pitch, cadence, and audible range from `ECO` to `BOOST`. |
| **MDU Hijack Antenna (400m)** (`MDU_Antenna_Hijack`) | **HIJACKER** | **200 / 400 / 600 m** | Overrides enemy RF command links (~3.2 s lock), kills enemy AI, swaps drone to your side, and auto-connects your UAV Terminal for manual flight & map waypoints. Emits a distinct 3D digital FSK modem handshake whose pitch climbs toward 100% capture (`ECO` ~66 s / `STD` ~33 s / `BOOST` ~15 s). |

---

## 4. RF Jammer Backpack — Ranges & Battery Durations

| Power Mode | Bubble Radius | Battery Drain | Duration per Battery *(default `MED = 3.0 min`)* |
|---|---|---|---|
| **`LOW`** | **50 m** | **0.5×** | **~6 minutes** |
| **`MED`** *(default)* | **100 m** | **1.0×** | **~3 minutes** |
| **`HIGH / OVERDRIVE`** | **200 m** | **3.0×** | **~1 minute** |

* Accepts both `ACE_UAVBattery` and `MDU_Battery`.
* Emits a loud blocking low-tone 3D error buzzer whenever depleted to 0% or used empty.
* Unified EW HUD strips (Amber = Jammer Backpack, Cyan = MDU EW Gun, Emerald/Amber = C-UAS Optical Launcher) dock seamlessly directly below the Radar HUD in the same screen corner.

### Hard-Kill Infantry C-UAS Weapons (Optical Launcher & Rifle Shot Mags)
* **`MDU_Launcher_CUAS` (Optical Anti-Drone Interceptor Launcher — 3 Canister Types):**
  * Reuses Arma's compact Titan Compact 3D tube (`launch_B_Titan_short_F`) — zero custom `.p3d` models!
  * **Optics-Only CLU Sight & Battery (`30–1000 m`, CBA adjustable, `6.5°` optical cone, `1.35 s` lock):** Starts with an unpowered CLU (`0%`) — load 1 `MDU_Battery` or `ACE_UAVBattery` via **`Right Ctrl + R`** or **Scroll/ACE** to power the optical seeker (**5 guided launches per battery** = `20%` per guided shot; dumbfire uses `0%`). Draws an amber 3D tracking box (`TRK % | dist`) → bright emerald (`LOCK dist` / red `RELOAD`) **strictly inside the launcher's optical sight (`GUNNER`)**, never in bare-eye hipfire! Tracks **any airborne drone** with visual LOS — including cold `irTarget=0` Crocus FPVs, Tura/AP-5, Darter, Falcon, and **RF-immune Fiber-Optic drones**.
  * **Realistic Flight Kinematics & Optional Lock Gate:** Soft-launch upward pop-up (`+8.5°` for `0.14 s`) clears walls/berms safely; physical **G-limited turn rates (`95–115°/s`)**, **±70° forward seeker gimbal cone**, and **`0.65 s` in-flight optical LOS loss** behind hills/buildings give fast, sharply maneuvering close-in FPVs a genuine chance to evade. Dumbfire is allowed by default (`mdu_jammer_cuasRequireLock = false`, armed nose proximity fuze still triggers on pass-by!), or mission makers can enforce optical lock via CBA.
  * **3 Specialized Canisters (`100×` each in `MDU_Box_EW`):**
    * **`MDU_Mag_CUAS_Micro` (`mass = 28`):** Agile (`185 m/s`, `115°/s`) **5.5 m proximity airburst flak** interceptor for single drones/UAVs (incl. Fiber-Optic), low ground splash (`hit = 28`).
    * **`MDU_Mag_CUAS_EMP` (`mass = 50`):** Heavy non-lethal **100 m Wide-Area Anti-Swarm RF EMP-Pulse Canister** (`175 m/s`, `105°/s`, CBA adjustable `30–250 m`) — detonates at `≤ 12 m` with a loud 3D EMP boom (`350 m` audible) + expanding blue electrical flash, cleanly dropping entire RF drone swarms within **`100 m`** in safe `FALL` mode (respects Fiber-Optic RF-immunity except `< 2.5 m` direct kinetic hit, and `mdu_jammer_affectFriendly`).
    * **`MDU_Mag_CUAS_Swarm` (`mass = 45`):** Heavy **18 m Triple-Burst Swarm-Flak Canister** (`165 m/s`, `95°/s`) — detonates at `≤ 10 m` in a kinetic triple-burst proximity flak cloud destroying tight FPV/UAV clusters (RF & Fiber-Optic).
* **Pure-Config Anti-Drone Tracer Buckshot & 12GA Airburst Flak Ammunition (0 scripts, 0 weapon overrides!):**
  * Integrated natively into Vanilla, GM, WS & CBA `CfgMagazineWells` (`AK_762x39`, `AK_545x39`, `STANAG_556x45`, `MX_65x39`, `HunterShotgun_01_12GA`, `gm_magazineWell_12ga_7rnd`, `AA40_12Gauge` + `CBA_*` equivalents) so they work across Vanilla, GM, WS, CUP, NiArms, JCA & NAF weapons.
  * **Rifle Full Red-Tracer Buckshot & 50/50 Hybrid Mix (ALL 4 calibers — 7.62 / 5.45 / 5.56 / 6.5):** `tracersEvery = 1` with 6 bright red-tracer tungsten micro-pellets per shot (clearly visible against daylight sky, lethal vs FPVs up to ~65 m, weak vs armor at 150 m+): `MDU_30Rnd_*_CUAS_Shot` & `MDU_30Rnd_*_CUAS_Mix`.
  * **12-Gauge MZF512 (7Rnd) & AA-40 (20Rnd) C-UAS Suite (4 variants, authentic icons via auto-skipping `mdu_compat_gm` / `mdu_compat_ws`):** Full-choke 12-pellet **Red-Tracer Tungsten Buckshot (`0–85 m`)**, **Airburst Flak 55 m** (14 flak pellets, `50–110 m`), **Airburst Flak 100 m** (16 flak pellets, `95–165 m`), and **Heavy Anti-Drone Tracer Slug (`0–250 m`)**.

---

## 5. Drone AI, Swarm/Training Spawner & `fenAIS` Integration

### 7 AI Playstyles (`mdu_ai.pbo`)
* **`DROPPER`** — Grenade/IED dropper AI (Western Sahara **Tura** `*_UAV_02_IED_lxWS`, Pelican, Darter): climbs to ~45 m and calculates ballistic lead. On drones equipped with real onboard pylon ordnance (such as the Western Sahara Tura's 4× `Bomb_40mm_HE_lxWS`), physically activates and drops real onboard pylon bombs, genuinely expending its magazines (`4 → 3 → 2 → 1 → 0`) before switching to `SCOUT` orbit (falls back to scripted grenades only on unarmed quadcopters like the vanilla Darter).
* **`BLITZ`** — High-speed direct kamikaze intercept (Crocus FPV).
* **`STALKER`** — Low-altitude harassing FPV that orbits cover, performs fake feint lunges, and commits when targets sprint in the open.
* **`SKIRMISH`** — Armed gun-drone combat AI (Western Sahara armed **AP-5 Bustard** `O_UAV_02_lxWS`, **MQ-12 Falcon** `O_T_UAV_03_F`): orbits at 65–135 m standoff / 26–40 m altitude, firing controlled 4-round bursts.
* **`INTERCEPTOR`** — High-altitude (**85–130 m**) Anti-Drone / Anti-Air hunter (~500–650 m air search): uses true **3D velocity-lead interception** against hostile drones, helicopters, and aircraft (high-speed proximity ram-intercept on FPVs, or 5-round lead air-to-air bursts on armed gun-drones).
* **`SCOUT`** — High-altitude spotter relaying enemy contacts to friendly AI drones and UAV Operators within 800 m.
* **`UGV_HUNTER`** — Ground patrol & flank AI for Stomper / ED-1D UGVs.
* **Realistic Varied Detection Range:** Each AI drone receives an organically varied spot range (`mdu_ai_detectRangeBase = 350 m` ± `mdu_ai_detectVariancePct = 20%` → ~`280–420 m`), and stationary crouched/prone infantry benefit from a subtle ground-stealth reduction.

### 9 Eden 3DEN & Zeus Modules (`mdu_modules.pbo`)
1. **`MDU: Give EW / Detector Gear`**
2. **`MDU: Set Fiber-Optic (RF Immune)`**
3. **`MDU: Configure Custom RF Drone`**
4. **`MDU: Vehicle / Static RF Jammer`**
5. **`MDU: Assign Drone AI`** *(supports `Hostile Drones Only` filter & `INTERCEPTOR`)*
6. **`MDU: AI UAV Operator`** *(AI soldier launching waves until eliminated)*
7. **`MDU: Drone Swarm / Training Spawner`**:
   * **`SWARM` mode:** Spawns inbound attack waves at **≥ 1150 m** (outside the 1 km radar horizon!) from chosen compass bearings.
   * **`TRAINING` mode:** Spawns safe non-lethal practice drones orbiting the drill area with optional 15 s auto-respawn (automatically pauses when no players are within 1500 m).
8. **`MDU: Static Drone Alarm / Siren`**:
   * Sync to any loudspeaker (`Land_Loudspeakers_F`), antenna tower, vehicle, `fenAIS_moduleGroup`, or drop standalone.
   * Triggers a loud 3D **FOB / C-RAM Air-Raid Klaxon** or **Radar Warning Alarm** (`playSound3D`, realistic **850 m** audible reach) + optional JIP-safe flashing red warning beacon when hostile airborne drones enter radius (`650 m` default). Respects Fiber-Optic immunity (optional 35% short-range optical/acoustic backup) and stops permanently if destroyed.
9. **`MDU: C-RAM / Anti-Drone Turret AI`**:
   * Upgrades **Praetorian 1C (`B_AAA_System_01_F`)** or any synced AA turret/vehicle (Cheetah, Tigris, ZU-23, HMG) to track micro-UAVs (including `radarTarget=0` Crocus FPVs) at configurable range (**`1000 m` default**, adjustable per module & via CBA `mdu_ai_cramDefaultRange`, 50% optical range on Fiber-Optic drones).
   * Enforces a **minimum safe elevation angle (`+5°` default)** to protect friendly base personnel, consumes real onboard magazines (with an optional **`Unlimited Ammunition`** checkbox per module or globally via CBA `mdu_ai_cramUnlimitedAmmo`), plays an optional incoming C-RAM klaxon, and fires 3D-lead bursts with optional **proximity airburst (flak)** puffs. Runs strictly on the turret's owning machine (Dedicated Server / Headless Client locality-safe).

### Native `fenAIS` Integration (`AIS Location` & `AIS Group`)
* **Large drone formations via `fenAIS_moduleGroup`:** Sync any MDU entity module (`Assign Drone AI`, `AI UAV Operator`, `Set Fiber-Optic`, `Vehicle/Static Jammer`, `Configure Custom RF Drone`) directly to a **`fenAIS_moduleGroup`** (or to drones inside it). `fenAIS` caches them at mission start (0 FPS cost) and when the `fenAIS_moduleCreateLocation` activates (or respawns after despawn!), MDU automatically powers on rotors and applies the exact module behavior.
* **Swarm Spawner linked to `fenAIS_moduleCreateLocation`:** Sync **`MDU: Drone Swarm / Training Spawner`** directly to a **`fenAIS_moduleCreateLocation`** — the swarm launches automatically the moment that AIS Location activates!

---

## 6. Complete CBA Addon Options Reference

Configurable live via **Esc → Options → Addon Options → Maxwa's Drone Utilities** or locked per mission/server via `cba_settings.sqf`:

### 1. Core & Detection
| CBA Variable | Default | Description |
|---|---|---|
| `mdu_core_keepAiFueled` | `true` | Keeps non-jammed, non-player-controlled AI UAVs fueled (~prevents 14 min Crocus battery drops) |
| `mdu_core_detectUGV` | `true` | Detect ground UGVs (Stomper, ED-1D/E) and naval USVs |
| `mdu_core_detectStaticTurrets` | `false` | Detect autonomous static turrets / SAMs |
| `mdu_core_detectGroundDrones` | `false` | Detect powered-off parked drones |
| `mdu_core_fiberOpticImmune` | `true` | Fiber-optic drones (e.g. KVN or module-marked) emit no RF and cannot be detected/jammed/hijacked |
| `mdu_core_extraDroneClasses` | `""` | Comma-separated extra vehicle classnames to treat as RF drones |
| `mdu_core_blacklistClasses` | `""` | Comma-separated classnames always ignored by MDU |

### 2 & 3. Detector Radar, Camera, 3D Audio & Spectrum Gun
| CBA Variable | Default | Description |
|---|---|---|
| `mdu_detector_requireItem` | `true` | Require `MDU_DroneDetector` in inventory |
| `mdu_detector_maxRange` | `1000` m | Maximum RD-1 radar detection range (`250–2000 m`, raw RF — use Scanner Antenna for IFF!) |
| `mdu_detector_allowCameraIntercept` | `true` | Allow on-demand live PiP camera intercept (`CAM`) |
| `mdu_detector_rightCtrlOnly` | `true` | Ignore `Left Ctrl` so Arma stance adjust is protected |
| `mdu_detector_hudCorner` | `BOTTOM_RIGHT` | Screen corner for Radar + docked EW strips |
| `mdu_detector_hudScale` | `1.0` | Visual scale multiplier (`0.75–1.50`) |
| `mdu_detector_audioVolume` | `2.2` | 3D beep volume multiplier at `FULL (100%)` (`0.2–5.0`) |
| `mdu_detector_audioDistance` | `22` m | Max 3D audible distance for teammates at `FULL` (`5–50 m`) |
| `mdu_detector_spectrumEnabled` | `true` | Enable MDU EW Spectrum Gun RF scanning |
| `mdu_detector_spectrumRange` | `1600` m | Standard (`STD`) Scanner Antenna range (`ECO/STD/BOOST` = `800/1600/2400 m`, slider `400–3000 m`) |
| `mdu_detector_overrideContactEM` | `true` | Also allow vanilla `hgun_esd_01_F` as MDU Gun outside official Contact campaign missions |
| `mdu_detector_scannerMapMarkers` | `false` | Optional local map/minimap dot on Scanner ping (disabled by default for pure milsim) |
| `mdu_detector_scannerPingDuration` | `60` s | Active RF Ping / AR Visor 3D tag duration (`10–180 s`) on EW strip, MDU AR Visor, and RD-1 Radar IFF |
| `mdu_detector_arRd1Link` | `true` | When wearing MDU AR Visor with powered-ON RD-1 Detector, also show muted unidentified `RF` brackets on close-range (`≤ 300 m`) LOS drones |

### 4 & 5. Jammer, Anti-Drone Gun & Hijacking
| CBA Variable | Default | Description |
|---|---|---|
| `mdu_jammer_enabled` | `true` | Master toggle for Jammer system |
| `mdu_jammer_lowRange` / `medRange` / `highRange` | `50` / `100` / `200` m | Jammer Backpack bubble radii (`LOW / MED / HIGH OVERDRIVE`) |
| `mdu_jammer_batteryMinutesMed` | `3.0` min | Battery duration on `MED` (`LOW` = ~6 min, `HIGH OVERDRIVE` = ~1 min) |
| `mdu_jammer_affectFriendly` | `true` | Broadband jamming also disrupts friendly RF drones inside the bubble |
| `mdu_jammer_gunRange` | `400` m | Standard (`STD`) EMP Jammer Antenna range (`ECO/STD/BOOST` = `200/400/600 m`) |
| `mdu_jammer_gunCone` | `10`° | Directional aim half-angle (per side) for **all** MDU EW Gun antennas (`4–35°`, default `20°` total cone) |
| `mdu_jammer_gunTimeToJam` | `2.2` s | Seconds of continuous EMP beam needed to knock down a drone (`0.5–8.0 s`) |
| `mdu_jammer_defaultEffect` | `CRASH` | Default jam effect: `CRASH` (`FALL`) or `OVERLOAD` (`BOOM`) |
| `mdu_jammer_allowOverloadToggle` | `true` | Allow players to switch `Fall / Air-Explode` via scroll wheel / ACE |
| `mdu_jammer_reloadThreshold` | `50` % | Devices can only be reloaded below this charge percentage (`10–99%`) |
| `mdu_jammer_gunUnlimitedBattery` | `false` | Optional unlimited battery for handheld MDU EW Spectrum Gun (shows green `INF` when enabled) |
| `mdu_jammer_bagUnlimitedBattery` | `false` | Optional unlimited battery for equipped MDU Jammer Backpacks (shows green `INF` when enabled) |
| `mdu_jammer_cuasRange` | `1000` m | Maximum optical lock-on range (`150–1500 m`) for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasMinRange` | `30` m | Minimum optical lock-on range (`15–100 m`) for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasLockTime` | `1.35` s | Seconds of optical tracking required to achieve lock (`0.4–4.0 s`) |
| `mdu_jammer_cuasRequireLock` | `false` | Require 100% optical lock before firing `MDU_Launcher_CUAS` (`false` = dumbfire allowed; `true` = blocks LMB until locked) |
| `mdu_jammer_cuasShotsPerBattery` | `5` | Optically guided launches per `MDU_Battery` / `ACE_UAVBattery` in the C-UAS Launcher CLU (`1–10`, default 5 = `20%` per guided launch; dumbfire uses `0%`) |
| `mdu_jammer_cuasUnlimitedBattery` | `false` | Optional unlimited CLU battery for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasEmpRadius` | `100` m | Wide-area RF EMP shutdown blast radius (`30–250 m`) for `MDU_Mag_CUAS_EMP` anti-swarm canister |
| `mdu_hijack_enabled` | `true` | Master toggle for drone hijacking |
| `mdu_hijack_range` | `400` m | Standard (`STD`) Hijack range (`ECO/STD/BOOST` = `200/400/600 m`) |
| `mdu_hijack_duration` | `3.2` s | Seconds of lock required to capture a drone (`1.0–15.0 s`) |
| `mdu_hijack_requireTerminal` | `false` | Require UAV Terminal for non-gun hijacking |
| `mdu_hijack_autoConnect` | `true` | Auto-link captured drone to player's UAV Terminal |

### 6. Drone AI & UAV Operator
| CBA Variable | Default | Description |
|---|---|---|
| `mdu_ai_lodDistance` | `650` m | Physics steering LOD radius around players (preserves server FPS) |
| `mdu_ai_detectRangeBase` | `350` m | Average AI drone ground spot distance (`150–800 m`) |
| `mdu_ai_detectVariancePct` | `20` % | Per-drone random `±%` spot-range variation (`0–40%`) |
| `mdu_ai_dropperCooldown` | `7` s | Delay between grenade drops for `DROPPER` drones |
| `mdu_ai_scoutAlertRange` | `800` m | Relay radius for `SCOUT` spotter drones |
| `mdu_ai_cramDefaultRange` | `1000` m | Default engagement range (`200–2500 m`) for C-RAM / Anti-Drone turrets (overridable per module) |
| `mdu_ai_cramUnlimitedAmmo` | `false` | Optional global unlimited ammunition for C-RAM / Anti-Drone turrets (also toggleable per module) |
| `mdu_ai_debugChat` | `false` | Diagnostic chat logs for testing in Eden |

---

## 7. Mission Design Best Practice
* **Spawn Distance ≥ 1100–1200 m:** Because the RD-1 Detector spots RF drones up to `1000 m` (and the Scanner Antenna up to `1200–1800 m`), spawn enemy drones at least `1150 m` outside the player area (via `fenAIS_moduleCreateLocation` radius `1500 m` or `MDU: Drone Swarm / Training Spawner` default `1150 m`) so contacts fly onto radar naturally instead of popping in.
