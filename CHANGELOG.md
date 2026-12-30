# Changelog — Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

All notable additions, balance changes, and **removed features** are tracked here so players and clan admins have full transparency across updates.

---

## Unreleased / Latest

### Added
* **MDU Sensor / Data-Relay Backpack (`MDU_Sensor_Bag_Black`, `_WDL`, `_MTP`, `_EAF` — `5×` each in `MDU_Box_EW`):** Dedicated radio/DF relay pack (`B_RadioBag_01_*` base, zero custom 3D assets) that upgrades RD-1 to **`1000 m` pinpoint DF radar** (for wearer AND teammates within `100 m`), cuts Scanner hold time (`2.2 s` solo → **`1.0 s`**), extends shared 3D AR tags (`60 s` → **`300 s` / 5 min**, `500 m` → **`1500 m`**), and enables **enemy helicopter, aircraft & active vehicle tagging** (`mdu_detector_sensorTagVehicles = true`).
* **Realistic `300 m` Solo Pocket RD-1 (*Tsukorok + Chuika*) + 1 / 2 / 3+ Squad Triangulation (Fixed HUD Size):**
  * **Solo (`SOLO`):** `300 m` RF proximity detector with 3D beeps, signal-strength warning rings, and live PiP `CAM` — no free compass bearing on untagged drones (Scanner-tagged contacts still plot as pinpoint IFF diamonds).
  * **2 Spaced Operators (`TRI-2`, `12–180 m` apart):** `350 m` range with 45° directional sector markers.
  * **3+ Spaced Operators (`TRI-3+`, `12–180 m` apart):** `450 m` range with full pinpoint 2D blips.
  * **Sensor Backpack (`ARR`, wearer or within `100 m`):** `1000 m` pinpoint radar array. HUD stays an identical fixed 312 px size across every tier (never resizes or jumps!).
* **`SMART / REACTIVE` Jammer Backpack Mode (Synergy with RD-1):** When carrying both a Jammer Backpack and RD-1, `Right Ctrl + J` cycles **`OFF → SMART (Auto-Reactive) → ON (Manual) → OFF`**. `SMART` standby uses only **`0.10×`** battery drain (~30 min/battery), emits zero hum/noise, and automatically triggers a `14 s` jamming burst whenever RD-1 spots a hostile RF drone within `(selectedJamRange + 20 m)`.
* **Native `@LT_TRE` / ACRE2 Radio Voice Interference (`mdu_jammer_treInterference = true`):** Active Jammer Backpacks (`12 W` LOW / `45 W` MED / `180 W` HIGH) and active EW Gun EMP beams (`18 / 35 / 65 W`) integrate natively with `@LT_TRE` (`tre_api_fnc_addJammer` / `removeJammer`, zero hard dependencies) to realistically distort radio voices ONLY during speech (0% constant background static!). Nearby active Overdrive jammers (`≤ 45 m`) also induce live `RF NOISE!` jitter & PiP static on RD-1 screens.
* **Arma 3 Native Layout Editor Support (`CfgUIGrids` `grid_MDU_HUD`):** Select **`Arma Layout Editor`** under CBA `HUD Screen Position` (`mdu_detector_hudCorner`), then drag **`MDU Drone Detector & EW HUD`** anywhere in `Esc → Options → Layout`.
* **Live Hipfire 3D Pistol LCD Tracking (`Muzzle_1..9`):** `MDU_EW_Gun` now dynamically tracks target frequency on `#EM_SelMin`/`#EM_SelMax` and rotates the pistol's built-in directional compass needle (`Muzzle_8`) toward the aimed or nearest RF drone in hipfire.
* **Shared 3D AR Vision Tags (`500 m` Friendly Team Datalink / `1500 m` with Sensor Backpack):** Completing a Scanner Antenna scan (`LMB`) shares the 3D AR target diamond with friendly teammates wearing an **MDU C-UAS AR Visor** (`MDU_Goggles_AR` / `_Blk`) (CBA configurable: `Friendly Team / Side`, `Squad / Group Only`, or `Self Only`; single lightweight `MDU_fnc_receiveSharedArTag` call on tag completion).
* **AR Visor Hip-Fire Pre-Lock for `MDU_Launcher_CUAS`:** Players wearing an **MDU C-UAS AR Visor** with a loaded launcher CLU battery can rapidly pre-lock (`0.25 s`, `12°` cone) and **hip-fire** onto any Scanner-tagged drone (yours or shared by a teammate) without entering CLU optics (toggleable via CBA `mdu_jammer_cuasArPreLock`).
* **MDU C-UAS AR Visor (`MDU_Goggles_AR` Clear & `MDU_Goggles_AR_Blk` Tinted):** Lightweight tactical eyewear (reusing native Arma 3 `G_Tactical_Clear` / `G_Tactical_Black`, 0 custom 3D models) that projects 3D AR target diamonds onto Scanner-tagged drones and optionally links close-range (`≤ 300 m`) line-of-sight RD-1 blips.
* **C-UAS Launcher CLU Battery (`Right Ctrl + T`):** Launcher optical seeker starts unpowered (`0%`) and loads an `MDU_Battery` / `ACE_UAVBattery` via `Right Ctrl + T` or Scroll/ACE (`5` optically guided launches per battery by default; dumbfire uses `0%`).
* **100 m Wide-Area Anti-Swarm EMP Canister (`MDU_Mag_CUAS_EMP`) & 18 m Swarm-Flak Canister (`MDU_Mag_CUAS_Swarm`).**

### Changed
* **Swapped Scanner & Hijack Antenna Hardware Models for Realism:** **`MDU_Antenna_Scanner`** now uses the flat triangular directional LPDA (`muzzle_antenna_01_f`) and **`MDU_Antenna_Hijack`** uses the multi-element command transceiver (`muzzle_antenna_02_f`), while **`MDU_Antenna_Jammer`** keeps the heavy cylindrical rod (`muzzle_antenna_03_f`).
* **Rebalanced EW Gun Battery Economy & `BOOST` Factor (`2.25×` → `1.5×`):**
  * Scanner Antenna active tag (`2.2 s` solo / `1.0 s` with Sensor Backpack): **`~4%`** per tag (`~25` tags/battery on `STD`, `~16` on `BOOST`).
  * EMP Jammer Antenna: **`~20%`** per jammed drone (`~5` jams/battery on `STD`, `~3–4` on `BOOST`).
  * Hijack Antenna: **`~33%`** per hijacked drone (`~3` hijacks/battery on `STD`, `~2` on `BOOST`).
* **C-UAS Launcher Straight Dumbfire:** The `+8.5°` soft-launch upward pop-up now applies **only** to optically locked/guided launches; dumbfire rockets fly straight ahead where aimed (with armed nose proximity fuze).
* **MDU EW Spectrum Gun Physical LCD Restored (Without Floating Overlay):** Keeps native `RscWeaponSpectrumAnalyzerGeneric` active for the pistol's built-in 3D LCD (`#EM_Values`) while `optics = 0` and cleared `discreteDistance[]` prevent Contact's tilted floating overlay screen from ever opening on RMB.
* **12GA Anti-Drone Slug & Daylight Tracers:** Boosted `MDU_Ammo_12GA_CUAS_Slug` penetration (`hit = 28`, `caliber = 1.4`) against light ground UGVs & heavy UAVs, and rebased `MDU_B_CUAS_Pellet_12GA` & `MDU_Ammo_12GA_CUAS_Slug` onto native `B_762x51_Tracer_Red` with larger daylight `tracerScale` (`2.1–2.6`).
* **Admin-Controlled Jammed Drone Ground Behavior (`mdu_jammer_defaultEffect`):** Clean 2-option admin CBA setting — **`Natural Impact`** (default: armed FPVs retain authentic impact detonation while normal UAVs land dead) or **`Safe Disarm`** (all jammed drones fall cleanly without exploding).
* **Expanded `MDU_Box_EW` Stock:** `50×` weapons/detectors/antennas/AR visors/terminals, `500×` anti-drone rifle & 12GA mags, `100×` per launcher canister, `40×` per scope, `5×` per jammer bag color, `1000×` power cells.

### Removed
* **Removed `AIR-BOOM` (`OVERLOAD`) Mid-Air Jamming Explosion Mode:** Removed synthetic mid-air detonation on RF jamming for realism — jammed drones now always lose power and fall to the ground according to drone type / admin CBA setting.
* **Removed Player Jam-Effect Toggle (`fn_toggleJamEffect.sqf`, Scroll-Wheel & ACE `MDU_Jam_Effect` actions, `mdu_jammer_allowOverloadToggle` CBA setting, and `|FALL`/`|BOOM` HUD tags):** Cleaner scroll wheel, cleaner EW HUD strips, and single authoritative admin setting in CBA.
* **Disabled Scanner Map / Minimap Markers by Default (`mdu_detector_scannerMapMarkers = false`):** Replaced by clean 3D AR Visor tags & RD-1 Radar IFF for pure milsim (still optionally re-enableable in CBA).
* **Removed Bare-Eye Launcher Tracking Box:** C-UAS Launcher 3D optical tracking box no longer appears in hipfire without an MDU AR Visor + Scanner tag; standard optical tracking strictly requires looking through the launcher CLU sight (`GUNNER`).
