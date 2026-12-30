<div align="center">

# Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

**Modular Electronic Warfare (EW) & Counter-UAS Mod for Arma 3**

[![Audit & Build CI](https://github.com/maxwassing/MaxwasDroneUtilities/actions/workflows/ci.yml/badge.svg)](https://github.com/maxwassing/MaxwasDroneUtilities/actions/workflows/ci.yml)
![Arma 3](https://img.shields.io/badge/Arma%203-2.06%2B-3b5998?style=flat)
![CBA_A3](https://img.shields.io/badge/Requires-CBA__A3-2e7d32?style=flat)
![Footprint](https://img.shields.io/badge/Custom%203D%20Assets-Zero-455a64?style=flat)
![AI-Assisted & MP Audited](.github/assets/ai-assisted-badge.svg)

*Lightweight, asset-free Counter-UAS tools built for Dedicated Servers, Headless Clients, and large-scale clan operations.*

**[Full Reference Manual (MANUAL.md)](MANUAL.md)** · **[Features](#-key-capabilities)** · **[Modules & fenAIS](#-eden-3den-zeus--fenais-modules)** · **[MP / HC Locality](#-multiplayer-locality--transparency)** · **[Installation](#-installation)**

</div>

---

## Overview

**Maxwa's Drone Utilities (MDU)** adds realistic, modular Counter-UAS and drone gameplay to Arma 3 **without adding heavy custom 3D models, textures, or physics overhauls**. Every component reuses native Arma 3 / Contact assets and lightweight scripts engineered for zero RPT spam, Dedicated Server performance, and conflict-free compatibility with modern clan modpacks (**CBA3, ACE3, ArmaFPV Crocus, Western Sahara, KVN Fiber-Optic, JSRS 2025, DUI Squad Radar, and `fenAIS`**).

---

## Modular Addon Architecture

Drop optional `.pbo` files cleanly if a community only wants specific subsystems (e.g., Detector-only):

| Addon PBO | Required | Role |
|---|---|---|
| `mdu_core.pbo` | **Yes** | RF/UGV/Fiber-Optic classification, CBA Addon Options, AI fuel keeper (`mdu_core_keepAiFueled`), and strict `CfgRemoteExec` helpers. |
| `mdu_detector.pbo` | **Yes** | **RD-1 Drone Detector** (rotating MW2-style `ARC` / `360` / `N-UP` radar HUD, 3-level 3D teammate-audible beeps, on-demand 16:9 analog PiP `CAM` intercept), **MDU C-UAS AR Visor** (`MDU_Goggles_AR` / `_Blk` tactical 3D AR eyewear), and **Static FOB Drone Alarm / Siren**. |
| `mdu_jammer.pbo` | Optional | Dedicated **`MDU EW Spectrum Gun`** (`MDU_EW_Gun`) with 3 named antennas (`Scanner 1600m`, `EMP Jammer 400m`, `Hijack 400m`), 4 **RF Jammer Backpacks** (`50 / 100 / 200 m`), **`MDU C-UAS Interceptor Launcher`** (`30–1000 m` optical lock), **6 pure-config C-UAS Anti-Drone Rifle Magazines** (AK/STANAG/MX), docked single-corner EW HUD, and **`MDU All-in-One EW Crate`**. |
| `mdu_hijack.pbo` | Optional | MP/HC-safe enemy RF drone & UGV capture — kills enemy AI, swaps crew side, preserves flight momentum, and auto-links your UAV Terminal for manual flight & map waypoints. |
| `mdu_ai.pbo` | Optional | **7 Drone AI playstyles** (`DROPPER` with physical onboard pylon bomb release on Western Sahara Tura, `BLITZ`, `STALKER`, `SKIRMISH`, `INTERCEPTOR`, `SCOUT`, `UGV_HUNTER`), **C-RAM / Anti-Drone Turret AI**, AI UAV Operator, and **Swarm / Safe Training Spawner**. |
| `mdu_modules.pbo` | Optional | **9 Eden 3DEN & Zeus Modules** with native **`fenAIS`** (`fenAIS_moduleCreateLocation` & `fenAIS_moduleGroup`) integration. |
| `mdu_compat_gm.pbo` / `mdu_compat_ws.pbo` | Auto | Auto-skipping (`skipWhenMissingDependencies = 1`) visual compat patches that apply authentic **GM MZF512** 7-shell icons/models and **WS AA-40** drum icons whenever GM or Western Sahara are loaded (0 dependencies when absent). |

---

## Key Capabilities

### 1. Detection & Early Warning
* **RD-1 Drone Detector (`MDU_DroneDetector`):** Rotating MW2-style semicircle radar (plus `360°` & `N-UP` modes), 3 range rings, **Full / Half / Off** heavy industrial 3D proximity beeps heard by nearby teammates even with HUD closed, and on-demand live PiP camera feed (`CAM`).
* **Static FOB Drone Alarm / Siren (`MDU_Module_DroneAlarm`):** Sync to any loudspeaker (`Land_Loudspeakers_F`), antenna tower, or vehicle. Sounds a 3D FOB/C-RAM klaxon (realistic **850 m** audible carry with natural rolloff) with a JIP-safe flashing red warning strobe, and shuts down permanently if destroyed.

### 2. Electronic Warfare (`MDU EW Spectrum Gun`, MDU AR Visor & Jammer Backpacks)
* **Dedicated `MDU_EW_Gun`:** Leaves vanilla Contact DLC `hgun_esd_01_F` untouched, strips Contact's floating scrollable RF UI (`RscWeaponEmpty`) and tilted ADS screen (`optics = 0`) for crisp straight-forward pistol aiming. Swap carried antennas via scroll wheel with Arma's native hand animation (`GestureChangeAntenna`), scale range & power live via `Page Up` / `Page Down` (`ECO` / `STD` / `BOOST`), and reload with `R` (`< 50%` charge) using `MDU_Battery` or `ACE_UAVBattery`.
  * **Scanner Antenna (`800 / 1600 / 2400 m`) + `MDU C-UAS AR Visor` (`MDU_Goggles_AR` / `MDU_Goggles_AR_Blk`):** Passively sweeps RF frequencies & bearings (`RF 442 MHz | NW ~280m`). **Click `LMB`** to actively interrogate & tag the drone for **`60 s`** (CBA adjustable) — decoding color-coded **Alliance + Exact Drone Model, Distance, Altitude & Speed**, upgrading your **RD-1 Radar** with zero-jitter IFF, and (when wearing the optional **MDU C-UAS AR Visor**) projecting a **3D AR target diamond** onto the drone that stays visible even after switching back to your shotgun or rifle! *(Zero map markers by default for pure milsim; hold `LMB >= 0.85 s` for live PiP `CAM`.)*
  * **EMP Jammer Antenna (`200 / 400 / 600 m`):** 10° half-angle directional EMP cone (CBA adjustable) with `FALL` (disarmed dead drop) or `BOOM` (mid-air overload) modes.
  * **Hijack Antenna (`200 / 400 / 600 m`):** Captures enemy RF drones/UGVs to your side and auto-links your UAV Terminal.
* **RF Jammer Backpacks (`LOW 50 m / ~6 min` · `MED 100 m / ~3 min` · `HIGH Overdrive 200 m / ~1 min`):** Unified EW battery & status strips dock cleanly beneath the radar in one screen corner.

### 3. Hard-Kill Counter-UAS Infantry Weapons (`mdu_jammer.pbo`)
* **MDU C-UAS Interceptor Launcher (`MDU_Launcher_CUAS` + 3 Specialized Optical Canisters):** Reuses Arma's compact Titan Compact 3D model (0 custom `.p3d` assets). Realistic **optics-only CLU** (`cameraView == "GUNNER"`) powered by an **`MDU_Battery` / `ACE_UAVBattery`** (load via `Right Ctrl + R` or Scroll/ACE; default **5 guided shots per battery**, dumbfire costs `0%`): draws the **3D optical tracking/lock box** (`TRK %` → emerald `LOCK`) strictly inside the launcher sight — never in bare-eye hipfire! Features Stinger tones, optional **`Require Optical Lock to Fire`** CBA setting (`false` by default), **soft-launch pop-up (`+8.5°`)**, physical **G-limited turn rates (`95–115°/s`)**, **±70° forward seeker gimbal cone**, and **`0.65 s` in-flight optical LOS loss**. Tracks **any airborne drone** — including cold `irTarget=0` **Crocus FPVs**, **Tura**, **AP-5**, **Darter**, **Falcon**, and **Fiber-Optic drones**:
  * **`MDU_Mag_CUAS_Micro` (`mass = 28`):** Agile **5.5 m proximity airburst flak** interceptor for single drones/UAVs (including Fiber-Optic), with low ground splash for clan balance.
  * **`MDU_Mag_CUAS_EMP` (`mass = 50`):** Heavy non-lethal **100 m Wide-Area Anti-Swarm RF EMP-Pulse Canister** *(CBA adjustable `30–250 m`)* — emits a massive 3D EMP shockwave + blue electrical burst, dropping entire spread-out RF drone swarms cleanly in safe `FALL` mode (respects Fiber-Optic RF-immunity except `< 2.5 m` direct kinetic hit, and respects `mdu_jammer_affectFriendly`).
  * **`MDU_Mag_CUAS_Swarm` (`mass = 45`):** Heavy **18 m Triple-Burst Swarm-Flak Canister** — clears tight clustered FPV/UAV swarms (RF & Fiber-Optic) with a kinetic triple-burst proximity flak cloud.
* **Pure-Config Anti-Drone Full Red-Tracer Buckshot & 12GA Airburst Flak Ammunition (0 scripts, 0 weapon overrides!):** Works automatically on Vanilla, GM, WS, CUP, NiArms, JCA, and NAF rifles & shotguns (C7/C8/HK416/AKM/AK-74/MX/MZF512/AA-40/Kozlice) via native `CfgMagazineWells` & C++ `submunitionAmmo`:
  * **Rifle Full Red-Tracer Buckshot & 50/50 Hybrid Mix (all 4 calibers — 7.62 / 5.45 / 5.56 / 6.5):** `tracersEvery = 1` with 6 bright red-tracer tungsten micro-pellets per shot (clearly visible against daylight sky; lethal vs FPVs to ~65 m, weak vs armor at 150 m+): `MDU_30Rnd_*_CUAS_Shot` & `MDU_30Rnd_*_CUAS_Mix`.
  * **12-Gauge MZF512 & AA-40 Anti-Drone Suite (4 specialized red-tracer variants!):** Tight `1.15°` full-choke 12-pellet **Tungsten Buckshot** (`0–85 m`), **Airburst Flak 55 m** (14 flak pellets, `50–110 m`), **Long-Range Airburst Flak 100 m** (16 flak pellets, `95–165 m`), and **Heavy Anti-Drone Tracer Slug** (`0–250 m`).

### 4. Counter-UAS Turrets & Smart Drone AI
* **C-RAM / Anti-Drone Turret AI (`MDU_Module_CRAM`):** Upgrades **Praetorian 1C (`B_AAA_System_01_F`)** — which lacks a `VisualSensor` in vanilla Arma and ignores `radarTarget=0` Crocus FPVs — and any synced AA turret/vehicle (Cheetah, Tigris, ZU-23, HMG) to track micro-UAVs at configurable range (**`1000 m` default**, 50% optical range on Fiber-Optic), enforce a **safe minimum firing elevation (`+5°`)**, consume real onboard ammo (with optional **Unlimited Ammo** per module or via CBA), sound an incoming klaxon, and fire 3D-lead bursts with optional **proximity airburst flak**.
* **7 Autonomous Drone AI Styles:**
  * `DROPPER` — Physically activates & expends real onboard pylon bombs on Western Sahara **Tura** (`Bomb_40mm_HE_lxWS`, `4 → 0` → switches to `SCOUT`; falls back to scripted grenades on unarmed quadcopters).
  * `BLITZ` — Aggressive direct intercept, overshoot recovery, and **building breach strikes** (if targets hide inside a building, slams into the exterior wall/roof and detonates — progressively collapsing buildings with `Crocus AT`!).
  * `STALKER` — Menacing low-altitude rotor-physics orbit with peek-hovers, sweeping fly-by feints, and **32–58 s patient cover loitering** outside buildings & forests waiting for exposure. Both styles use **5-ray 3D obstacle slalom** and **24 m Boids anti-chain-reaction swarm separation + target deconfliction**.
  * `SKIRMISH` — Armed gun-drone standoff bursts (armed AP-5 Bustard, MQ-12 Falcon).
  * `INTERCEPTOR` — High-altitude (`85–130 m`) 3D-lead anti-drone & anti-helicopter hunter.
  * `SCOUT` — High-altitude spotter relaying enemy coordinates to nearby AI drones & UAV Operators across Server/HC.
  * `UGV_HUNTER` — Ground patrol, flanking, and turret engagement for armed/unarmed UGVs.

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
| `LMB` *(holding EW Gun)* | Scanner: Lock PiP `CAM` · EMP: Jam Drone · Hijack: Capture Drone |
| `Page Up` / `Page Down` *(EW Gun)* | Scale EW Gun Range & Drain (`ECO` / `STD` / `BOOST`) |
| `R` *(holding EW Gun)* | Reload EW Gun Battery (`< 50%`) |
| Scroll Wheel *(holding EW Gun)* | Swap MDU Antenna · Toggle `FALL / BOOM` Jam Effect |

> See **[MANUAL.md](MANUAL.md)** for the full CBA Addon Options reference, exact battery drain table, crate classnames, and mission-making guide.

---

## Eden 3DEN, Zeus & `fenAIS` Modules

All **9 modules** appear under **Systems (F5) → Modules → Maxwa's Drone Utilities** and in **Zeus**:

| Module | Purpose | `fenAIS` Native |
|---|---|---|
| `MDU: Give EW / Detector Gear` | Supply units, vehicles, or crates with RD-1, EW Gun, antennas & Jammer Backpack | — |
| `MDU: Set Fiber-Optic (RF Immune)` | Make synced drones immune to RF radar, jamming, and hijacking | `fenAIS_moduleGroup` |
| `MDU: Configure Custom RF Drone` | Register any custom vehicle as an MDU RF drone with custom category/frequency | `fenAIS_moduleGroup` |
| `MDU: Vehicle / Static RF Jammer` | Turn any vehicle, tower, or position into an active RF jamming bubble | `fenAIS_moduleGroup` |
| `MDU: Static Drone Alarm / Siren` | Turn any loudspeaker, antenna tower, or vehicle into a FOB early warning alarm | `fenAIS_moduleGroup` |
| `MDU: Assign Drone AI` | Assign any of the 7 AI playstyles (`DROPPER`, `BLITZ`, `STALKER`, `SKIRMISH`, `INTERCEPTOR`, `SCOUT`, `UGV_HUNTER`) | `fenAIS_moduleGroup` |
| `MDU: AI UAV Operator` | Turn AI soldiers into cover-hugging drone operators who launch waves until killed | `fenAIS_moduleGroup` |
| `MDU: C-RAM / Anti-Drone Turret AI` | Upgrade Praetorian 1C or any AA turret/vehicle with micro-UAV tracking & airburst flak | `fenAIS_moduleGroup` |
| `MDU: Drone Swarm / Training Spawner` | Launch inbound combat swarms (`≥ 1150 m` outside radar) or safe auto-respawning training drones | `fenAIS_moduleCreateLocation` |

---

## Multiplayer Locality & Transparency

> **AI-Assisted Development:** This project is built with AI assistance and explicitly audited and tested against real Arma 3 Dedicated Server & Headless Client constraints.

* **Strict `CfgRemoteExec` Whitelisting:** Every `remoteExecCall` targets an explicitly registered `MDU_fnc_*` function in `CfgRemoteExec` without overriding global server `mode` or `jip` policies (safe on strict `mode = 1` clan servers). Zero raw engine commands are ever remote-executed.
* **Headless Client (`HC`) Offloading:** Drone AI (`MDU_fnc_startDroneAI`), UAV Operators (`MDU_fnc_startUAVOperator`), and C-RAM Turret AI (`MDU_fnc_startCramAI`) execute strictly on the machine where the unit is **local** — offloading AI CPU automatically onto Headless Clients and cleanly handing off loops on Zeus/HC ownership transfers.
* **Async Ownership Safety:** Server-side hijacking pulls remote HC crew groups to the server (`setGroupOwner 2`), waits for crew removal (`crew == []`) and async `setOwner 2` locality transfer (`CBA_fnc_waitUntilAndExecute`) before inserting friendly UAV crew and running `AL` restoration commands, and jammed crash-tumbles seamlessly hand off if UAV ownership bounces back after operator disconnect.
* **Zero Multi-Client Sound Stacking:** Server-side FOB alarms play `playSound3D` (`EG`) once from the server; client flashing lights and scanner map dots run locally (`createVehicleLocal` / `createMarkerLocal`) and are 100% JIP-safe.
* **Automated Live Multi-Machine Verification:** Verified with a 7-stage static/locality audit (`tests/audit_mod.py`), a real headless `arma3server_x64.exe` 15-test VR smoke suite (`tests/smoke_test_server.py`), and a **[Shakedown](https://github.com/casvanluijtelaar/shakedown)** live multi-machine test suite (`tests/shakedown/`) covering Singleplayer, Dedicated Server + 2 Game Clients + Headless Client (`hc1`) + Late JIP (`p3`) with ACE3, Western Sahara, Crocus FPV, and full clan modpacks — verified 0 script errors across all 5 machines.

---

## Installation

### Players & Clan Servers (Arma3Sync / Arma 3 Launcher)
**No Python or external tools are required.** All 19 synthesized `.wav` audio files, configs, UI layouts, and scripts are packed into the 8 `.pbo` archives (~1.15 MB total, including 2 auto-skipping GM/WS compat PBOs).

1. Download or build `@MaxwasDroneUtilities` containing `addons/*.pbo` and `mod.cpp`.
2. Load `@MaxwasDroneUtilities` together with `@CBA_A3` (both server & clients).

### Building & Verifying from Source (Developers)
```powershell
# Synthesize all 19 .wav audio assets, validate configs/SQF, and pack all 6 .pbo archives
python build.py

# 7-stage static SQF, CfgFunctions, XML-safety, WAV, fenAIS, PBO SHA-256 & MP/HC Locality audit
python tests/audit_mod.py

# Real headless Arma 3 Dedicated Server 15-test VR smoke test (requires local Arma 3 + CBA_A3)
python tests/smoke_test_server.py

# Live Multi-Machine Shakedown Tests (Singleplayer, Dedicated + 2 Clients + HC + JIP, ACE3/WS/Crocus/Full Modpack)
# Create a local shakedown.local.toml (gitignored) with your Arma 3 & mod paths, then:
shakedown run --setup sp
shakedown run --setup dedicated
shakedown run --setup dedicated-ws
```

---

## Roadmap

* **Team / Squad Scanner Datalink (Optional):** Share active Scanner Antenna RF Pings with friendly teammates' RD-1 Radars & minimaps (configurable via CBA) for coordinated spotter-to-shotgunner drone defense.
* **Mobile Counter-UAS Radar / EMP Vehicle:** Dedicated vehicle/radar system capable of passive wide-area drone tracking and firing a directional or 360° **EMP shockwave blast** (with cooldown and 3D audio) against incoming swarms.
* **Impact-Detonation Jamming Mode:** Optional 3rd jam effect alongside `FALL` (disarmed dead drop) and `BOOM` (mid-air overload), where jammed FPV kamikaze drones fall uncontrolled and detonate realistically on hard ground impact (or occasionally remain UXO).
