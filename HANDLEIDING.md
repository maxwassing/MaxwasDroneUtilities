# Maxwa's Drone Utilities (`MDU`) — Handboek, Controls & Variabelen

> **Locatie modmap:** `c:\Users\maxwa\OneDrive\Documenten\AI\arma\MaxwasDroneUtilities`  
> **Voor spelers & Arma3Sync:** **Geen Python nodig!** Alle 15 geluiden, UI, items en scripts zitten kant-en-klaar ingepakt in de 6 `.pbo`-bestanden in `addons\`. Gewoon `@MaxwasDroneUtilities` in Arma3Sync of de Arma 3 Launcher laden en spelen.  
> **Laatst bijgewerkt:** Unieke 3D-geluiden per MDU EW Gun antenne & vermogenstand, 300–400 m variërende drone-detectierange, nieuwe **`INTERCEPTOR`** anti-drone/anti-air AI, 0 RPT-warnings/errors en Dedicated Server stabiliteit geverifieerd op `arma3server_x64.exe`.

---

## 1. Snel Overzicht: Alle Besturing (Controls)

Alle sneltoetsen zijn vrij aan te passen via **Esc → Options → Controls → Configure Addons → Maxwa's Drone Utilities**.  
> **Tip:** De standaard Right-Ctrl bescherming negeert `Left Ctrl`, zodat `Left Ctrl + W/A/S/D` (stance adjust) nooit per ongeluk de detector triggert.

### Drone Detector (RD-1)
| Sneltoets | Actie |
|---|---|
| **`Right Ctrl + D`** | MW2 Halve-Cirkel Radar HUD tonen / verbergen *(3D-piepjes lopen gewoon door als het scherm dicht is!)* |
| **`Right Ctrl + S`** | Klikbare modus openen / sluiten *(muiscursor actief voor knoppen `RNG`, `MOD`, `FLT`, `SND`, `PWR`, `CAM`)* |
| **`Right Ctrl + B`** | 3D-piepvolume wisselen: **`VOL (100%)`** → **`HALF (50%, rustig bij radio)`** → **`UIT (0%)`** |
| **`Right Ctrl + A`** | Live 16:9 PiP Camera Intercept (`CAM`) aan / uit *(werkt ook zonder antenne op de RD-1 Detector!)* |
| **`Right Ctrl + Q`** | Vorige camerakanaal (`< CH`), of radar-range omlaag als `CAM` uit staat |
| **`Right Ctrl + E`** | Volgende camerakanaal (`CH >`), of radar-range omhoog als `CAM` uit staat |

### Jammer-rugzak, MDU EW Spectrum Gun & Kapen
| Sneltoets / Actie | Werking |
|---|---|
| **`Right Ctrl + J`** | **Jammer-rugzak** AAN / UIT *(amber/oranje statusbalk verschijnt direct onder de radar)* |
| **`Right Ctrl + U`** | Jammer-vermogen wisselen: **`LOW (50m, ~6 min)`** → **`MED (100m, ~3 min)`** → **`HIGH / OVERDRIVE (200m, ~1 min)`** |
| **`Right Ctrl + R`** | **Jammer-rugzak** accu herladen *(kan onder 50%, voorkomt verspilling)* |
| **Normale `R`** *(met MDU EW Gun in hand)* | **MDU EW Spectrum Gun** accu herladen *(kan onder 50%; stoort gewone geweren nooit!)* |
| **`Page Up` / `Page Down`** *(normale range/zeroing toets, met MDU EW Gun in hand)* | **Bereik & Vermogen** van het MDU EW Gun aanpassen: **`ECO` (50% bereik, 0,5× accu)** → **`STD` (100% bereik, 1,0× accu)** → **`BOOST` (150% bereik, 2,25× accu!)** |
| **Scrollwiel (`MDU Gun \| Swap Antenna`)** | Wisselt direct naar je volgende meegenomen MDU-antenne mét hand-animatie (`GestureChangeAntenna`)! |
| **Scrollwiel (`MDU EW \| Jam Mode`)** | Wisselt live tussen **`FALL`** *(stort dood neer zonder knal)* en **`BOOM`** *(explodeert direct in de lucht!)* — geldt direct voor **zowel je Jammer-rugzak als je MDU EW Gun**! |
| **Linker Muisknop (LMB)** *(met MDU EW Gun in hand)* | Activeert de functie van de gemonteerde MDU-antenne *(zie sectie 3)* |
| **`Right Ctrl + N`** | Zonder MDU Gun: vijandelijke drone direct kapen *(met MDU Gun: optioneel rol handmatig overschrijven)* |

Alle functies zijn ook bereikbaar via **ACE Self-Interaction → Equipment → Drone Detector (RD-1) / RF Jammer / EW** (of het scroll-menu zonder ACE).

---

## 2. Alles-in-Één Crate (`MDU_Box_EW`) & Items

In Eden (onder *Props → Supplies*) en Zeus vind je één centrale kist met alles voor je squad:
* **`MDU All-in-One EW Crate`** (`MDU_Box_EW`):
  * **8× `MDU Drone Detector (RD-1)`** (`MDU_DroneDetector`) — past in vest/uniform/rugzak (houdt GPS/MicroDAGR vrij!)
  * **4× `MDU EW Spectrum Gun`** (`MDU_EW_Gun`) — eigen MDU-wapen, dus Contact DLC blijft 100% ongemoeid!
  * **4× `MDU Scanner Antenna (1200m)`** (`MDU_Antenna_Scanner`)
  * **4× `MDU EMP Jammer Antenna (400m)`** (`MDU_Antenna_Jammer`)
  * **4× `MDU Hijack Antenna (400m)`** (`MDU_Antenna_Hijack`)
  * **9× MDU RF Jammer Backpacks** (`3× Black`, `2× Woodland`, `2× MTP`, `2× Geometric`)
  * **16× `MDU EW Power Cell`** (`MDU_Battery`, eigen EW-accu icoon) **+ 16× `ACE_UAVBattery`** *(als ACE3 geladen is)* **+ 8× `DB_fpv_battery`** *(als Crocus geladen is)*
  * **8× UAV Terminals** (`4× BLUFOR`, `2× OPFOR`, `2× INDFOR`) + **2× `ToolKit`**

---

## 3. De `MDU EW Spectrum Gun` (`MDU_EW_Gun`) — 3 Unieke Antennes

De `MDU EW Spectrum Gun` is een eigen wapenklasse (los van Contact's vanilla `hgun_esd_01_F`). Daardoor kun je **normale Contact DLC-missies probleemloos blijven spelen** terwijl je in eigen missies het volledige MDU EW-arsenaal hebt (inclusief strakke 3D LCD zonder storende Contact-overlay).

Pak meerdere antennes in je vest/rugzak en wissel tijdens het spelen razendsnel via je **scrollwiel (`MDU Gun | Swap Antenna`)**!

| Antenne (Classname) | Rol in MDU | Bereik (`ECO` / `STD` / `BOOST`) | Wat gebeurt er als je Linker Muisknop (LMB) inhoudt? |
|---|---|---|---|
| **MDU Scanner Antenna (1200m)** (`MDU_Antenna_Scanner`) | **LR SCANNER** *(Lange-afstand Peiler)* | **600 / 1200 / 1800 m** | Toont live **hoogte (`A:65m`)**, **nadering/snelheid (`IN 24m/s` / `OUT` / `HOV` / richting)** en type in je HUD + zet stil een tijdelijke **12 s stip/pijl op de kaart & minimap** van je kant *(zonder notificatie-spam, uit te zetten via CBA)*. **Houd LMB in** op een drone om direct de live PiP `CAM` op die drone te locken (tot 1800 m)! *(Op `BOOST` 1800 m gebruikt de versterker licht accu; op `ECO`/`STD` passief 0% verbruik.)* |
| **MDU EMP Jammer Antenna (400m)** (`MDU_Antenna_Jammer`) | **EMP GUN** *(Anti-Drone Gun)* | **200 / 400 / 600 m** | Vuurt gerichte EMP/RF-pulsen in een **10° halve hoek (20° totale kegel, aanpasbaar via CBA)** (~2,2 s lock). Drone valt dood (`FALL`) of knalt uit elkaar (`BOOM`). Accuverbruik: **0,5×** (`ECO`, ~40s), **1,0×** (`STD`, ~20s), **2,25×** (`BOOST`, ~9s). |
| **MDU Hijack Antenna (400m)** (`MDU_Antenna_Hijack`) | **HIJACKER** *(Command-Link Kapen)* | **200 / 400 / 600 m** | Kaapt vijandelijke RF-drones en UGV's binnen de **10° halve hoek** (~3,2 s lock). Stopt vijandelijke AI, zet de drone op jouw kant en koppelt hem aan je **UAV Terminal** (handmatig vliegen + map-waypoints!). Accuverbruik schaalt mee (`0,5×` / `1,0×` / `2,25×`). |

*(Wissel het bereik/vermogen op elk moment met je normale Arma range/zeroing knoppen **`Page Up` / `Page Down`** — je ziet het actuele bereik direct in de cyaan balk onder de radar, bijv. `EMP 600+|BOOM`! Elke antenne heeft zijn eigen 3D-geluid: EMP-pulsen worden sneller, luider en zwaarder op `BOOST` 600 m, `Hijack` geeft een oplopend digitaal handshake/modem-geluid, `Scanner` geeft een RF video-lock ping, en antenne wisselen geeft een mechanisch klik/schroefgeluid. De oudere vanilla Contact antennes `muzzle_antenna_01/02/03_f` blijven ook ondersteund.)*

---

## 4. Geünificeerde EW HUD & Systemen

### A. Eén Schermhoek voor Alles (Radar + Jammer + EW Gun)
* De **Jammer-rugzak** (amber/oranje balk) en de **MDU EW Spectrum Gun** (cyaan/blauw balk) staan nu **direct onder de MW2 Drone Radar** in exact dezelfde schermhoek (standaard rechtsonder, exact dezelfde breedte van 312 px).
* De radar schuift automatisch netjes omhoog wanneer één of beide EW-balken zichtbaar zijn — nooit meer heen en weer kijken tussen linksonder en rechtsonder!
* Verander je de hoek of schaal van de radar in CBA Addon Options, dan verhuizen en schalen de Jammer- en Gun-balken direct mee.

### B. MW2 Drone Radar-Detector (`mdu_detector.pbo`)
* **Halve-cirkel radar (`ARC`, standaard):** draait live met je kijkrichting mee, met **3 duidelijke range-ring labels** en 8 glijdende windrichtingen (`N/NE/E/...`).
* **Iconen:** Stip (`•`) = vliegende UAV/FPV/Dropper; Blokje (`■`) = rijdende UGV/USV; Driehoekje op onderrand (`▲`) = drone zit **achter je**; Cyaan ring = actief PiP-cameradoel (`CAM`).
* **Zwaar 3D-geluid (ook bij gesloten HUD):** industrieel achteruitrij-piepgeluid via `playSound3D`, hoorbaar voor teammates, versnellend bij nabijheid/swarms.
* **Fiber-Optic immuniteit:** KVN Fiber-Optic drones (en drones met de Fiber-Optic module) zenden géén RF-signaal uit en zijn immuun voor detector, jammer en hijack.

### C. RF Jammer-rugzak (`mdu_jammer.pbo`) — Bereiken & Accutijden
| Stand | Jammer-straal | Energieverbruik | Accuduur per batterij *(bij standaard `MED = 3,0 min`)* |
|---|---|---|---|
| **`LOW`** | **50 m** | **0,5×** | **~6 minuten** |
| **`MED`** *(standaard)* | **100 m** | **1,0×** | **~3 minuten** |
| **`HIGH / OVERDRIVE`** | **200 m** | **3,0×** | **~1 minuut** |

* **MDU EW Spectrum Gun accutijden (`Page Up` / `Page Down`):**
  * **EMP Jammer Antenna (`200 / 400 / 600 m`):** `ECO` (0,5×) ≈ **40 sec** continu vuren · `STD` (1,0×) ≈ **20 sec** · `BOOST` (2,25×) ≈ **9 sec**.
  * **Hijack Antenna (`200 / 400 / 600 m`):** `ECO` (0,5×) ≈ **66 sec** · `STD` (1,0×) ≈ **33 sec** · `BOOST` (2,25×) ≈ **15 sec**.
  * **Scanner Antenna (`600 / 1200 / 1800 m`):** `ECO` & `STD` zijn **passief (0% accu)** · `BOOST` (1800 m versterker) ≈ **2 minuten** continu actief *(springt bij 0% veilig terug naar `STD` 1200 m)*.
* **Beide batterijen werken:** `ACE_UAVBattery` en `MDU_Battery` zijn volledig uitwisselbaar (herladen onder 50% — aanpasbaar via `mdu_jammer_reloadThreshold`).
* **Lege-accu alarm:** bij **0%** (of poging om leeg aan te zetten / te vuren) klinkt een lage blokkerende 3D error-buzzer.
* **`FALL` vs `BOOM`:** schakel via scrollwiel tussen een stille dode crash (`FALL`, schakelt ook Crocus' warhead uit) of directe mid-air vuurbal (`BOOM`). Deze stand geldt direct voor **zowel je Jammer-rugzak als je MDU EW Gun**.

### D. Drone AI, Gun-Drones & UAV Operator (`mdu_ai.pbo`)
* **`DROPPER`:** grenade-dropper AI (o.a. Western Sahara **Tura** `*_UAV_02_IED_lxWS`, Pelican, Darter) — klimt ~45 m en berekent voorloop. Op drones met echte eigen bommen/pylons (zoals de Western Sahara Tura met 4× `Bomb_40mm_HE_lxWS`) activeert en dropt de AI fysiek de echte eigen bommen waarbij de echte magazijnen echt opraken (`4 → 3 → 2 → 1 → 0`) voordat hij overstapt op `SCOUT`-orbit (valt alleen op onbewapende drones zoals de vanilla Darter terug op losse granaten).
* **`BLITZ`:** snelle, directe kamikaze-aanval (Crocus FPV).
* **`STALKER`:** treiterende laagvlieger die rond dekking cirkelt, schijnbewegingen maakt en pas vol duikt bij vrij zicht.
* **`SKIRMISH`:** gevechts-AI voor **bewapende gun-drones** (zoals Western Sahara gewapende **AP-5 Bustard** `O_UAV_02_lxWS` en **MQ-12 Falcon** `O_T_UAV_03_F`) — houdt 65–135 m tactische afstand op 26–40 m hoogte, straft/flankt zijwaarts rond spelers en vuurt gecontroleerde 4-schots salvo's (`fireAtTarget`).
* **`INTERCEPTOR` *(NIEUW!)*:** hoge **Anti-Drone / Anti-Air** jager (patrouilleert op **85–130 m** hoogte met vergroot lucht-detectiebereik van ~500–650 m). Jaagt specifiek op vijandelijke drones, helikopters en vliegtuigen met echte **3D-voorloop interceptie**: snelle ram-intercept met nabijheidsdetonatie op FPV's, of gecontroleerde 5-schots luchtsalvo's op bewapende gun-drones!
* **Realistische variërende detectierange:** elke AI-drone krijgt automatisch een eigen gevarieerde detectieafstand rond ~300–400 m (standaard `350 m ±20%`, aanpasbaar via CBA); gehurkte/liggende stilstaande infanterie wordt minder ver opgemerkt dan rennende spelers.
* **`SCOUT`:** hoge verkenner die gespotte doelen automatisch doorseint naar vriendelijke drones & UAV Operators binnen 800 m.
* **`UGV_HUNTER`:** patrouille- en flank-AI voor rijdende Stomper / ED-1D UGV's.
* **`AI UAV Operator`:** AI-soldaat die vanuit dekking drones lanceert totdat hij wordt uitgeschakeld.

---

## 5. Eden 3DEN & Zeus Modules (`mdu_modules.pbo`)

Te vinden onder categorie **Maxwa's Drone Utilities**:
1. **`MDU: Give EW / Detector Gear`** — geef Detector, `MDU EW Spectrum Gun` + antennes en/of Jammer-rugzak + accu's aan spelers of kisten.
2. **`MDU: Set Fiber-Optic (RF Immune)`** — maak een drone immuun voor RF-detectie, jammen en kapen.
3. **`MDU: Configure Custom RF Drone`** — registreer elk voertuig als RF-drone met eigen categorie/frequentie.
4. **`MDU: Vehicle / Static RF Jammer`** — maak elke pickup, APC, toren of kaartpositie tot een actief RF-jammerveld.
5. **`MDU: Assign Drone AI`** — koppel `DROPPER`, `BLITZ`, `STALKER`, `SKIRMISH`, `INTERCEPTOR`, `SCOUT` of `UGV_HUNTER` aan elke geplaatste drone/UGV (incl. target-filter `Hostile Drones Only`).
6. **`MDU: AI UAV Operator`** — maak elke AI-soldaat tot drone-operator (Crocus AP/AT/Ember, Tura, gewapende AP-5 Bustard, Darter of eigen classname).
7. **`MDU: Drone Swarm / Training Spawner`:**
   * **`SWARM`-modus:** spawnt 1 of meerdere aanvalsgolven standaard op **≥ 1150 m** afstand (buiten de 1 km radar!) uit een gekozen windrichting (`N/NE/E/...` of `RANDOM`) richting de module. Werkt direct in Zeus óf gekoppeld aan een **Trigger** of `fenAIS_moduleCreateLocation` in Eden!
   * **`TRAINING`-modus *(Kleinvos-oefeningen)*:** spawnt veilige, **niet-dodelijke** oefendrones (schieten niet, droppen niets, exploderen niet op spelers) die rond het oefenterrein cirkelen en optioneel elke **15 seconden automatisch respawnen** nadat spelers ze gejammed, gekaapt of neergeschoten hebben!
8. **`MDU: Static Drone Alarm / Siren` *(NIEUW!)*:**
   * Sync aan een luidsprekerpaal (`Land_Loudspeakers_F`), zendmast, voertuig, `fenAIS_moduleGroup` of plaats los op een FOB/post.
   * Laat een luide 3D **FOB / C-RAM Klaxon** of **Radar-waarschuwingssirene** klinken (hoorbaar over ~350 m) + optioneel **JIP-safe knipperend rood waarschuwingslicht** zodra vijandelijke drones binnen de detectiestraal (`650 m`) komen. Stopt permanent als de paal/antenne wordt vernietigd.
9. **`MDU: C-RAM / Anti-Drone Turret AI` *(NIEUW!)*:**
   * Upgrade voor de **Praetorian 1C (`B_AAA_System_01_F`)** én elke gesyncte AA-turret of voertuig (Cheetah, Tigris, ZU-23, HMG).
   * Trackt ook micro-UAV’s zoals **Crocus FPV’s** (`radarTarget = 0`), respecteert een **veilige minimum schiethoek (`+5°`)**, verbruikt echte munitie, kan een C-RAM *incoming*-klaxon laten klinken en vuurt 3D-voorloop salvo's met optionele **proximity airburst (flak)** luchtexplosies. Draait strikt waar de turret *local* is (Dedicated Server & Headless Client safe).

---

## 6. Alle Aanpasbare CBA Variabelen (Addon Options)

Via **Esc → Options → Addon Options → Maxwa's Drone Utilities** (in Eden, MP-server of client) kunnen missiebouwers en spelers bijna het hele systeem live tweaken. Alle instellingen zijn ook via `cba_settings.sqf` vast te zetten per missie:

### Categorie 1: Core & Detection
| CBA Variabele | Standaard | Wat het regelt |
|---|---|---|
| `mdu_core_keepAiFueled` | `true` | **Oneindige AI-drone accu:** houdt AI-drones (zoals Crocus FPV's) vol brandstof zodat ze niet na ~14 min uit de lucht vallen. Gejamde en door spelers bestuurde drones lopen nog wél normaal leeg! |
| `mdu_core_droneAudioLevel` | `2` (`Standard`) | **3D Drone-gezoem versterker (client-side):** `0=Uit`, `1=Subtiel`, `2=Standaard`, `3=Luid`. 0% server-CPU, werkt bovenop JSRS & ook op Fiber-Optic drones! |
| `mdu_core_droneAudioRange` | `220` m | Max. hoorbare afstand (`80–360 m`) van het snelheidsafhankelijke 3D drone-gezoem |
| `mdu_core_detectUGV` | `true` | Detecteer ook rijdende UGV's (Stomper, ED-1D/E) en USV's |
| `mdu_core_detectStaticTurrets` | `false` | Detecteer autonome statische turrets / SAM's |
| `mdu_core_detectGroundDrones` | `false` | Detecteer uitgeschakelde geparkeerde drones |
| `mdu_core_fiberOpticImmune` | `true` | Fiber-optic drones (o.a. KVN) immuun voor RF |
| `mdu_core_extraDroneClasses` | `""` | Extra custom drone-classnames (kommagescheiden) |
| `mdu_core_blacklistClasses` | `""` | Classnames die MDU altijd negeert |

### Categorie 2 & 3: Radar, Camera, 3D Audio & Spectrum Gun
| CBA Variabele | Standaard | Wat het regelt |
|---|---|---|
| `mdu_detector_requireItem` | `true` | Speler moet `MDU_DroneDetector` bij zich hebben |
| `mdu_detector_maxRange` | `1000` m | Max. detectiebereik van de RD-1 Radar (`250–2000 m`) |
| `mdu_detector_allowHostileFilter` | `true` | Sta `FLT` (alleen vijandelijk) knop toe |
| `mdu_detector_allowCameraIntercept` | `true` | Sta live PiP camera-intercept (`CAM`) toe |
| `mdu_detector_rightCtrlOnly` | `true` | Negeer `Left Ctrl` (beschermt stance adjust) |
| `mdu_detector_hudCorner` | `BOTTOM_RIGHT` | Schermhoek van Radar + EW-balken (`BOTTOM_RIGHT/LEFT`, `TOP_RIGHT/LEFT`) |
| `mdu_detector_hudScale` | `1.0` | Grootte van Radar + EW-balken (`0.75–1.50`) |
| `mdu_detector_audioVolume` | `2.2` | Volume van de 3D-piepjes (`0.2–5.0`) |
| `mdu_detector_audioDistance` | `22` m | Hoe ver teammates jouw piepjes horen (`5–50 m`) |
| `mdu_detector_spectrumEnabled` | `true` | Schakelt MDU Spectrum Gun RF-scan in |
| `mdu_detector_spectrumRange` | `1200` m | Max. scanbereik van de Scanner Antenna (`250–2000 m`) |
| `mdu_detector_overrideContactEM` | `true` | Buiten officiële Contact-missies werkt vanilla `hgun_esd_01_F` ook als MDU Gun (uitzetten = alleen `MDU_EW_Gun` gebruikt MDU) |
| `mdu_detector_scannerMapMarkers` | `true` | Scanner Antenna zet stil een tijdelijke 12 s stip/pijl op de kaart & minimap van je eigen kant (geen popups) |

### Categorie 4 & 5: Jammer, Anti-Drone Gun & Hijacking
| CBA Variabele | Standaard | Wat het regelt |
|---|---|---|
| `mdu_jammer_enabled` | `true` | Hoofdschakelaar Jammer-systeem |
| `mdu_jammer_lowRange` / `medRange` / `highRange` | `50` / `100` / `200` m | Bereik van de 3 standen van de Jammer-rugzak (`LOW / MED / HIGH OVERDRIVE`) |
| `mdu_jammer_batteryMinutesMed` | `3.0` min | Accuduur op `MED` (`LOW` = 0,5× / ~6 min, `HIGH OVERDRIVE` = 3,0× / ~1 min) |
| `mdu_jammer_affectFriendly` | `true` | Stoort eigen RF-drones ook in de jammer-bubbel |
| `mdu_jammer_gunRange` | `400` m | Standaard (`STD`) bereik van de MDU EMP Jammer Antenna (`ECO/STD/BOOST` = `200/400/600 m`) |
| `mdu_jammer_gunCone` | `10`° | Halve richthoek (per kant) voor **alle** MDU EW Gun antennes (`4–35°`, standaard `20°` totale kegel) |
| `mdu_jammer_gunTimeToJam` | `2.2` s | Seconden richten voordat een drone uitvalt (`0.5–8.0 s`) |
| `mdu_jammer_defaultEffect` | `CRASH` | Standaard jam-effect: `CRASH` (`FALL`) of `OVERLOAD` (`BOOM`) |
| `mdu_jammer_allowOverloadToggle` | `true` | Sta scrollwiel-wissel `Fall / Air-Explode` toe |
| `mdu_jammer_reloadThreshold` | `50` % | Accu herladen mag pas onder dit percentage (`10–99%`) |
| `mdu_hijack_enabled` | `true` | Hoofdschakelaar drone-kapen |
| `mdu_hijack_range` | `400` m | Standaard (`STD`) kaapbereik (`ECO/STD/BOOST` = `200/400/600 m`) |
| `mdu_hijack_duration` | `3.2` s | Seconden lock nodig om over te nemen (`1.0–15.0 s`) |
| `mdu_hijack_autoConnect` | `true` | Koppelt gekaapte drone automatisch aan UAV Terminal |

### Categorie 6: Drone AI
| CBA Variabele | Standaard | Wat het regelt |
|---|---|---|
| `mdu_ai_lodDistance` | `650` m | Actieve stuur-fysica LOD rondom spelers (spaart server-FPS) |
| `mdu_ai_detectRangeBase` | `350` m | Gemiddelde detectierange van AI-drones (`150–800 m`) |
| `mdu_ai_detectVariancePct` | `20` % | Willekeurige `±%` variatie per individuele drone (`0–40%`, bijv. `~280–420 m`) |
| `mdu_ai_dropperCooldown` | `7` s | Wachttijd tussen granaatdrops bij `DROPPER`-drones |
| `mdu_ai_scoutAlertRange` | `800` m | Straal waarbinnen `SCOUT`-drones doelen doorseinen |
| `mdu_ai_debugChat` | `false` | Debug-meldingen voor AI-testen in Eden |

---

## 7. Belangrijke Missiebouw-Regels & Tips

### 1. Spawn-afstand ≥ 1100–1200 meter!
Omdat de MDU Drone Detector drones standaard al tot **1000 m** oppikt (en de MDU Scanner Antenna tot **1200 m**), is het belangrijk om vijandelijke drones in missies (zoals rond dorpen in *Hornet's Nest*) **minimaal 1100–1200 meter buiten de spelerszone** te laten inspawnen.  
* Zo voorkom je dat drones "ineens uit het niets" op 300 m op de radar verschijnen.
* De nieuwe **`MDU: Drone Swarm / Training Spawner`** module doet dit automatisch met standaard **1150 m** spawn-afstand!

### 2. Samenwerken met `fenAIS` (`AIS Location` & `AIS Group` uit LT Modpack)
MDU werkt nu **100% native samen met `fenAIS`** (zonder scripts te hoeven schrijven!):
1. **Grote aantallen drones via `fenAIS_moduleGroup` + `fenAIS_moduleCreateLocation`:**
   - Plaats je drones (Crocus, Tura, Bustard, Darter, Stomper UGV) of AI-soldaten in Eden en sync ze zoals gewend aan een **`fenAIS_moduleGroup`**.
   - Sync vervolgens één **`MDU: Assign Drone AI`** *(of `MDU: AI UAV Operator`, `MDU: Set Fiber-Optic`, `MDU: Vehicle / Static RF Jammer`, `MDU: Configure Custom RF Drone`)* **rechtstreeks aan de `fenAIS_moduleGroup`** (of aan de drones zelf).
   - `fenAIS` cached en verwijdert alle drones netjes bij missiestart (0 FPS-belasting, geen lege accu's!). Zodra spelers de **`fenAIS_moduleCreateLocation`** straal (bijv. 1500 m — automatisch buiten je 1 km radar!) binnenlopen, spawnt `fenAIS` de groep in, zet MDU direct de motoren aan en activeert automatisch de gekozen MDU Drone AI / UAV Operator / Fiber-Optic instelling — óók na eventuele `fenAIS` despawn/respawn-cycli!
   - *(Gewone drones die je via `fenAIS` inspawnt zonder MDU AI-module worden trouwens óók automatisch gedetecteerd, gejammed, gekaapt en vol brandstof gehouden door MDU!)*
2. **`MDU: Drone Swarm / Training Spawner` koppelen aan een `fenAIS_moduleCreateLocation`:**
   - Sync een **`MDU: Drone Swarm / Training Spawner`** rechtstreeks aan een **`fenAIS_moduleCreateLocation`** in Eden.
   - De spawner wacht dan automatisch tot die `AIS Location` triggert en laat op dat moment de drone-golven (op ≥ 1150 m afstand) binnenvliegen!

### 3. AI-Drones & Accu's (Met én Zonder Mod)
* **Met MDU geladen:** zet niets in je missie — de nieuwe CBA-instelling **`Keep AI Drones Fueled`** (`mdu_core_keepAiFueled = true`) houdt alle niet-gejamde AI-drones automatisch op 100% accu/brandstof!
* **Voor losse Lowlands Tactical missies zónder MDU:** plak onderstaand kort script in `initServer.sqf` (staat ook al in je experiment-missie):

```sqf
if (isServer) then {
    [] spawn {
        while {true} do {
            {
                if (
                    alive _x &&
                    {!(_x getVariable ["mdu_jammed", false])} &&
                    {!(_x getVariable ["FPV_AI_Drones_disabled", false])} &&
                    {isNull ((UAVControl _x) param [0, objNull])} &&
                    {fuel _x < 0.85}
                ) then {
                    [_x, 1] remoteExecCall ["setFuel", _x];
                };
            } forEach allUnitsUAV;
            sleep 30;
        };
    };
};
```

---

## 8. Modulaire PBO-indeling
In `c:\Users\maxwa\OneDrive\Documenten\AI\arma\MaxwasDroneUtilities\addons\`:
* `mdu_core.pbo` *(basis + CBA Settings + server AI-fuel keeper — altijd nodig)*
* `mdu_detector.pbo` *(MW2 Radar HUD, 3D-piep, PiP Camera, MDU EW Gun scanner)*
* `mdu_jammer.pbo` *(optioneel — `MDU_EW_Gun`, 3 MDU-antennes, All-in-One Crate, Jammer-rugzakken, Geünificeerde HUD)*
* `mdu_hijack.pbo` *(optioneel — Drones kapen)*
* `mdu_ai.pbo` *(optioneel — Tura Dropper, Blitz, Stalker, Skirmish Gun-Drone, Scout, UGV Hunter, UAV Operator & Swarm/Training Spawner)*
* `mdu_modules.pbo` *(alle 9 Eden 3DEN & Zeus Modules + native `fenAIS` integratie)*

Opnieuw bouwen na wijzigingen: `python build.py`
