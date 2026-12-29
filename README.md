# Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

![AI-Assisted & MP Audited](.github/assets/ai-assisted-badge.svg)

Modular Electronic Warfare (EW) & Counter-UAS utilities mod for **Arma 3**, designed from the ground up for dedicated-server stability, Headless Client (HC) locality safety, zero RPT spam, and conflict-free compatibility with CBA3, ACE3, Contact/Enoch, ArmaFPV (Crocus), Western Sahara (Tura / AP-5 Bustard), KVN Fiber-Optic drones, DUI Squad Radar, and `fenAIS`.

> **Transparency Note:** This mod is developed with AI assistance and explicitly audited against Arma 3 Dedicated Server / Headless Client / JIP **locality rules** (`AL/EG`, strict `CfgRemoteExec` whitelisting without overriding server policy, async `setOwner` handoffs, and automated `arma3server_x64` live verification).

> **Full Reference Manual:** See **[MANUAL.md](MANUAL.md)** (English) or **[HANDLEIDING.md](HANDLEIDING.md)** (Dutch) for every control, CBA setting, battery duration, crate item, and Eden/Zeus/`fenAIS` workflow.

---

## Installation (Players & Arma3Sync)

**Players and servers do NOT need Python.** All 19 synthesized `.wav` audio files, UI layouts, items, and scripts are already packed inside the 6 `.pbo` archives in `addons\`.

1. Load `@MaxwasDroneUtilities` alongside `@CBA_A3` in **Arma3Sync** or the Arma 3 Launcher.
2. Optional modules (`mdu_jammer.pbo`, `mdu_hijack.pbo`, `mdu_ai.pbo`) can be dropped cleanly if a server only wants the detector (`mdu_core.pbo` + `mdu_detector.pbo`).

---

## Key Features & Modular Architecture (`src/`)

* **`mdu_core`** *(required)* — Shared RF drone/UGV classification, Fiber-Optic immunity, CBA Addon Options, built-in server AI drone battery/fuel keeper (`mdu_core_keepAiFueled`), MP/HC-safe `CfgRemoteExec` helpers, and **100% client-side 3D Drone Acoustic Buzz Enhancer** (0% server CPU, local `say3D` speed-modulated pitch across all mods including JSRS & Fiber-Optic drones).
* **`mdu_detector`** — Compact rotating MW2-style semicircle drone radar (`ARC` / `360` / `N-UP`), 3-level 3D audio alerts (**Full 100% / Half 50% / Off**, audible to teammates even when HUD is closed), on-demand 16:9 analog PiP live video intercept (`CAM`), and **Static FOB Drone Alarm / Early Warning Siren** (3D C-RAM/Radar klaxon + JIP-safe flashing red warning strobe).
* **`mdu_jammer`** *(optional)* —
  * Dedicated **`MDU EW Spectrum Gun`** (`MDU_EW_Gun`, leaves vanilla Contact DLC intact) with **3 named MDU antennas** (`MDU Scanner 1200m`, `MDU EMP Jammer 400m`, `MDU Hijack 400m`), scroll-wheel antenna swapping with native hand animation, **10° half-angle directional aim cone** (configurable via CBA), live **`Page Up` / `Page Down`** range & battery scaling (`ECO / STD / BOOST`), and unique 3D sounds per antenna & power level.
  * **Scanner Antenna upgrades:** live 3D telemetry (altitude AGL, closing/receding speed & heading), point-and-click PiP `CAM` lock up to 1800 m, and clean silent temporary map/minimap dots (zero popup spam, toggleable via CBA).
  * **RF Jammer Backpacks** (4 antenna-bag camos: `LOW 50m / ~6 min`, `MED 100m / ~3 min`, `HIGH Overdrive 200m / ~1 min`), unified single-corner EW HUD docked directly below the radar, and the **`MDU All-in-One EW Crate`** (`MDU_Box_EW`).
* **`mdu_hijack`** *(optional)* — MP-safe server-side enemy RF drone & UGV capture (stops enemy AI, swaps crew side, preserves flight, auto-links UAV Terminal for manual flight + map waypoints).
* **`mdu_ai`** *(optional)* — 7 specialized drone/UGV playstyles (`DROPPER` with real physical onboard pylon bomb release on Western Sahara Tura, `BLITZ`, `STALKER`, `SKIRMISH` armed gun-drone, `INTERCEPTOR` high-altitude 3D-lead anti-drone/anti-air, `SCOUT` target relay, `UGV_HUNTER`), **C-RAM / Anti-Drone Turret AI** (upgrades Praetorian 1C & AA turrets to track `radarTarget=0` Crocus FPVs with safe elevation floor, incoming klaxon & proximity airburst flak), AI UAV Operator, and **Drone Swarm (≥ 1150 m) / Safe Training Spawner**.
* **`mdu_modules`** — **9 Eden 3DEN & Zeus modules** with **native `fenAIS` integration** (`fenAIS_moduleCreateLocation` & `fenAIS_moduleGroup`) and Headless Client locality offloading.

---

## Building & Automated Verification (Developers)

```powershell
# Synthesize all 19 .wav sounds, audit configs/SQF, and pack all 6 .pbo archives
python build.py

# 7-stage static SQF, CfgFunctions, XML-safety, audio, fenAIS escaping, PBO SHA-256 & MP/HC Locality/CfgRemoteExec audit (also runs in GitHub Actions CI)
python tests/audit_mod.py

# Real headless Arma 3 Dedicated Server VR smoke test (13 live in-engine assertions including Praetorian C-RAM & Static Alarm + 0 RPT warnings check)
python tests/smoke_test_server.py
```
*(Close Arma 3 before running `build.py` so `.pbo` files in `addons\` are not file-locked.)*

---

## Roadmap / Future Ideas

* **Mobile Counter-UAS Radar / EMP Vehicle:** Armored vehicle or truck equipped with a rotating radar dish capable of passive drone detection and firing a high-power directional or 360° **EMP blast** (with cooldown and 3D shockwave audio) to clear incoming drone swarms.
* **Impact-Detonation Jamming Mode (Clan Realism Option):** Optional 3rd jam effect alongside `FALL` (safe dead drop) and `BOOM` (mid-air overload) where jammed FPV kamikaze drones fall uncontrolled and detonate realistically upon hard ground impact (or occasionally remain UXO).
