# Maxwa's Drone Utilities (`MDU`) — Complete Manual, Controls & CBA Reference

> **For Players & Arma3Sync:** No Python required. All 22 sounds, 44 custom `.paa` tactical retextures & inventory icons (incl. custom `RscOptics_MDU_CUAS` CLU reticle), UI layouts, items, and scripts are packed & signed (`mdu_v1.bikey`) inside the 8 `.pbo` files in `addons\` (6 core/modular + 2 auto-skipping GM/WS compat patches, ~2.6 MB total, **zero custom 3D `.p3d` models**). Simply load `@MaxwasDroneUtilities` alongside `@CBA_A3`.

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
| **`Right Ctrl + J`** | Cycle **RF Jammer Backpack**: **`OFF → SMART (Auto-Reactive with RD-1) → ON (Manual) → OFF`** *(without RD-1: `OFF ↔ ON`)* |
| **`Right Ctrl + U`** | Cycle Jammer Backpack power: **`LOW (50m, ~6 min)`** → **`MED (100m, ~3 min)`** → **`HIGH / OVERDRIVE (200m, ~1 min)`** |
| **`Right Ctrl + R`** | Reload **Jammer Backpack** battery *(allowed below 50% threshold to prevent waste)* |
| **`Right Ctrl + T`** | Load **C-UAS Launcher CLU** battery (`MDU_Battery` / `ACE_UAVBattery`, allowed below 50%) |
| **`Right Ctrl + O`** | **MDU Swarm Command Panel:** Clickable tactical panel with **5 live Target-Filter Checkmarks** (`Infantry`, `Light Veh`, `Heavy Armor`, `Helis/Air`, `Drones`), **`HARD STRIKE (MAP)`** (flies straight to clicked coordinate first & hovers tightly if empty), **`STRIKE SCOUT CAM`** (deploy swarm onto your Scout UAV crosshair while Scout stays overhead!), `ESCORT`, `AIR-DEF CAP`, `INTERCEPT LPDA`, `GUARD HERE`, `HOLD/FREE FIRE` & `MANUAL` |
| **Standard `R`** *(holding MDU EW Gun)* | Reload **MDU EW Spectrum Gun** battery *(allowed below 50%; never interferes with rifles)* |
| **`Page Up` / `Page Down`** *(standard weapon zeroing keys, holding MDU EW Gun)* | Adjust MDU EW Gun range & power: **`ECO` (50% range, 0.5× drain)** → **`STD` (100%, 1.0×)** → **`BOOST` (150%, 1.5×)** |
| **Scroll Wheel (`MDU Gun \| Swap Antenna`)** | Cycle carried MDU antennas with native hand animation (`GestureChangeAntenna`) & 3D swap audio |
| **Left Mouse Button (LMB)** *(holding MDU EW Gun)* | Scanner: **Hold `2.2 s` (`1.0 s` w/ Sensor Bag)** to identify & share 3D AR tag (`500 m` / `1500 m`) · EMP: Jam Drone · Hijack: Capture Drone |
| **`Right Ctrl + N`** | Direct non-gun RF Hijack via UAV Terminal / Detector *(or manual role override when holding MDU Gun)* |

All actions are also available via **ACE Self-Interaction → Equipment → Drone Detector (RD-1) / RF Jammer / EW** (or vanilla scroll-wheel actions when ACE3 is absent).

---

## 2. All-in-One Crate (`MDU_Box_EW`) & Gear

Found in Eden under *Props → Supplies* and in Zeus:
* **`MDU All-in-One EW Crate`** (`MDU_Box_EW`, `maximumLoad = 1,000,000`):
  * **50× `MDU Drone Detector (RD-1)`** (`MDU_DroneDetector`) + **50× Clear & 50× Tinted `MDU C-UAS AR Visor`** (`MDU_Goggles_AR` / `_Blk`)
  * **50× `MDU EW Spectrum Gun`** (`MDU_EW_Gun`) + **50× of each MDU Antenna** (`Scanner 1600m`, `EMP Jammer 400m`, `Hijack 400m`)
  * **50× `MDU C-UAS Interceptor Launcher`** (`MDU_Launcher_CUAS`) + **100× each of all 3 optical canisters:** `MDU_Mag_CUAS_Micro` (`5.5 m` flak), `MDU_Mag_CUAS_EMP` (`100 m` anti-swarm RF EMP pulse), and `MDU_Mag_CUAS_Swarm` (`18 m` triple-burst swarm flak)
  * **50× of every compatible rifle & shotgun:** `AKM`, `AK-12`, `AKS-74U`, `SPAR-16 (5.56)`, `MX 6.5 Black` *(+ automatically adds `50× GM MZF512` & `50× WS AA-40` whenever GM/WS are loaded)*
  * **500× of EVERY C-UAS anti-drone magazine:** `500×` of ALL rifle Tracer Buckshot & 50/50 Mix mags (7.62 / 5.45 / 5.56 / 6.5) + `500×` of every GM MZF512 & WS AA-40 12GA shell type
  * **40× per scope:** `40× optic_ACO_grn`, `40× optic_Holosight_blk_F`, `40× optic_ERCO_blk_F`
  * **5× of every Jammer Backpack color** (`5× Black`, `5× Woodland`, `5× MTP`, `5× Geometric`) **+ 5× of every MDU Sensor / Data-Relay Backpack color** (`MDU_Sensor_Bag_Black/WDL/MTP/EAF`) + `10× Carryall`
  * **1000× `MDU EW Power Cell`** (`MDU_Battery`) **+ 1000× `ACE_UAVBattery`** *(if ACE3 loaded)* **+ 200× `DB_fpv_battery`** *(if ArmaFPV loaded)*
  * **50× `MDU Drone Command Terminal` per side** (`MDU_UavTerminal_B/O/I`) **+ 50× vanilla UAV Terminals per side** + **50× `ToolKit`**

---

## 3. `MDU EW Spectrum Gun` — Interactive 3D LCD & 3 Specialized Antennas

Directional aim cone is **`10°` per side (`20°` total cone)** across all 3 antennas by default (fully configurable from `4°` to `35°` via CBA `mdu_jammer_gunCone`).

### Built-In Interactive 3D Pistol LCD *(Hipfire & Clean ADS — Zero Contact Overlay)*
Even without the RD-1 HUD open, the pistol's built-in 3D LCD gives rich live feedback directly on the weapon:
* **4-Digit Readout (`XXX.X MHz`):** Continuously sweeps across the active RF band (`390–500 MHz` or `78–89 MHz`) when the sky is clear, locks onto exact target MHz when drones are in range, and flashes for `1.15 s` on **`Page Up`/`Page Down`** range switch (`200.0 / 400.0 / 600.0 / 800.0` or `001.6 / 002.4` km) and on **`R`** battery reload (`100.0`).
* **6-Bar Directional DF Signal Meter:** Climbs smoothly `1 → 4` bars as you sweep your aim toward a drone's bearing and lights **5–6 full bars** inside the `10°` aim cone.
* **Dual-Mode Green Horizontal Bar:** Displays **live Gun Battery `%`** when idle (gently blinking `< 20%`) and switches instantly to **live Scan / EMP Jam / Hijack lock progress (`0 → 100%`)** while holding `LMB`.
* **Glowing Wireless Transmit Icon (`(((●)))`) & Power Indicator:** Lights up the built-in wireless TX icon during active Scan / Jam / Hijack transmission, updates the `±` bandwidth label for **`ECO` / `STD` / `BOOST`**, tracks up to **3 live target blips** on the top compass strip (primary drone, 2nd drone, and active LPDA-tagged target), and turns pitch black when battery hits `0%` or under heavy Overdrive RF noise.

| Antenna (Classname) | Role | Range (`ECO` / `STD` / `BOOST`) | Active Behavior, Telemetry & 3D Audio |
|---|---|---|---|
| **MDU LPDA Scanner Antenna (1600m)** (`MDU_Antenna_Scanner`, flat triangle `muzzle_antenna_01_f`) | **LR SCANNER** | **800 / 1600 / 2400 m** | Passively sweeps raw RF frequencies & rotates the pistol's 3D LCD compass arrow (`Muzzle_8`, `0%` battery). **Hold LMB (`2.2 s` solo / `1.0 s` with Sensor Bag)** to decode & tag (`~4%` battery on `STD` ≈ **~25 tags/battery**): reveals alliance + exact model, altitude & speed, upgrades **RD-1 Radar**, and **shares the 3D AR target diamond with teammates wearing MDU AR Visors within `500 m` (`1500 m` & `5 min` with Sensor Bag, plus enemy helis/aircraft/vehicles!)**. Hold longer for live PiP `CAM`. |
| **MDU EMP Jammer Antenna (400m)** (`MDU_Antenna_Jammer`, cylindrical rod `muzzle_antenna_03_f`) | **EMP GUN** | **200 / 400 / 600 m** | Fires directional EMP pulses (`~2.2 s` lock, `~20%` battery per jammed drone on `STD` ≈ **~5 jams/battery**, ~3–4 on `BOOST 1.5×`) dropping RF drones, halting UGVs, and briefly distorting nearby `@LT_TRE` radio voices while transmitting. |
| **MDU Hijack Antenna (400m)** (`MDU_Antenna_Hijack`, multi-element `muzzle_antenna_02_f`) | **HIJACKER** | **200 / 400 / 600 m** | High-power command-link takeover (`~3.2 s` lock, `~33%` battery per captured drone on `STD` ≈ **~3 hijacks/battery**, ~2 on `BOOST 1.5×`), stops enemy AI, swaps drone to your side, and auto-connects your UAV Terminal. |
| **MDU Optical Laser Dazzler (300m)** (`MDU_Antenna_Dazzler`, optical barrel) | **DAZZLER** *(Anti-Fiber!)* | **150 / 300 / 450 m** | Zero RF scan cheat (LCD `450.0` default / `532.0` green toggle). Tight `3.0°` **450 nm electric blue-violet** (optional 532 nm *Glare MOUT* green via `mdu_jammer_dazzlerColor`) + IR laser (`drawLaser`, blazing in NVGs!) that works on **RF AND Fiber-Optic drones**: immediately blinds AI targeting for `6.5 s` (breaking dives!), blinds/suppresses infantry within `100 m`, and floods PvP UAV pilot optics with optical glare; sustained close-range hold (`≤ 180 m`, `3.5 s`) optionally burns out sensors (`mdu_jammer_dazzlerCanKill`). |

---

## 4. RD-1 Squad Triangulation, Sensor Backpack & RF Jammer (`SMART` + `@LT_TRE`)

### RD-1 Pocket Detector & Squad Triangulation Modes *(Fixed 312 px Frame — Never Resizes!)*
| Mode / Header | Condition | Range | Visual Display & Capabilities |
|---|---|---|---|
| **`SIGNAL METER`** *(Tier 0)* | Carrying RD-1 alone | **`300 m`** *(CBA adjustable)* | **12-segment digital *Tsukorok* RF Signal Meter** (NO compass radar!) — threat bars, frequency bands, 3D beeps, live `256×256` PiP `CAM`, plus a vivid `LOCK:` card when any drone is LPDA-scanned |
| **`SECTOR`** *(Tier 1)* | 2 spaced friendly RD-1s (`12–180 m` apart) | **`350 m`** | Switches to compass arc with **45° directional sector markers** (`2-NODE TRIANGULATION`) |
| **`TRI-3+`** *(Tier 2)* | 3+ spaced friendly RD-1s (`12–180 m` apart) | **`450 m`** | Full rotating **Pinpoint 2D Compass Radar** |
| **`DF RADAR`** *(Tier 3)* | Wearing or within `100 m` of **`MDU Sensor / Data-Relay Backpack`** *(compact ~4.5 kg pouch)* | **`1000 m`** | Full **`1000 m` Pinpoint DF Compass Radar** (`DF ARRAY LINKED`) + fast `1.0 s` LPDA tags + `5 min / 1500 m` AR relay + air/vehicle tagging |

### RF Jammer Backpack — Modes, Ranges, `@LT_TRE` & Battery Durations

| Mode / Power | Bubble Radius | `@LT_TRE` Power | Battery Drain | Duration per Battery *(default `MED = 3.0 min`)* |
|---|---|---|---|---|
| **`SMART` Standby** *(requires RD-1)* | Auto-triggers `≤ (Rad+20m)` | **0 W** *(Silent)* | **0.10×** | **~30 minutes** *(auto-fires 14 s jam burst on threat!)* |
| **`LOW`** | **50 m** | **12 W** | **0.5×** | **~6 minutes** |
| **`MED`** *(default)* | **100 m** | **45 W** | **1.0×** | **~3 minutes** |
| **`HIGH / OVERDRIVE`** | **200 m** | **180 W** *(+ RD-1 `RF NOISE!` ≤45m)* | **3.0×** | **~1 minute** |

* **Native `@LT_TRE` / ACRE2 Radio Distortion (`mdu_jammer_treInterference = true`):** Only distorts voices cleanly during speech (0% constant background static!). Excludes your own side automatically if `mdu_jammer_affectFriendly = false`.
* **Arma 3 Layout Editor:** Set CBA `HUD Screen Position` to **`Arma Layout Editor`** (`LAYOUT_EDITOR`) to drag **`MDU Drone Detector & EW HUD`** anywhere in `Esc → Options → Layout`.

* **PvP UAV Jamming Disruption & Hard Camera Eject:** Human PvP UAV pilots hit by an enemy EMP Gun, Jammer Bubble, or Hijack Gun experience **progressive flickering analog RF scanlines & interference warnings (`25%–99%`)**, followed at `100%` by an immediate **hard camera eject** (`objNull remoteControl`, `switchCamera "INTERNAL"`, terminal disconnect) and a `1.35 s` **`NO SIGNAL — RF LINK SEVERED`** (or **`LINK COMPROMISED — UAV HIJACKED`**) static flash. Actively firing EMP/Hijack guns also broadcast a detectable RF ESM beacon.
* **Custom 3D Retextures & Tactical Inventory Icons:** Matte graphite yellow/black hazard-banded `MDU_Launcher_CUAS`, yellow EW-banded `MDU_Jammer_Bag_*`, cyan DF-banded `MDU_Sensor_Bag_*`, bold yellow-taped anti-drone rifle mags (with color-matched tracer dots/stripes), color-coded 12GA shells & `FRAG-12`, and custom `MDU_EW_Gun` / `MDU_UavTerminal` icons.
* Accepts both `ACE_UAVBattery` and `MDU_Battery`.
* Emits a loud blocking low-tone 3D error buzzer whenever depleted to 0% or used empty.
* Unified EW HUD strips (Amber = Jammer Backpack, Cyan = MDU EW Gun, Emerald/Amber = C-UAS Optical Launcher) dock seamlessly directly below the Radar HUD in the same screen corner.

### Hard-Kill Infantry C-UAS Weapons (Optical Launcher & Rifle Shot Mags)
* **`MDU_Launcher_CUAS` (Optical Anti-Drone Interceptor Launcher — Custom `RscOptics_MDU_CUAS` CLU Scope & 3 Canister Types):**
  * Reuses Arma's compact Titan Compact 3D tube (`launch_B_Titan_short_F`) — zero custom `.p3d` models — paired with a bespoke **MDU C-UAS CLU-2** optical viewfinder (`RscOptics_MDU_CUAS`, `2.5× / 5.0× / 9.4×`, `DAY / NVG / TI-WHOT / TI-BHOT`) that replaces vanilla Titan's `TOP / DIR / WFOV / MISSILE` clutter with a true-circle `6.5°` color-coded seeker gate, live CLU battery `%`, canister/tube status, lock progress bar, and target range/alt/speed!
  * **Optics CLU & AR Visor Hip-Fire Pre-Lock (`30–1000 m`):** Starts unpowered (`0%`) — load 1 `MDU_Battery` / `ACE_UAVBattery` via **`Right Ctrl + T`** or **Scroll/ACE** (**5 guided launches per battery** = `20%` per guided shot; straight dumbfire costs `0%`!). Standard lock requires looking through the CLU sight (`GUNNER`, `1.35 s`); when wearing an **MDU AR Visor** with loaded CLU battery, any **Scanner-tagged drone** (yours or shared by a teammate!) acquires rapid **`0.25 s` AR datalink pre-lock** for **hip-fire**!
  * **Realistic Flight Kinematics & Mid-Lock Fire Guard:** Guided launches perform a `+8.5°` soft-launch pop-up, while **dumbfire flies 100% straight ahead** (with armed nose proximity fuze). Even with dumbfire enabled (`mdu_jammer_cuasRequireLock = false`), LMB is safely blocked while actively mid-locking (`1%–99%`) so you never accidentally fire 0.1 s before `100% LOCK` (aim off-target for instant dumbfire). Physical **G-limited turn rates (`95–115°/s`)**, **±70° forward seeker gimbal**, and **`0.65 s` in-flight optical LOS loss** keep close-in dodging FPVs genuinely evasive.
  * **3 Specialized Canisters (`100×` each in `MDU_Box_EW`):**
    * **`MDU_Mag_CUAS_Micro` (`mass = 28`):** Agile (`185 m/s`, `115°/s`) **5.5 m proximity airburst flak** interceptor for single drones/UAVs (incl. Fiber-Optic), low ground splash (`hit = 28`).
    * **`MDU_Mag_CUAS_EMP` (`mass = 50`):** Heavy non-lethal **100 m Wide-Area Anti-Swarm RF EMP-Pulse Canister** (`175 m/s`, `105°/s`, CBA adjustable `30–250 m`) — detonates at `≤ 12 m` with a loud 3D EMP boom (`350 m` audible) + expanding blue electrical flash, cleanly dropping entire RF drone swarms within **`100 m`** in safe `FALL` mode (respects Fiber-Optic RF-immunity except `< 2.5 m` direct kinetic hit, and `mdu_jammer_affectFriendly`).
    * **`MDU_Mag_CUAS_Swarm` (`mass = 45`):** Heavy **18 m Triple-Burst Swarm-Flak Canister** (`165 m/s`, `95°/s`) — detonates at `≤ 10 m` in a kinetic triple-burst proximity flak cloud destroying tight FPV/UAV clusters (RF & Fiber-Optic).
* **Pure-Config Anti-Drone Tracer Buckshot & 12GA Airburst Flak Ammunition (0 scripts, 0 weapon overrides!):**
  * Integrated natively into Vanilla, GM, WS & CBA `CfgMagazineWells` (`AK_762x39`, `AK_545x39`, `STANAG_556x45`, `MX_65x39`, `HunterShotgun_01_12GA`, `gm_magazineWell_12ga_7rnd`, `AA40_12Gauge` + `CBA_*` equivalents) so they work across Vanilla, GM, WS, CUP, NiArms, JCA & NAF weapons.
  * **Rifle Full Red-Tracer Buckshot & 50/50 Hybrid Mix (ALL 4 calibers — 7.62 / 5.45 / 5.56 / 6.5):** `tracersEvery = 1` with 6 bright red-tracer tungsten micro-pellets per shot (clearly visible against daylight sky, lethal vs FPVs up to ~65 m, weak vs armor at 150 m+): `MDU_30Rnd_*_CUAS_Shot` & `MDU_30Rnd_*_CUAS_Mix`.
  * **12-Gauge MZF512 (7Rnd) & AA-40 (20Rnd) C-UAS Suite (5 variants, authentic icons via auto-skipping `mdu_compat_gm` / `mdu_compat_ws`):** Full-choke 12-pellet **Red-Tracer Tungsten Buckshot (`0–85 m`)**, **Airburst Flak 55 m** (14 flak pellets, `50–110 m`), **Airburst Flak 100 m** (16 flak pellets, `95–165 m`), **Heavy Anti-Drone Tracer Slug (`0–250 m`)**, and optional realistic **`FRAG-12` HEDP Anti-UGV Slug (`0–220 m`, disables UGVs & light vehicles, damages APC tires/optics, ineffective vs tank hulls)**.

---

## 5. Drone AI, Swarm/Training Spawner & `fenAIS` Integration

### 11 Platform-Aware AI Playstyles (`mdu_ai.pbo`)
* **`FIXED_WING`** — Dedicated Fixed-Wing UCAV AI (**MQ-9 Reaper, QAV-80 Harpy, XQ-47B UCAV Sentinel, YABHON-R3 / MQ-4A Greyhawk, KH-3A Fenghuang, Pchela-1T**): 100% native plane aerodynamics (never stalls on Swarm Terminal orders!), smart `AA` / `ATGM` / `BOMB` / `GUN` ordnance selection vs air, armor & naval ships, live moving-target **JTAC `LaserTarget`** painting (feeds friendly 40 mm Pike SAL!), `3500 m` AR Visor uplink, **`6 km` SATCOM** Swarm Command reach, and clean Winchester → high-alt Recon/JTAC orbit.
* **`HEAVY_HELI`** — Dedicated Heavy Helicopter UAV AI (**MQ-12 Falcon, CUP AH-6X Unmanned Little Bird**, `sizeOf >= 8`): 100% native helicopter flight physics with **70 mm DAR rocket attack runs** vs infantry/soft targets, **Scalpel ATGMs** vs heavy armor, minigun bursts (`≥ 45 m`), live moving-target JTAC laser designation, and Winchester → high-alt Scout/JTAC climb.
* **`DROPPER`** — Grenade/IED & Heavy 14 kg *Baba Yaga* Bunker-Buster dropper AI (Western Sahara **Tura**, Pelican, Darter): expends real onboard 40mm pylon bombs (`4 → 0` → `SCOUT`), tracks squads sheltering inside buildings (**Building-Hunter roof bombing**), and supports the **`MDU_BUNKER_14KG`** heavy slung 14 kg demolition charge (`SatchelCharge_Remote_Ammo`) that whistles down from `54–66 m` AGL and collapses buildings/bunkers on impact!
* **`AMBUSH`** — Roadside *Zhduchki* sleeper/mine drone: parks silently on the ground (`engineOn false`, **0 noise & 0 RF signature** on RD-1/AR) until hostile troops/vehicles enter its ambush zone (`65–260 m` LOS), then leaps `+12 m` vertically into an immediate `BLITZ` dive!
* **`RELAY`** — High-altitude (`145–190 m` AGL, tagged `RELAY` on LPDA) swarm command coordinator: boosts linked RF drones & AI UAV Operators within `1200 m` with **`1.45×` spot range**, round-robin multi-target distribution, and tighter strike/drop accuracy — shooting down or jamming the Relay degrades the swarm back to organic eyesight!
* **`BLITZ`** — High-speed direct kamikaze intercept (Crocus FPV).
* **`STALKER`** — Low-altitude harassing FPV that orbits cover, performs fake feint lunges, and commits when targets sprint in the open.
* **`SKIRMISH`** — Armed gun-drone combat AI (Western Sahara armed **AP-5 Bustard** `O_UAV_02_lxWS`): orbits at 42–62 m standoff / 16–25 m altitude, firing disciplined aimed bursts and automatically climbing out on Winchester RTB at 0 ammo.
* **`INTERCEPTOR`** — High-altitude (**85–130 m**) Anti-Drone / Anti-Air hunter (~500–650 m air search): uses true **3D velocity-lead interception** against hostile drones, helicopters, and aircraft (high-speed proximity ram-intercept on FPVs, or 5-round lead air-to-air bursts on armed gun-drones).
* **`SCOUT`** — High-altitude spotter relaying enemy contacts to friendly AI drones and UAV Operators within 800 m.
* **`UGV_HUNTER`** — Ground & naval UGV/USV AI: **Stomper RCWS** dual-turret `HMG_127`/`GMG_40mm` switching, unarmed **ED-1D/ED-1E** tool-safe Recon/Escort, and water-safe naval **`CUP_B_Seafox_USV_USMC`** patrol.
* **Realistic Varied Detection Range:** Each AI drone receives an organically varied spot range (`mdu_ai_detectRangeBase = 350 m` ± `mdu_ai_detectVariancePct = 20%` → ~`280–420 m`), and stationary crouched/prone infantry benefit from a subtle ground-stealth reduction.

### 12 Eden 3DEN & Zeus Modules (`mdu_modules.pbo`)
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
   * Triggers a 3D **FOB / C-RAM Air-Raid Klaxon** or **Radar Warning Alarm** (`playSound3D`, balanced **`300 m`** audible carry) + optional JIP-safe flashing red warning beacon when hostile airborne drones enter radius (**`500 m`** default). Respects Fiber-Optic immunity (optional 35% short-range optical/acoustic backup) and stops permanently if destroyed.
9. **`MDU: C-RAM / Anti-Drone Turret AI`**:
   * Upgrades **Praetorian 1C (`B_AAA_System_01_F`)** or any synced AA turret/vehicle (Cheetah, Tigris, ZU-23, HMG) to track micro-UAVs (including `radarTarget=0` Crocus FPVs) at configurable range (**`500 m` default**, adjustable per module & via CBA `mdu_ai_cramDefaultRange`, 50% optical range on Fiber-Optic drones).
   * Enforces a **minimum safe elevation angle (`+5°` default)** to protect friendly base personnel, consumes real onboard magazines (with an optional **`Unlimited Ammunition`** checkbox per module or globally via CBA `mdu_ai_cramUnlimitedAmmo`), plays an optional incoming C-RAM klaxon, and fires 3D-lead bursts with optional **proximity airburst (flak)** puffs. Runs strictly on the turret's owning machine (Dedicated Server / Headless Client locality-safe).
10. **`MDU: AI EW Specialist (Counter-EW)`**:
    * Sync to any AI soldier, EW truck, or `fenAIS_moduleGroup`.
    * Passively direction-finds active hostile Jammer Backpacks (`LOW ≤ 220 m`, `MED ≤ 380 m`, `HIGH Overdrive ≤ 650 m`), Static Jammers (`2.5×` radius), and RF drones — relaying fixes to nearby AI squads via **LAMBS Danger** (or vanilla fallback), enemy UAV Operators/drones (Home-on-Jam), and optional **LAMBS WP artillery** after 12+ seconds of sustained jamming (stops permanently when eliminated).
11. **`MDU: HEL Anti-Drone Laser Turret`**:
    * Sync to any turret, radar vehicle, tripod, remote designator, or `fenAIS_moduleGroup`.
    * Automated **DragonFire / DE M-SHORAD** high-energy optical laser (`700 m` default, `0` ammo, silent) that thermally burns through micro-UAVs and **RF-immune Fiber-Optic drones** (1 target at a time above `+4°`, attenuated by rain/fog, blocked by smoke, with `8 s` capacitor cooldown at `100%` heat). Renders blazing bright IR beams under NVGs + razor-sharp **450 nm electric blue-violet** visible beam & ionization sparks!
12. **`MDU: Anti-Drone Net Barrier`**:
    * Sync to any camouflage net, wire fence, tarp, or custom barrier to enforce physical FPV entanglement & tearing (even if global `mdu_ai_camoNetsBlockDrones` is disabled), or mark specific panels as pre-torn weak points for smart gap-seeking FPVs.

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
| `mdu_detector_maxRange` | `1000` m | Maximum RD-1 radar range with Sensor Backpack / full array (`250–2000 m`) |
| `mdu_detector_soloRange` | `300` m | Solo pocket RD-1 range without squad triangulation or Sensor Backpack (`150–1000 m`) |
| `mdu_detector_triangulation` | `true` | Enable realistic Solo (`300 m` no-bearing) → 2-Man (`350 m` sector) → 3+ Man (`450 m` pinpoint) → Sensor Bag (`1000 m`) tiers (`false` = classic solo pinpoint radar) |
| `mdu_detector_allowCameraIntercept` | `true` | Allow on-demand live PiP camera intercept (`CAM`) |
| `mdu_detector_rightCtrlOnly` | `true` | Ignore `Left Ctrl` so Arma stance adjust is protected |
| `mdu_detector_hudCorner` | `BOTTOM_RIGHT` | Screen corner (`BOTTOM_RIGHT/LEFT`, `TOP_RIGHT/LEFT`) or **`LAYOUT_EDITOR`** (drag in `Esc → Options → Layout`) |
| `mdu_detector_hudScale` | `1.0` | Visual scale multiplier (`0.75–1.50`) |
| `mdu_detector_audioVolume` | `2.2` | 3D beep volume multiplier at `FULL (100%)` (`0.2–5.0`) |
| `mdu_detector_audioDistance` | `22` m | Max 3D audible distance for teammates at `FULL` (`5–50 m`) |
| `mdu_detector_spectrumEnabled` | `true` | Enable MDU EW Spectrum Gun RF scanning |
| `mdu_detector_spectrumRange` | `1600` m | Standard (`STD`) Scanner Antenna range (`ECO/STD/BOOST` = `800/1600/2400 m`, slider `400–3000 m`) |
| `mdu_detector_overrideContactEM` | `true` | Also allow vanilla `hgun_esd_01_F` as MDU Gun outside official Contact campaign missions |
| `mdu_detector_scannerMapMarkers` | `false` | Optional local map/minimap dot on Scanner ping (disabled by default for pure milsim) |
| `mdu_detector_scannerPingDuration` | `60` s | Active RF Ping / AR Visor 3D tag duration (`10–180 s`) on EW strip, MDU AR Visor, and RD-1 Radar IFF |
| `mdu_detector_arRd1Link` | `false` | Optional arcade mode: also show muted unidentified `RF` brackets on close-range (`≤ 300 m`) LOS drones from a solo RD-1 (`false` = AR Visor displays LPDA-tagged drones + off-screen `<`/`>` edge chevrons only) |
| `mdu_detector_arRfOverlay` | `true` | Render realistic uncertain cyan RF probability halos (`±2.6°` Sensor Bag / `±5.5°` LPDA, zero free IFF) & pulsing magenta enemy Jammer ESM waves on `MDU_Goggles_AR` when paired with a Sensor Backpack or EW Gun LPDA Scanner |
| `mdu_detector_arShareMode` | `SIDE` | Share Scanner Antenna 3D AR tags with: `SIDE` (Friendly Team, default), `GROUP` (Squad Only), or `SELF` |
| `mdu_detector_arShareRange` | `500` m | Maximum datalink range (`100–1500 m`) from a solo Spotter for shared 3D AR tags |
| `mdu_detector_sensorTagDuration` | `300` s | Extended Scanner AR tag duration (`60–600 s`, 5 min default) when wearing / within 100 m of an MDU Sensor Backpack |
| `mdu_detector_sensorShareRange` | `1500` m | Extended team AR share range (`500–3000 m`) when wearing / within 100 m of an MDU Sensor Backpack |
| `mdu_detector_sensorTagVehicles` | `true` | Allow Sensor Backpack spotters to also scan & AR-tag active enemy helicopters, aircraft & vehicles |
| `mdu_detector_jammerEsm` | `true` | Enable two-way Jammer ESM detection (RD-1 + LPDA Scanner detect active enemy jammers at `2.5×`–`3.25×` jam radius) |

### 4 & 5. Jammer, Anti-Drone Gun & Hijacking
| CBA Variable | Default | Description |
|---|---|---|
| `mdu_jammer_enabled` | `true` | Master toggle for Jammer system |
| `mdu_jammer_lowRange` / `medRange` / `highRange` | `50` / `100` / `200` m | Jammer Backpack bubble radii (`LOW / MED / HIGH OVERDRIVE`) |
| `mdu_jammer_batteryMinutesMed` | `3.0` min | Battery duration on `MED` (`LOW` = ~6 min, `HIGH OVERDRIVE` = ~1 min) |
| `mdu_jammer_affectFriendly` | `true` | Broadband jamming also disrupts friendly RF drones (and friendly `@LT_TRE` radios) inside the bubble |
| `mdu_jammer_treInterference` | `true` | Active Jammer Backpacks & EW Gun EMP distort nearby `@LT_TRE` / ACRE2 radio voices during speech (0% constant static; 0 hard dependencies) |
| `mdu_jammer_gunRange` | `400` m | Standard (`STD`) EMP Jammer Antenna range (`ECO/STD/BOOST` = `200/400/600 m`) |
| `mdu_jammer_gunCone` | `10`° | Directional aim half-angle (per side) for **all** MDU EW Gun antennas (`4–35°`, default `20°` total cone) |
| `mdu_jammer_gunTimeToJam` | `2.2` s | Seconds of continuous EMP beam needed to knock down a drone (`0.5–8.0 s`) |
| `mdu_jammer_defaultEffect` | `IMPACT` | Admin choice for jammed drone crash behavior: `IMPACT` (Natural Impact — armed FPVs detonate on ground crash, normal UAVs land dead) or `CRASH` (Safe Disarm — all jammed drones fall without exploding) |
| `mdu_jammer_reloadThreshold` | `50` % | Devices can only be reloaded below this charge percentage (`10–99%`) |
| `mdu_jammer_gunUnlimitedBattery` | `false` | Optional unlimited battery for handheld MDU EW Spectrum Gun (shows green `INF` when enabled) |
| `mdu_jammer_bagUnlimitedBattery` | `false` | Optional unlimited battery for equipped MDU Jammer Backpacks (shows green `INF` when enabled) |
| `mdu_jammer_cuasRange` | `1000` m | Maximum optical lock-on range (`150–1500 m`) for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasMinRange` | `30` m | Minimum optical lock-on range (`15–100 m`) for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasLockTime` | `1.35` s | Seconds of optical tracking required to achieve lock (`0.4–4.0 s`) |
| `mdu_jammer_cuasRequireLock` | `false` | Require 100% optical lock before firing `MDU_Launcher_CUAS` (`false` = straight dumbfire allowed; `true` = blocks LMB until locked) |
| `mdu_jammer_cuasArPreLock` | `true` | Allow rapid (`0.25 s`) hip-fire AR datalink pre-lock onto Scanner-tagged drones when wearing MDU AR Visor + loaded CLU battery |
| `mdu_jammer_cuasShotsPerBattery` | `5` | Optically guided launches per `MDU_Battery` / `ACE_UAVBattery` in the C-UAS Launcher CLU (`1–10`, default 5 = `20%` per guided launch; dumbfire uses `0%`) |
| `mdu_jammer_cuasUnlimitedBattery` | `false` | Optional unlimited CLU battery for `MDU_Launcher_CUAS` |
| `mdu_jammer_cuasEmpRadius` | `100` m | Wide-area RF EMP shutdown blast radius (`30–250 m`) for `MDU_Mag_CUAS_EMP` anti-swarm canister |
| `mdu_jammer_laserVisMode` | `1` *(Hybrid)* | Naked-eye laser beam visibility: `0` = IR-Only + Target Sparks, `1` = Subtle Visible + Bright IR, `2` = Full Visible 2035 *(NVG/IR beam ALWAYS renders brightly!)* |
| `mdu_jammer_dazzlerColor` | `VIOLET` | Laser wavelength aesthetic for Handheld Dazzler (`450.0` vs `532.0` LCD & PvP glare): `VIOLET` (450 nm Electric Blue-Violet, default) or `GREEN` (532 nm *Glare MOUT* Emerald) |
| `mdu_jammer_dazzlerRange` | `300` m | Standard (`STD`) Optical Laser Dazzler range (`ECO/STD/BOOST` = `150/300/450 m`) |
| `mdu_jammer_dazzlerCanKill` | `true` | Allow sustained close-range (`≤ 180 m`, `3.5 s`) Dazzler sensor burnout (`false` = strictly non-lethal 2025 camera blinding) |
| `mdu_jammer_dazzlerBlindInfantry` | `true` | Allow the Optical Laser Dazzler's expanding light-field cone (`≤ 100 m`) to temporarily blind/suppress hostile infantry & PvP players facing the beam |
| `mdu_jammer_netRange` | `35` m | Maximum effective reach (`15–50 m`) for the disposable twist-to-fire `MDU_NetLauncher_Tube` anti-drone Kevlar net (catches RF & Fiber-Optic FPVs) |
| `mdu_jammer_pikeMaxRange` | `2000` m | Maximum Semi-Active Laser (SAL) acquisition range (`400–2500 m`) for the 40mm UGL-fired `MDU_1Rnd_40mm_Pike_SAL` mini-missile |
| `mdu_jammer_drone40JamDuration` | `95` s | Micro-battery endurance (`30–300 s`) for a tube-launched `MDU_1Rnd_40mm_Drone40_Jammer` airborne 65 m RF jamming drone |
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
| `mdu_ai_scoutAlertRange` | `800` m | Relay radius for `SCOUT` spotter drones & LAMBS squads |
| `mdu_ai_scoutArUplink` | `true` | Friendly `SCOUT` drones push spotted hostiles straight onto teammates' MDU AR Visors (`1500 m`) |
| `mdu_ai_lambsIntegration` | `true` | Zero-dependency **LAMBS Danger** radio intel sharing for MDU Scout drones & AI EW Specialists |
| `mdu_ai_lambsArtillery` | `true` | Allow Scout drones & AI EW Specialists to request **LAMBS WP artillery** on confirmed targets (`90 s` side cooldown) |
| `mdu_ai_cramDefaultRange` | `500` m | Default engagement range (`200–2500 m`) for C-RAM / Anti-Drone turrets & vehicles (overridable per module) |
| `mdu_ai_cramUnlimitedAmmo` | `false` | Optional global unlimited ammunition for C-RAM / Anti-Drone turrets (also toggleable per module) |
| `mdu_ai_laserTurretRange` | `700` m | Default engagement range (`250–1500 m`) for automated HEL Anti-Drone Laser Turrets (overridable per module) |
| `mdu_ai_groundReveal` | `true` | Allows nearby hostile ground AI & vehicles (`140–220 m` with clear LOS) to spot active attacking MDU drones and return fire (`knowsAbout 2.2–3.0`) |
| `mdu_ai_debugChat` | `false` | Diagnostic chat logs for testing in Eden |

---

## 7. Mission Design Best Practice
* **Spawn Distance ≥ 1100–1200 m:** Because the RD-1 Detector spots RF drones up to `1000 m` (and the Scanner Antenna up to `1200–1800 m`), spawn enemy drones at least `1150 m` outside the player area (via `fenAIS_moduleCreateLocation` radius `1500 m` or `MDU: Drone Swarm / Training Spawner` default `1150 m`) so contacts fly onto radar naturally instead of popping in.
