# Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

Modulaire Electronic Warfare & Drone Utilities mod voor **Arma 3** (compatibel met o.a. CBA3, ACE3, Contact/Enoch, ArmaFPV Crocus, Western Sahara Tura/Bustard, KVN Fiber-Optic en `fenAIS`).

## Installatie voor spelers & Arma3Sync
**Spelers hebben GEEN Python nodig!** Alle 15 geluiden, scripts, UI-elementen en items zitten kant-en-klaar ingepakt in de 6 `.pbo`-bestanden in `addons\`. Laad simpelweg `@MaxwasDroneUtilities` via **Arma3Sync** of de standaard Arma 3 Launcher naast `@CBA_A3` — klaar!

Zie **[HANDLEIDING.md](HANDLEIDING.md)** voor het volledige, actuele overzicht van alle controls, de All-in-One EW Crate, de `MDU EW Spectrum Gun` + 3 antennes (`Page Up`/`Page Down` bereik + unieke 3D-geluiden), Jammer-rugzak, Hijacking, Drone AI, `fenAIS`-integratie, Swarm/Training Spawner en alle aanpasbare CBA-variabelen.

## Modulaire structuur (`src/`)
* `mdu_core` — gedeelde drone-detectie, CBA Addon Options en server AI-brandstofbeheer
* `mdu_detector` — MW2-stijl halve-cirkel drone radar HUD, zware 3D-piepgeluiden en live 16:9 PiP camera-intercept
* `mdu_jammer` — `MDU EW Spectrum Gun` (met unieke 3D-geluiden per antenne & `ECO/STD/BOOST`), 3 MDU-antennes, RF Jammer-rugzakken (`LOW 50m / MED 100m / OVERDRIVE 200m`), geünificeerde EW HUD en All-in-One EW Crate
* `mdu_hijack` — MP-veilig kapen van vijandelijke RF-drones & UGV's (handmatig vliegen + map-waypoints)
* `mdu_ai` — Drone AI (`DROPPER`, `BLITZ`, `STALKER`, `SKIRMISH`, `INTERCEPTOR` anti-drone/anti-air, `SCOUT`, `UGV_HUNTER`) met variërende detectierange (~300–400 m), AI UAV Operator en Swarm/Training Spawner
* `mdu_modules` — 7 Eden 3DEN & Zeus modules mét native `fenAIS` (`AIS Location` / `AIS Group`) integratie

## Zelf bouwen & testen (alleen voor ontwikkelaars)
```powershell
# Bouwt alle 15 .wav-geluiden en 6 .pbo's naar addons\ en build\@MaxwasDroneUtilities\addons\
python build.py

# Volledige statische SQF, config, XML, audio, fenAIS en PBO audit (draait ook in GitHub Actions CI)
python tests/audit_mod.py

# Echte headless Arma 3 Dedicated Server smoke test op VR (geïsoleerde testmap, raakt gebruikersmap niet aan)
python tests/smoke_test_server.py
```
*(Sluit Arma 3 eerst af voordat je `build.py` draait zodat `.pbo`-bestanden in `addons\` niet gelockt zijn.)*

## Takenlijst / Ideeën voor later
* **Counter-UAS Radar / EMP-voertuig:** mobiel voertuig (bijv. MRAP, truck of APC met radar-dish) dat naast passieve drone-detectie een krachtige **EMP-blast** (met cooldown en eigen 3D-schokgolf/geluid) kan afvuren om hele drone-swarms tegelijk uit de lucht te halen.
