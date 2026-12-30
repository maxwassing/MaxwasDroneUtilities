# Changelog — Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

All notable additions, balance changes, and **removed features** are tracked here so players and clan admins have full transparency across updates.

---

## Unreleased / Latest

### Added
* **Shared 3D AR Vision Tags (`500 m` Friendly Team Datalink):** Completing a **`1.5 s`** Scanner Antenna scan (`LMB`) now shares the 3D AR target diamond with friendly teammates wearing an **MDU C-UAS AR Visor** (`MDU_Goggles_AR` / `_Blk`) within `500 m` (CBA configurable: `Friendly Team / Side`, `Squad / Group Only`, or `Self Only`, range `100–1500 m`; single lightweight `MDU_fnc_receiveSharedArTag` call on tag completion).
* **AR Visor Hip-Fire Pre-Lock for `MDU_Launcher_CUAS`:** Players wearing an **MDU C-UAS AR Visor** with a loaded launcher CLU battery can rapidly pre-lock (`0.25 s`, `12°` cone) and **hip-fire** onto any Scanner-tagged drone (yours or shared by a teammate) without entering CLU optics (toggleable via CBA `mdu_jammer_cuasArPreLock`).
* **MDU C-UAS AR Visor (`MDU_Goggles_AR` Clear & `MDU_Goggles_AR_Blk` Tinted):** Lightweight tactical eyewear (reusing native Arma 3 `G_Tactical_Clear` / `G_Tactical_Black`, 0 custom 3D models) that projects 3D AR target diamonds onto Scanner-tagged drones and optionally links close-range (`≤ 300 m`) line-of-sight RD-1 blips.
* **C-UAS Launcher CLU Battery (`Right Ctrl + T`):** Launcher optical seeker starts unpowered (`0%`) and loads an `MDU_Battery` / `ACE_UAVBattery` via `Right Ctrl + T` or Scroll/ACE (`5` optically guided launches per battery by default; dumbfire uses `0%`).
* **100 m Wide-Area Anti-Swarm EMP Canister (`MDU_Mag_CUAS_EMP`) & 18 m Swarm-Flak Canister (`MDU_Mag_CUAS_Swarm`).**

### Changed
* **Rebalanced EW Gun Battery Economy & `BOOST` Factor (`2.25×` → `1.5×`):**
  * Scanner Antenna active tag (`1.5 s` hold): **`~4%`** per tag (`~25` tags/battery on `STD`, `~16` on `BOOST`).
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
