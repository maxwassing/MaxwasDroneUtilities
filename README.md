# Maxwa's Drone Utilities (`@MaxwasDroneUtilities`)

Modulaire Electronic Warfare & Drone Utilities mod voor **Arma 3** (compatibel met o.a. CBA3, ACE3, Contact/Enoch, ArmaFPV Crocus, Western Sahara Tura/Bustard, KVN Fiber-Optic en `fenAIS`).

Zie **[HANDLEIDING.md](HANDLEIDING.md)** voor het volledige, actuele overzicht van alle controls, de All-in-One EW Crate, de `MDU EW Spectrum Gun` + 3 antennes (`Page Up`/`Page Down` bereik), Jammer-rugzak, Hijacking, Drone AI, `fenAIS`-integratie, Swarm/Training Spawner en alle aanpasbare CBA-variabelen.

## Modulaire structuur (`src/`)
* `mdu_core` — gedeelde drone-detectie, CBA Addon Options en server AI-brandstofbeheer
* `mdu_detector` — MW2-stijl halve-cirkel drone radar HUD, 3D-piepgeluiden en live 16:9 PiP camera-intercept
* `mdu_jammer` — `MDU EW Spectrum Gun`, 3 MDU-antennes, RF Jammer-rugzakken, geünificeerde EW HUD en All-in-One EW Crate
* `mdu_hijack` — MP-veilig kapen van vijandelijke RF-drones & UGV's (handmatig vliegen + map-waypoints)
* `mdu_ai` — Drone AI (`DROPPER`, `BLITZ`, `STALKER`, `SKIRMISH`, `SCOUT`, `UGV_HUNTER`), AI UAV Operator en Swarm/Training Spawner
* `mdu_modules` — 7 Eden 3DEN & Zeus modules mét native `fenAIS` (`AIS Location` / `AIS Group`) integratie

## Zelf bouwen
```powershell
python build.py
```
Genereert automatisch alle 12 `.wav`-geluiden, voert een statische audit uit en bouwt alle 6 `.pbo`-bestanden naar `addons\` en `build\@MaxwasDroneUtilities\addons\`.  
*(Sluit Arma 3 eerst af zodat `.pbo`-bestanden in `addons\` niet gelockt zijn.)*

## Roadmap / Ideeën voor volgende iteraties
* **Variërende drone-detectierange (~300–400 m):** drones onderling iets laten variëren in zicht-/detectiebereik i.p.v. één vaste waarde.
* **Hogere anti-air / interceptor drones:** drones op grotere hoogte die specifiek andere drones en vliegtuigen opzoeken en accurater aangrijpen.
* **Unieke 3D-geluiden per MDU EW Gun antenne & vermogenstand:** krachtiger/onderscheidend EMP-puls geluid (zwaarder op `BOOST` 600 m), eigen digitaal handshake/modem-geluid tijdens `Hijack`, en subtiel scan/lock-geluid op de `Scanner`.
