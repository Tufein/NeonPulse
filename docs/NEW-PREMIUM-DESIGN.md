# Nieuwe Premium Watchfaces — Ontwerpdocument (Vesper Collection)

**Status:** ontwerpdocument, **geen code**. Er is in deze stap niets gewijzigd aan bestaande faces,
build-scripts of resources; dit bestand is het enige artefact.
**Datum:** 31 december 2026
**Doelplatform:** Garmin fēnix 8 47/51 mm AMOLED (`fenix847mm`, 454×454 px), Connect IQ **API 5.1.0**
(native on-watch *Watch Face Editor* + Hold-to-Launch complicaties).
**Reikwijdte:** 5 nieuwe, onderling en ten opzichte van de bestaande 18 faces fundamenteel verschillende
premium watchfaces, bedoeld als mogelijke top-faces.

## Inhoudsopgave

1. [Leeswijzer en scope](#1-leeswijzer-en-scope)
2. [Gedeelde ontwerpregels (verplicht voor alle 5)](#2-gedeelde-ontwerpregels-verplicht-voor-alle-5)
3. [De vijf faces](#3-de-vijf-faces)
   - [3.1 Focal (`focal`)](#31-focal-focal--optics--aperture)
   - [3.2 Kintsugi (`kintsugi`)](#32-kintsugi-kintsugi--urushi-lak--gouden-naden)
   - [3.3 Deck (`deck`)](#33-deck-deck--hi-fi-instrumentenrack)
   - [3.4 Trace (`trace`)](#34-trace-trace--printplaat--signaalroutes)
   - [3.5 Folio (`folio`)](#35-folio-folio--letterpress-almanak)
4. [Vergelijking met de bestaande 18 faces](#4-vergelijking-met-de-bestaande-18-faces)
5. [Prioriteitsvolgorde voor implementatie](#5-prioriteitsvolgorde-voor-implementatie)
6. [Te verifiëren in de simulator / open punten](#6-te-verifiëren-in-de-simulator--open-punten)
7. [Appendix A — Minimale tekstgroottes en contrast per face](#appendix-a--minimale-tekstgroottes-en-contrast-per-face)
8. [Appendix B — Geverifieerde contrastwaarden](#appendix-b--geverifieerde-contrastwaarden)
9. [Appendix C — Animatiebudget per face](#appendix-c--animatiebudget-per-face)
10. [Appendix D — Slot-geometrie per face (454×454)](#appendix-d--slot-geometrie-per-face-454454)

---

## 1. Leeswijzer en scope

**Wat dit document wel is:** een volledig, implementeerbaar ontwerp voor 5 nieuwe premium faces, met
per face een eigen layout-skelet, geometrie, typografie, kleurwereld, achtergrondtextuur,
micro-interacties en animatiekarakter, plus concrete coördinaten (454×454), kleurwaarden (hex),
tekstgroottes, animatiebudgetten, AOD-gedrag en een minimale bestandsstructuur die past op
`faces/mosaic`.

**Wat dit document niet is:**

- Geen Monkey C-, XML- of HTML-code. Alle getallen zijn ontwerpdata, geen implementatie.
- Geen wijziging aan bestaande faces, `tools/`, `README.md`, `docs/COLLECTION.md` of
  `docs/UPLOAD_FIELDS.md`. De repo-brede follow-ups die wél nodig zijn bij implementatie staan
  gemarkeerd in [§5.3](#53-repo-brede-follow-ups-buiten-scope-van-dit-document).

**Hoe de 5 zich verhouden tot de 18 bestaande faces:** ze vullen vijf *categorieën* die de collectie
nu niet heeft — **optica/lens**, **ambachtelijk lakwerk**, **audio/hi-fi**, **printplaat/engineering**
en **papier/letterpress** — elk met een eigen skelet. Zie [§4](#4-vergelijking-met-de-bestaande-18-faces)
voor de botsingsanalyse per bestaande face.

**Naamgeving:** slugs zijn lowercase en repo-vriendelijk (`focal`, `kintsugi`, `deck`, `trace`,
`folio`). App-ID's worden door Garmin toegekend en zijn hier bewust niet verzonnen.

---

## 2. Gedeelde ontwerpregels (verplicht voor alle 5)

Deze regels gelden voor alle vijf de nieuwe faces en zijn de "acceptatiecriteria" voor de
leesbaarheids-, contrast- en motion-eisen. Ze zijn afgeleid uit de bestaande huisconventies
(`faces/mosaic`, `docs/MOSAIC.md`, `docs/COLLECTION.md`) en aangescherpt.

### 2.1 Leesbaarheid op 454×454 (harde regels)

| Element | Minimum | Aanbevolen | Min. contrast | Toelichting |
| --- | --- | --- | --- | --- |
| Hero-tijd (digitaal) | 76 px | 88–104 px | ≥ 10:1 | Eén hero per stijl; nooit twee concurrerende hero's |
| Hero-tijd in AOD | 72 px | 76–86 px | ≥ 7:1 | Dim, nooit met seconden |
| Waarde in pod | 22 px (compact) | 26 px | ≥ 7:1 | Max. 5 tekens; compact formatteren (`10.2K`, `1.2K`) |
| Label in pod | 15 px | 15–16 px | ≥ 4.5:1 | HOOFDLETTERS, ≤ 5 tekens, geen puntjes/afkortingen met punt |
| Eenheid | 15 px of weglaten | weglaten | ≥ 4.5:1 | Alleen `°C/°F` en `%` mogen in de waarde staan |
| Datum | 18 px | 18–20 px | ≥ 4.5:1 | Eén datumregel, één formaat per stijl |
| Micro-icoon | 20×20 px | 22–24 px | ≥ 3:1 | Lijndikte ≥ 2 px; nooit kleiner dan de label-hoogte |
| Betekenisdragende hairline | 2 px | 2–3 px | ≥ 3:1 | Uurmarkeringen, schaalstreepjes, naalden |
| Decoratieve hairline | 1 px | 1 px | ≥ 1.5:1 | Mag nooit de enige drager van informatie zijn |
| Pod (complicatievlak) | 76×70 px of 200×54 px | ≥ 84×76 px | — | Zie ook gutter/padding hieronder |
| Gutter tussen pods | 8 px | 10–14 px | — | Gemeten tussen de bounding boxes |
| Padding in pod | 10 px | 12–14 px | — | Tekst raakt nooit de pod-rand |
| Veilige straal | r ≤ 210 px | r ≤ 205 px | — | Alle hoeken van alle pods (huisconventie Mosaic: 212 px) |

**Hiërarchie (verplicht, in deze volgorde):** ① hero-tijd → ② datum → ③ complicatiewaarden → ④ labels
→ ⑤ decoratie. Per pod maximaal **drie** tekstelementen (waarde, label, optioneel voortgangsbalk);
geen micro-labelruis: geen designators (`R1`, `C7`), geen dubbele labels, geen haakjes, geen
sublabels onder 15 px, geen tekst in een textuur zonder plaat of ≥ 1,5 px donkere contour.

**Aantal slots:** 4–6 per face. Elk slot is in **elke** stijl zichtbaar en aantikbaar (huisconventie
Mosaic), zodat de native editor nooit een "leeg" slot toont.

### 2.2 Kleurarchitectuur

- Per face **16 accentkleuren** (`<accentColors>`) en **10 datakleuren** (`<dataColors>`) in
  `resources/configs/watchface.xml`, conform Onyx/Prisma/Terranova/Velocita.
- Elke accentkleur heeft een **harmonische secundaire kleur** (interne tabel, zoals Mosaic's
  `SECONDARY_PALETTE`) voor glans, voortgangsbalken en naad-/spoor-highlights.
- **Contrastregels (geverifieerd, zie [Appendix B](#appendix-b--geverifieerde-contrastwaarden)):**
  elke accentkleur ≥ 4,5:1 op de eigen canvas- én plaat-/paneelkleur; elke datakleur ≥ 7:1;
  label-inkt (vaste constante per face) ≥ 4,5:1; hero ≥ 10:1.
- **Uitzondering Folio:** de stijl wisselt tussen papier en zwart, dus Folio heeft **twee** accent- en
  datatabellen (papier-set en zwart-set) die via een index-mapping aan dezelfde 16/10 editor-keuzes
  hangen. Zie [§3.5.6](#356-kleurpaletten).
- **4 presets** in de Connect IQ-instellingen (`ColorTheme`: `0 = On-watch colors` + 4 presets), plus
  optioneel een 5e entry `Pure AMOLED Black` (consistent met de bestaande premium faces).
- De native editor bewaart daarnaast configuraties via `configId`. `docs/MOSAIC.md` noemt "tot 4
  bewaarde configuraties"; dat aantal is **OS-gedrag en moet in de simulator geverifieerd worden**
  (zie [§6](#6-te-verifiëren-in-de-simulator--open-punten)). De 4 companion-presets zijn daarvan
  onafhankelijk en werken zonder die aanname.

### 2.3 Complicaties (gedeeld)

- **4–6 slots**; **slot 1 is altijd `allowAny="true"`** (de "prime"/kroon-slot, zodat ook
  third-party complicaties kunnen landen) en krijgt géén `<type>`-lijst (de checker
  `tools/check_face_resources.py` verbiedt die combinatie).
- Slots 2..n krijgen elk een **eigen default** plus de 26 native Garmin-types (zoals Mosaic), zodat
  geen twee slots hetzelfde standaardtype tonen.
- **Tap-to-configure:** `WatchFaceDelegate.onTap` → `hitTest` → `setSelectedComplication(slotId)`;
  de highlight loopt via `getComplicationDrawable()` met een eigen, scherm-gealigneerde `Drawable` +
  `BoundingBox` (huisconventie `TileHighlightDrawable`).
- **Hold-to-Launch:** `WatchFaceDelegate.onPress` → `Complications.exitTo(compId)`, met alle
  exception-types opgevangen (`ComplicationNotFoundException`, `AppNotInstalledException`,
  `PreviousOperationNotCompleteException`, `UnexpectedAppTypeException`, `InvalidValueException`,
  generiek).
- **Data:** `Complications.registerComplicationChangeCallback` + `subscribeToUpdates` per uniek id,
  uitsluitend in normale modus (niet in edit mode); `unsubscribeFromAllUpdates` in `onHide`/`onStop`.
- **Fallback:** ontbrekende of niet-beschikbare data toont `--` met een geldig label; nooit een
  exception, nooit een lege pod.
- **Lage batterij:** waarden van batterij-gerelateerde slots worden rood (`0xFF4557`, huisconventie)
  bij ≤ 20 %.
- **Hit-test:** rechthoekige slots via bounding box; niet-rechthoekige slots (Focal: annulaire
  sectoren; Kintsugi: scherven) via een geometrische test (hoek+straal respectievelijk
  punt-in-veelhoek), met de bounding box als editor-highlight.

### 2.4 Motion-budget (gedeeld)

- **Timer:** `Timer.Timer` op **67 ms (15 fps)** of **80 ms (12,5 fps)** — per face gekozen op basis
  van de animatiekost (zie [Appendix C](#appendix-c--animatiebudget-per-face)); altijd boven Garmin's
  minimuminterval van 50 ms. Fase via monotoon `System.getTimer()`, nooit via `System.getClockTime()`
  als tijdbron voor animatie.
- **Geen allocaties per frame:** alle punt-arrays, kleuren en strings worden vooraf berekend en
  gecached (huisconventie Mosaic: `_facetA`, `_batonPts`, `_diamondPts`, gecachede klokstrings).
- **Start alleen als:** zichtbaar **en** niet low-power **en** niet in edit mode.
- **Stop in:** `onHide()`, `onEnterSleep()`, low-power `onUpdate()`, `FaceApp.onStop()`; de tick
  stopt zichzelf (`onAnimTick` → `stopAnim()`) zodra een van die voorwaarden wegvalt.
- **Edit mode:** bij `_editMode == true` wordt de timer **nooit** gestart en wordt de animatiefase
  bevroren (`animMs = 0`, `subMs = 0`), zodat de editor een volledig statisch frame ziet. De
  highlight-drawable is statisch.
- **Slider-config (stijl/kleur/complicatie in de editor):** elke `onWatchFaceConfigEdited` past
  alleen de cache aan (`rebuildPaletteCache`, layout, complicaties) en vraagt één herrender aan; er
  wordt **geen** animatie herstart en geen fase gesprongen. Pas bij `committed == true` mag de
  animatie bij de volgende `onShow`/`onExitSleep` hervatten.
- **Connect-app-instellingen:** geen live preview, dus geen animatie-impact; `onSettingsChanged()`
  → `refreshAppSettings()` + `WatchUi.requestUpdate()`.
- **AOD:** volledig statisch. Timer gestopt, **0 px diff** na settle, minute-stepped burn-in shift
  volgens huisconventie (`dx = ((m % 5) − 2) · 3`, `dy = (((m / 5) % 5) − 2) · 3`, geschaald met de
  schermbreedte), altijd op exact `#000000`.
- **Kost per frame:** geen full-screen gradients, geen `drawText` met nieuwe strings, geen
  `fillPolygon` met meer dan ~40 punten per frame per element; alle "one-shot" animaties stoppen
  zichzelf en laten de timer uit als er niets beweegt (Folio, en deels Deck/Trace).

### 2.5 Implementatieconventies (gedeeld)

Elke nieuwe face krijgt exact dezelfde minimale structuur als `faces/mosaic`:

```
faces/<slug>/
├── manifest.xml                  minApiLevel 5.1.0, type="watchface", product fenix847mm,
│                                 permissies: SensorHistory + ComplicationSubscriber
├── monkey.jungle                 project.manifest + base.sourcePath/base.resourcePath
├── preview.html                  canvas-renderer op 454×454 voor alle stijlen (bron store-assets)
├── resources/
│   ├── configs/watchface.xml     <watchface-config>: styles, complications, accentColors, dataColors
│   ├── drawables/                drawables.xml + launcher_icon.png
│   ├── properties/properties.xml gegenereerd
│   ├── settings/settings.xml     gegenereerd
│   └── strings/strings.xml       gegenereerd
└── source/
    ├── FaceApp.mc                AppBase: edit-mode + configId-detectie, delegate, onStop-cleanup
    ├── FaceDelegate.mc           WatchFaceDelegate: editor-callbacks, onTap, onPress → exitTo
    ├── FaceView.mc               WatchFace: layout, stijlen, animatietimer, AOD, tekenwerk
    ├── Cfg.mc                    stijl-id's, slot-aantal, paletten, fontmaten, property-readers
    ├── <Slug>Layout.mc           slot-geometrie per stijl + hit-test + bounding boxes
    ├── <Slug>Highlight.mc        editor-highlight Drawable
    ├── ComplicationStore.mc      complicatie-data, formattering, veilige fallbacks, datum/klok
    └── <Slug>Tests.mc            (:test) layout-, bezel-, overlap-, hit-test-, palet- en AOD-tests
```

**Gegenereerde resources:** `tools/gen_face_settings.py` laadt automatisch élke
`tools/face_specs/<slug>.json` (geverifieerd: de generator leest de spec-dir in `FACES`), dus een
nieuwe face vraagt **geen** generator-wijziging — alleen een nieuwe spec-JSON met
`app_name`, `extra_strings` (stijl-, kleur- en datalabels) en `settings`.

**Checks:** `python3 tools/check_face_resources.py faces/<slug>` valideert o.a. structureel
`configs/watchface.xml`: precies één default style, unieke style-/complication-id's, een label per
style, `allowAny` niet gecombineerd met `<type>`, precies één default `<type>` per slot, geen
dubbele types, aanwezige `<accentColors>`/`<dataColors>` met precies één default en zonder dubbele
waarden, plus de regel dat elke `Cfg.num("<Key>")` in `source/*.mc` bestaat in `properties.xml`.

**Build:** `tools/build-all.sh <slug>` — **let op:** dat script heeft een hardcoded `TARGETS`- en
`case`-lijst; uitbreiden is een repo-brede follow-up (zie [§5.3](#53-repo-brede-follow-ups-buiten-scope-van-dit-document)).

**Tests (verplicht, naar voorbeeld van `MosaicTests.mc`):** alle stijlen × alle slots (a) binnen
r ≤ 210 px, (b) zonder overlap, (c) gutter ≥ 8 px, (d) hit-test van het slot-centrum geeft exact het
juiste slot-id, (e) alle paletwaarden uniek, (f) AOD-frame is statisch (twee opeenvolgende renders
identiek).

---

## 3. De vijf faces

### 3.1 Focal (`focal`) — Optics & Aperture

**Pitch:** de lens als horloge. Een concentrische lensvatting met een levende, octogonale iris; de
iris is de secondewijzer.

#### 3.1.1 Waarom dit een top-face kan worden (verkoopargumenten)

1. **Een handtekening die niemand heeft:** een echte, mechanisch ogende iris die per minuut opent en
   sluit. Dat is het soort "wow"-detail dat screenshots in de store laat klikken.
2. **Brede aantrekkingskracht:** fotografie/optica trekt zowel tech- als designpubliek, en de
   analoge uitstraling leest als een echt instrument in plaats van een dashboard.
3. **Vijf stijlen met echte analog/digitaal-spreiding** (2× analoog, 2× digitaal, 1× zwart), dus één
   aankoop dekt twee smaken.
4. **Vijf ruime annulaire pods** (≈ 100 px booglengte op r = 160) — meer ademruimte dan een
   rechthoekige tegel van gelijke breedte.
5. **Uitstekende AOD:** een hairline-iris op puur zwart is vrijwel gratis en ziet er duur uit.

#### 3.1.2 Signatuurconcept

| As | Keuze |
| --- | --- |
| Layout-skelet | **Concentrische lensvatting**: buitenring (uren/seconden) → pod-ring (onderboog) → iris-kamer (tijd). Geen raster, geen kaart, geen lijsten. |
| Geometrie | Octogonale iris met 8 bladen; **annulaire sector-pods** (36° per pod, r 112–190); knurling (120 micro-ticks) op de buitenring; 12 uur-batons. |
| Typografie | Gegraveerde schaal: korte, breed gespatieerde HOOFDLETTERS; alleen 12/3/6/9 als cijfer (16 px), overige uren als batons. Hero in een "zoeker"-kader. |
| Kleurwereld | Geanodiseerd matzwart `#0B0D10`, lensverf-oranje `#FF6A2B` als indexkleur, coating-violet `#9B7BFF` als glans, gravuur-wit `#F2F4F7`. |
| Achtergrondtextuur | Fijne draairingen (lathe rings, 1 px, 3–5 % helderder dan de basis) + micro-knurling; statisch gecached, geen gradient per frame. |
| Micro-interacties | Iris opent/sluit; "focus-index" loopt over de buitenring; elke pod vult een **belichtingsboog** langs de binnenrand; index geeft per seconde een korte puls. |
| Animatiekarakter | Mechanisch en precies: vloeiende cosinus-beweging van de iris, met een zachte "detent"-puls per seconde op de index. Geen vering, geen gloed. |

#### 3.1.3 Stijlen (5, on-watch)

| id | Label | Archetype | Korte beschrijving |
| --- | --- | --- | --- |
| 1 | `Prime Hybrid` *(default)* | Hybride (analoog + digitaal) | 8-bladige iris met korte wijzers erin; digitale tijd in een zoekerpil onder de naaf; 5 gevulde annulaire pods. |
| 2 | `Rangefinder Digital` | Digitaal | Hero 92 px op een "focus screen"-plaat, iris zichtbaar eromheen; 5 gevulde pods. |
| 3 | `Stopped-Down Analog` | Analoog | 6-bladige (hexagonale) iris op vaste stand; geen digitale pil; datum in de bovenboog; pods als hairline-sectoren met boog-voortgang. |
| 4 | `Wide-Open Digital` | Digitaal | Hero 104 px over de volle breedte, iris wijd open als zachte ring; pods compact (icoon + waarde, géén label). |
| 5 | `AMOLED Black Iris` | Analoog, `#000000` | Puur zwart: iris alleen als contouren, lumed wijzers, pods als hairline-sectoren met felle tekst. |

**Analog/digitaal:** volledig via de stijlen. **Geen `DialStyle` nodig** (stijlen 1/3/5 analoog,
2/4 digitaal).

#### 3.1.4 Layout per stijl (454×454, centrum 227,227)

Gedeelde schil (alle stijlen):

- **Buitenring r 194–210:** 12 uur-batons (4×14 px bij 12/3/6/9, 3×10 px elders), 60 minuut-ticks
  (2×6 px), 120 knurl-ticks (1×4 px, dim) tussen r 204–210.
- **Seconden-index:** felle markering 3×16 px die over r 192–210 loopt (1 omwenteling/minuut).
- **Pod-ring r 112–190:** 5 annulaire sectoren van 36° met 4° gutters, kompassysteem
  (0° = 12 uur, met de klok mee): `[82–118]`, `[122–158]`, `[162–198]`, `[202–238]`, `[242–278]`.
  Tekstblok per pod **verticaal gestapeld en rechtopstaand**: waarde 26 px (inkthoogte ≈ 18 px,
  ≤ 5 tekens ≈ 62 px breed) met de label 15 px (inkthoogte ≈ 11 px) eronder, 22 px
  centrum-op-centrum. Het blok is per sector op een **eigen ankerpunt** geplaatst (zie
  [Appendix D](#appendix-d--slot-geometrie-per-face-454454)) met ≥ 8 px vrije ruimte tot de
  sector-randen — niet op het zuivere centroïde, want bij de schuine sectoren (4:30 en 7:30) is het
  centroïde te krap. Voortgangsboog langs de binnenrand (r 118, 3 px).
- **Bovenboog (282°–78°):** alleen uur-batons + datum (18 px) op r 168 bij 0° (stijl 1/3/5).

Per stijl:

| Stijl | Iris | Tijd | Bijzonderheden |
| --- | --- | --- | --- |
| 1 `Prime Hybrid` | 8 bladen, opening r 52→96 (1 cyclus/min) | Wijzers: uur 72 px, minuut 100 px, naaf 6 px; zoekerpil `(177, 288, 100, 32)` met tijd 31 px | Pil-hoeken r ≤ 106 px, dus binnen de iris-kamer (r < 112). De pil wordt **boven** de wijzers getekend, zodat de minuutwijzer de tijd nooit afdekt |
| 2 `Rangefinder Digital` | 8 bladen, opening r 60→120 | Hero 92 px op (227, 196); plaat `(119, 136, 216, 120)` op 70 % zwart; datum 18 px op (227, 246) | Plaat garandeert contrast boven de iris |
| 3 `Stopped-Down Analog` | 6 bladen, opening vast r 70 | Wijzers: uur 72 px, minuut 100 px | Geen pil; datum in de bovenboog; pods hairline |
| 4 `Wide-Open Digital` | 8 bladen, opening vast r 96 | Hero 104 px op (227, 200) | Pods: icoon 22 px + waarde 24 px, geen label |
| 5 `AMOLED Black Iris` | 8 bladen als contour | Wijzers als stijl 1 | Canvas, iris en pod-interieurs exact `#000000` |

#### 3.1.5 Complicatieslots (5)

| Slot | Positie | Default | Opmerking |
| --- | --- | --- | --- |
| 1 | Sector `[162–198]` (6 uur, prime) | Battery | `allowAny="true"` |
| 2 | Sector `[202–238]` (7:30) | Steps | 26 native types |
| 3 | Sector `[122–158]` (4:30) | Heart Rate | 26 native types |
| 4 | Sector `[242–278]` (9 uur) | Body Battery | 26 native types |
| 5 | Sector `[82–118]` (3 uur) | Calories | 26 native types |

Hit-test: hoek + straal (punt in annulaire sector); editor-highlight via de bounding box van de
sector (bijv. sector `[82–118]` → bbox `(326, 201, 91, 116)`, alle bbox-hoeken r ≤ 192 px).

#### 3.1.6 Kleurpaletten

**16 accentkleuren (+ harmonische secundaire kleur):**

| # | Naam | Hex | Secundair |
| --- | --- | --- | --- |
| 1 | Lens Orange *(default)* | `#FF6A2B` | `#9B7BFF` |
| 2 | Index Red | `#FF4438` | `#FF8A3D` |
| 3 | Coating Violet | `#9B7BFF` | `#E055C8` |
| 4 | Coating Magenta | `#E055C8` | `#9B7BFF` |
| 5 | Heliopan Yellow | `#FFD23F` | `#FF8A3D` |
| 6 | Rangefinder White | `#F2F4F7` | `#9AA7B8` |
| 7 | Anodized Blue | `#3D8BFF` | `#7CE8FF` |
| 8 | Cyan Coating | `#2FE3E0` | `#3D8BFF` |
| 9 | Emerald | `#2FD67B` | `#C6F03C` |
| 10 | Lime | `#C6F03C` | `#2FD67B` |
| 11 | Amber | `#FFAA2B` | `#FF6A2B` |
| 12 | Rose | `#FF7A9C` | `#FFB86C` |
| 13 | Copper | `#E07A4B` | `#FFD23F` |
| 14 | Ice | `#7CE8FF` | `#3D8BFF` |
| 15 | Slate | `#9AA7B8` | `#D5DBE3` |
| 16 | Titanium | `#D5DBE3` | `#9AA7B8` |

**10 datakleuren:** Engraving White `#F2F4F7` *(default)*, Pure White `#FFFFFF`, Warm White
`#F5F1E8`, Ice Tint `#DCEBFF`, Silver `#C9D1D9`, Sand `#EADFC8`, Mint `#C8F5E0`, Lilac `#DDD0FF`,
Amber Tint `#FFD9A8`, Slate `#AEB7C2`.

**Vaste constanten:** canvas `#0B0D10`, plaat `#12151A`, irisblad `#1B2028`, label-inkt `#AEB7C2`,
lage-batterij `#FF4557`.

**4 presets (`ColorTheme`):** `0 On-watch colors` · `1 Lens Orange` (`#FF6A2B` / `#9B7BFF` /
`#F2F4F7`) · `2 Coating Violet` (`#9B7BFF` / `#E055C8` / `#F2F4F7`) · `3 Anodized Blue`
(`#3D8BFF` / `#7CE8FF` / `#DCEBFF`) · `4 Titanium Mono` (`#D5DBE3` / `#9AA7B8` / `#F2F4F7`) ·
optioneel `5 Pure AMOLED Black`.

#### 3.1.7 Typografie

| Rol | Font | Grootte | Kleur |
| --- | --- | --- | --- |
| Hero (stijl 2) | Roboto Condensed Bold | 92 px | data |
| Hero (stijl 4) | Roboto Condensed Bold | 104 px | data |
| Zoekerpil (stijl 1) | Roboto Condensed Bold | 31 px | data |
| Pod-waarde | Roboto Condensed Bold | 26 px (compact 21 px) | data |
| Pod-label | Roboto Condensed Bold | 15 px | label-inkt |
| Datum | Roboto Condensed Bold | 18 px | label-inkt |
| Uurcijfers 12/3/6/9 | Roboto Condensed Bold | 16 px | data |

Hero en wijzers krijgen een 2 px donkere contour (`#05070A`) waar ze over irisbladen lopen.

#### 3.1.8 Animaties per stijl

| Element | Beweging | Duur / easing | fps | Kost |
| --- | --- | --- | --- | --- |
| Iris (8 of 6 bladen) | Opening r volgt `0,5 − 0,5·cos(2π·sec/60)` | continu, 1 cyclus/min | 15 | 8 polygonen, vooraf berekend |
| Seconden-index | Lineaire omwenteling over de buitenring | continu | 15 | 1 lijn + 1 driehoek |
| Index-puls | Helderheidspuls bij elke seconde | 120 ms, ease-out | 15 | 0 extra calls (kleur) |
| Pod-voortgangsboog | Van oude naar nieuwe fractie | 650 ms, cubic ease-out | 15 | 5 bogen |
| Wijzers | Analoge tijd, seconde via index | continu | 15 | 2 polygonen |
| Stijl 3 | Iris vast → alleen index + pods | — | 15 | lager |
| Stijl 5 | Identiek aan stijl 1, maar zonder vulling | — | 15 | lager |

Totaal ≤ 14 draw-calls per frame boven de statische laag. **Edit mode:** iris en index bevriezen op
een vaste stand (r = 70) zodat de editor een rustig beeld toont.

#### 3.1.9 AOD-gedrag

Volledig statisch, timer gestopt, canvas exact `#000000`.
- Stijl 1/3/5 (analoog): dimme uur- en minuutwijzer (geen seconden), iris als **één** hairline op
  vaste stand, 12 dimme uur-batons.
- Stijl 2/4 (digitaal): hero 86 px gedimd + datum + batterijregel.
- Burn-in shift: minute-stepped, huisconventie. Doel: 0 px diff na settle.

#### 3.1.10 Minimale implementatiestructuur

```
faces/focal/
├── manifest.xml · monkey.jungle · preview.html
├── resources/{configs/watchface.xml, drawables/, properties/, settings/, strings/}
└── source/
    ├── FaceApp.mc · FaceDelegate.mc
    ├── Cfg.mc                STYLE_PRIME_HYBRID=1 … STYLE_BLACK_IRIS=5, SLOT_COUNT=5,
    │                         ACCENT_PALETTE[16], SECONDARY_PALETTE[16], fonts, property-readers
    ├── FocalLayout.mc        SECTORS[5] = [a0, a1, rIn, rOut], fillScaled(), hitTestSector(),
    │                         boundingBoxForSector()
    ├── FocalHighlight.mc     editor-highlight voor één sector (waarde/label/boog)
    ├── ComplicationStore.mc  (gedeelde logica, gekopieerd conform Mosaic)
    ├── FaceView.mc           drawOuterRing(), drawIris(blades, opening), drawPods(),
    │                         drawHero()/drawHands(), drawAlwaysOn()
    └── FocalTests.mc         sectoren binnen r ≤ 210, geen overlap, hit-test, palet, AOD-statisch
```

`watchface.xml`: 5 `<style>` (id 1 default), 5 `<complication>` (id 1 `allowAny`), 16
`<accentColors>` (default `#FF6A2B`), 10 `<dataColors>` (default `#F2F4F7`).

`settings` (via `tools/face_specs/focal.json`): `ColorTheme` (0 + 4 presets + optioneel Pure Black),
`IrisMotion` (boolean), `TimeFormat`, `ShowSeconds`, `ShowDate`, `DateFormat`, `AodContent`,
`BurnInShift`, `CalGoal`, `HrMax`.

`preview.html`: canvas-renderer met alle 5 stijlen, inclusief de iris-cyclus (een stijl toont de iris
op 3 standen) — bron voor `docs/assets/focal-*.png`.

#### 3.1.11 Risico's en open punten

- **Hoogste technische risico van de set:** annulaire sectoren vragen `fillPolygon` met
  vooraf berekende boogpunten en een sector-hit-test; de editor-highlight verwacht een
  `BoundingBox` (die hier groter is dan de getekende vorm — acceptabel, maar te verifiëren).
- Irisbladen mogen de pod-tekst nooit raken: de pods liggen buiten r 112, de iris binnen r 108.
- Tekst op de bovenboog is bewust **niet** geroteerd (geen glyph-rotatie in `Dc`): alleen 12/3/6/9
  als rechtopstaande cijfers.

---

### 3.2 Kintsugi (`kintsugi`) — Urushi-lak & gouden naden

**Pitch:** één stuk zwart lak dat gebroken en met goud geheeld is. De breuklijnen zijn de enige
structuur; elke naad "heelt" wanneer zijn data verandert.

#### 3.2.1 Waarom dit een top-face kan worden (verkoopargumenten)

1. **Een verhaal in plaats van een thema:** kintsugi (Japans herstelambacht) geeft de face een
   emotionele, premium lading die een puur technische face mist.
2. **Goud-op-zwart is een bewezen bestseller-kleurwereld**, maar de *geometrie* (onregelmatige
   scherven, geen kaders, geen ringen) is in de store zeldzaam.
3. **Rustige, asymmetrische compositie** met een grote ononderbroken tijdplaat → maximale
   leesbaarheid en een "rustige luxe"-uitstraling.
4. **De naad-animatie is subtiel en goedkoop** (één highlight per dataverandering), wat de face
   batterijvriendelijk maakt.
5. **Een vermiljoen zegel als `allowAny`-slot** is een opvallend, gedenkwaardig detail.

#### 3.2.2 Signatuurconcept

| As | Keuze |
| --- | --- |
| Layout-skelet | **Asymmetrische breuk**: één grote bovenplaat (tijd) + 4 scherven eronder + 1 zegel linksboven. Geen raster, geen ringen, geen kaders — de naden zijn de enige structuur. |
| Geometrie | Onregelmatige veelhoeken; licht gekartelde naden (3–5 knikpunten, 3–4 px); **gouden nietjes** (staples) als uurmarkeringen; een vierkant zegel met afgeronde hoeken. |
| Typografie | Rustig en breed gespatieerd; HOOFDLETTERS-labels; hero met een dunne gouden onderstreping; geen afkortingen met punt. |
| Kleurwereld | Urushi-zwart `#080706` (warme ondertoon), kintsugi-goud `#E8C27A`, vermiljoen `#C6362A` (zegel) / `#E0483A` (accent), beenwit `#F4EFE6`. |
| Achtergrondtextuur | Lak: zeer subtiele warme spikkeling (2–3 %), goudstof langs de naden (1 px heldere puntjes), geen harde randen, geen gradient. |
| Micro-interacties | Naad **heelt** (gouden glans loopt over de naad) wanneer de bijbehorende waarde verandert; zegel **stempelt** (schaal 1,06 → 1,0) bij verandering; een gouden **seconden-spark** reist over de hoofdnaad. |
| Animatiekarakter | Traag en ceremonieel: one-shot bewegingen plus één trage, spaarzame glans langs een naad en één rustige seconden-spark. Geen vering, geen gloed. |

#### 3.2.3 Stijlen (5, on-watch)

| id | Label | Archetype | Korte beschrijving |
| --- | --- | --- | --- |
| 1 | `Urushi Analog` *(default)* | Analoog | Grote bovenplaat met gouden wijzers (r 78) en nietjes-uurmarkeringen; datum rechtsboven; 4 scherven in één rij + zegel. |
| 2 | `Kintsugi Digital` | Digitaal | Zelfde plaat, hero 92 px met gouden onderstreping + datum erboven; 4 scherven + zegel. |
| 3 | `Shard Stack` | Digitaal | Kortere plaat (hero 84 px) met de 4 scherven als **2×2** (ruimer per scherf) en bredere naden; kleiner zegel. |
| 4 | `Mended Hybrid` | Hybride | Grootste plaat: wijzers (r 80) + digitale tijd 31 px eronder; 4 scherven in één rij + zegel. |
| 5 | `AMOLED Black Lacquer` | Analoog, `#000000` | Puur zwart: naden als gouden hairlines, geen laktextuur, lumed wijzers, scherven als hairline-veelhoeken. |

**Analog/digitaal:** via de stijlen (1/5 analoog, 2/3 digitaal, 4 hybride). **Geen `DialStyle`.**

#### 3.2.4 Layout per stijl (454×454)

Gedeeld: **hoofdnaad** (gekarteld) loopt van links naar rechts over het midden:
`(40,250) → (120,262) → (190,248) → (260,268) → (330,252) → (414,240)` (stijl 1/2/5) of op y ≈ 205
(stijl 3) of y ≈ 264 (stijl 4). Onder de hoofdnaad verdelen 3 verticale, gekartelde naden de
scherven.

| Stijl | Plaat | Tijd | Zegel (slot 1) | Scherven (slots 2–5) |
| --- | --- | --- | --- | --- |
| 1 | y 60–250 | Wijzers centrum (240,160), r 78 (uur 54, minuut 74); datum 18 px op (330, 96) | `(68, 92, 80, 80)` | Rij: `(55,268,76,70)` · `(139,274,84,70)` · `(231,274,84,70)` · `(323,268,76,70)` |
| 2 | y 60–250 | Hero 92 px op (258, 178); datum 18 px op (258, 108) | `(68, 92, 80, 80)` | idem stijl 1 |
| 3 | y 55–205 | Hero 84 px op (262, 160); datum 18 px op (262, 96) | `(70, 90, 76, 76)` | 2×2: `(83,212,140,82)` · `(231,212,140,82)` · `(98,302,122,80)` · `(230,302,122,80)` |
| 4 | y 55–262 | Wijzers centrum (240,152), r 80 (uur 56, minuut 76); digitale tijd 31 px op (240, 246) | `(68, 92, 80, 80)` | idem stijl 1 |
| 5 | y 60–250 | idem stijl 1, puur zwart | idem stijl 1 | idem stijl 1 |

De scherf-**veelhoek** (onregelmatig, met gekartelde zijranden) is de zichtbare vorm; de opgegeven
rechthoek is het **tekstblok + hit-rect** daarbinnen. Alle hoeken r ≤ 209 px (geverifieerd).

#### 3.2.5 Complicatieslots (5)

| Slot | Positie | Default | Opmerking |
| --- | --- | --- | --- |
| 1 | Zegel (linksboven) | Battery | `allowAny="true"`; vierkant, dus ideaal voor third-party iconen |
| 2 | Scherf 1 (linksonder) | Steps | 26 native types |
| 3 | Scherf 2 | Heart Rate | 26 native types |
| 4 | Scherf 3 | Body Battery | 26 native types |
| 5 | Scherf 4 (rechtsonder) | Calories | 26 native types |

#### 3.2.6 Kleurpaletten

**16 accentkleuren (+ secundair):**

| # | Naam | Hex | Secundair |
| --- | --- | --- | --- |
| 1 | Kintsugi Gold *(default)* | `#E8C27A` | `#F5DDA8` |
| 2 | Shu Vermilion | `#E0483A` | `#E8C27A` |
| 3 | Champagne | `#F0D9A8` | `#E8C27A` |
| 4 | Copper | `#D9814A` | `#F0D9A8` |
| 5 | Persimmon | `#FF7A3D` | `#FFC24A` |
| 6 | Ai Indigo | `#6A87F5` | `#7CA8FF` |
| 7 | Asagi Teal | `#3FB8AF` | `#7FCFA8` |
| 8 | Matcha | `#8FBF4A` | `#C6F03C` |
| 9 | Washi White | `#F4EFE6` | `#C8BEAE` |
| 10 | Sumi Grey | `#A9A297` | `#D5DBE3` |
| 11 | Platinum | `#D5DBE3` | `#A9A297` |
| 12 | Amethyst | `#9B7BFF` | `#FF9DB8` |
| 13 | Sakura | `#FF9DB8` | `#FFD3DE` |
| 14 | Ochre | `#C99A3E` | `#E8C27A` |
| 15 | Celadon | `#7FCFA8` | `#3FB8AF` |
| 16 | Moon Blue | `#7CA8FF` | `#A9C8F5` |

**10 datakleuren:** Bone `#F4EFE6` *(default)*, Pure White `#FFFFFF`, Warm Ivory `#EFE6D2`, Pale
Gold `#F5E3BE`, Silver `#CBD2DA`, Ash `#B8B2A6`, Mist Blue `#C6D8FF`, Sakura Mist `#FFD3DE`,
Celadon Mist `#C9F0DC`, Slate `#9AA3AE`.

**Vaste constanten:** canvas `#080706`, plaat `#0D0B09`, **zegelvulling `#C6362A`** (met
beentekst `#FFF4EC` → 4,90:1), label-inkt `#C8BEAE`, lage-batterij `#FF4557`.

**4 presets:** `0 On-watch colors` · `1 Kintsugi Gold` (`#E8C27A` / `#F5DDA8` / `#F4EFE6`) ·
`2 Shu Vermilion` (`#E0483A` / `#E8C27A` / `#F4EFE6`) · `3 Celadon` (`#7FCFA8` / `#3FB8AF` /
`#F4EFE6`) · `4 Sumi Mono` (`#D5DBE3` / `#A9A297` / `#F4EFE6`) · optioneel `5 Pure AMOLED Black`.

#### 3.2.7 Typografie

| Rol | Font | Grootte | Kleur |
| --- | --- | --- | --- |
| Hero (stijl 2) | Roboto Condensed Bold | 92 px | data |
| Hero (stijl 3) | Roboto Condensed Bold | 84 px | data |
| Digitale tijd (stijl 4) | Roboto Condensed Bold | 31 px | data |
| Zegel-waarde | Roboto Condensed Bold | 22 px (compact) | `#FFF4EC` op zegelvulling |
| Scherf-waarde | Roboto Condensed Bold | 26 px (compact 22 px) | data |
| Scherf-label | Roboto Condensed Bold | 15 px | label-inkt |
| Datum | Roboto Condensed Bold | 18 px | label-inkt |

De zegel is gevuld (`#C6362A`) met beentekst; de naad-accentkleur `#E0483A` wordt nooit als
kleine tekst op zwart gebruikt zonder de 4,5:1-controle (4,94:1, geverifieerd).

#### 3.2.8 Animaties per stijl

| Element | Beweging | Duur / easing | fps | Kost |
| --- | --- | --- | --- | --- |
| Seconden-spark | Gouden vonk reist van links naar rechts over de hoofdnaad | continu, 1 omwenteling/min | 12,5 | 1 kort segment |
| Naad-genezing | Gouden glans loopt van scherf naar plaat over de naad | 900 ms, ease-in-out | 12,5 | 1 polyline-segment per naad |
| Zegel-stempel | Schaal 1,06 → 1,0 + korte helderheidspuls | 220 ms, ease-out | 12,5 | 1 rechthoek |
| Trage naadglans | Eén naad tegelijk, heel langzaam | 1 glans per ~20 s | 12,5 | 1 segment |
| Scherf-voortgang | Dunne gouden lijn langs de scherf-rand | 650 ms, cubic ease-out | 12,5 | 4 lijnen |
| Wijzers (1/4/5) | Analoge tijd, **zonder** secondewijzer | per minuut | — | 0 (statisch tussen minuten) |

De **hoofdnaad is de secondenschaal**: de spark is de enige continue beweging, alle overige
bewegingen zijn one-shot. **Edit mode:** alle naden statisch, geen glans, spark gepauzeerd op de
linkerrand.

#### 3.2.9 AOD-gedrag

Statisch, `#000000`, 0 px diff.
- Stijl 1/4/5: dimme gouden wijzers (geen seconden, geen spark), **alleen de hoofdnaad** als
  hairline, datum + batterij als regel.
- Stijl 2/3: hero 84 px gedimd + batterijregel; scherven, zegel en spark vervallen (geen ruis in
  AOD).
- Burn-in shift: minute-stepped.

#### 3.2.10 Minimale implementatiestructuur

```
faces/kintsugi/
├── manifest.xml · monkey.jungle · preview.html
├── resources/{configs/watchface.xml, drawables/, properties/, settings/, strings/}
└── source/
    ├── FaceApp.mc · FaceDelegate.mc
    ├── Cfg.mc                5 stijl-id's, SLOT_COUNT=5, SEAL_FILL, ACCENT/SECONDARY/DATA-tabellen
    ├── KintsugiLayout.mc     PLATE_POLY per stijl, SEAM_POLYLINES, SHARD_RECTS per stijl,
    │                         pointInPolygon(), hitTest()
    ├── KintsugiHighlight.mc  highlight per scherf/zegel (veelhoek of rechthoek)
    ├── ComplicationStore.mc
    ├── FaceView.mc           drawLacquer(), drawSeams(), drawShards(), drawSeal(),
    │                         drawPlateTime(), drawAlwaysOn()
    └── KintsugiTests.mc      scherven/zegel binnen r ≤ 210, geen overlap, gutter ≥ 8,
                              punt-in-veelhoek hit-test, palet, AOD-statisch
```

`watchface.xml`: 5 styles, 5 complications (id 1 `allowAny`), 16 accents (default `#E8C27A`),
10 data (default `#F4EFE6`).

`settings`: `ColorTheme`, `SeamShimmer` (boolean), `TimeFormat`, `ShowSeconds`, `ShowDate`,
`DateFormat`, `AodContent`, `BurnInShift`, `CalGoal`, `HrMax`.

#### 3.2.11 Risico's en open punten

- Onregelmatige veelhoeken vragen `fillPolygon` met een vaste punt-array per stijl; de naad-volgorde
  moet deterministisch zijn (geen random per frame).
- De tekstblokken moeten **binnen** de scherf-veelhoek blijven: de testsuite moet per stijl
  verifiëren dat alle vier de hoeken van het tekstblok in de veelhoek liggen.
- De zegel is 72–80 px: derde-partij-complicaties met lange waarden moeten compact formatteren
  (≤ 5 tekens).

---

### 3.3 Deck (`deck`) — Hi-fi instrumentenrack

**Pitch:** een horizontale instrumentenrack met twee VU-meters met echte naalden, een mechanische
bandteller als tijd en twee langzaam draaiende spoelen.

#### 3.3.1 Waarom dit een top-face kan worden (verkoopargumenten)

1. **VU-naalden met veerballistiek** zijn een tastbare micro-interactie die geen enkele bestaande
   face heeft (Vesper gebruikt bogen, Velocita LED-balken, Pulse een ECG-strip).
2. **Het audio/hi-fi-thema is zeldzaam in de Connect IQ-store** → weinig concurrentie en een
   duidelijke doelgroep.
3. **De tabulaire bandteller is extreem leesbaar** (vaste vakken, geen verspringende cijfers).
4. **Zes slots** met een ruime verdeling: twee grote VU-vensters (144×104) + vier pods.
5. **Amber-op-houtskool met geborsteld aluminium** is een eigen, warme kleurwereld die zich
   onderscheidt van de neon- en goud-faces in de collectie.

#### 3.3.2 Signatuurconcept

| As | Keuze |
| --- | --- |
| Layout-skelet | **Drie horizontale banden**: tellerband (boven) → twee VU-vensters naast elkaar (midden) → rij van vier pods (onder). Geen ringen, geen kaart, geen diagonaal. |
| Geometrie | Rechthoeken met afgeronde hoeken (r 10–14); naalden over een 120°-boogschaal; trommel-teller (cijfervakken); spoelen (cirkels met 3 gaten). |
| Typografie | Tabulaire cijfers in vaste vakken; labels in HOOFDLETTERS met wijde spatiëring; dubbele punt als twee puntjes. |
| Kleurwereld | Houtskool `#141416`, paneel `#1C1D21`, geborsteld aluminium `#2A2C31`/`#C8CCD2`, VFD-amber `#FFB02E`, warm wit `#F5F1E8`, redline `#FF4A3D`. |
| Achtergrondtextuur | Geborsteld metaal (horizontale 1 px strepen, 2–4 % variatie, statisch gecached) + geperforeerd rooster (stippenraster) in de tellerband. |
| Micro-interacties | Naalden met **veerballistiek** (lichte overshoot); trommelrol bij minuutwissel; pods met "level"-balk; spoelen draaien traag (stijl 3). |
| Animatiekarakter | Fysiek en veer-gedempt: korte, one-shot bewegingen met overshoot, plus één trage continue spoelrotatie. |

#### 3.3.3 Stijlen (5, on-watch)

| id | Label | Archetype | Korte beschrijving |
| --- | --- | --- | --- |
| 1 | `Rack Digital` *(default)* | Digitaal | Tellerband met hero 76 px + seconden-trommel; 2 VU-vensters; 4 pods; geperforeerd rooster in de band. |
| 2 | `Slide-Rule Analog` | Analoog (lineair) | Lineaire uur- en minuutschaal met 2 naalden + kleine teller 31 px; 2 VU; 4 pods; geen spoelen. |
| 3 | `Reel-to-Reel` | Digitaal (design-forward) | Twee grote spoelen (r 38) met de teller 48 px ertussen; 2 VU; 4 pods. |
| 4 | `Studio Minimal` | Digitaal, minimaal | Geen textuur, hairline-panelen, teller 76 px, dunne naalden, pods als hairline-chips. |
| 5 | `AMOLED Black Rack` | Digitaal, `#000000` | Puur zwart: hairline-vensters, amber/wit gloeiende naalden, teller in warm wit. |

**Analog/digitaal:** stijlen 1/3/4/5 digitaal, stijl 2 analoog. **Extra `DialStyle` is hier zinvol:**
`DialStyle` (0 = *Teller*, 1 = *Lineaire naalden*) wisselt in stijl 1, 4 en 5 de bovenband tussen
teller en lineaire schaal — een echte extra keuze zonder de stijlen te dupliceren. Stijl 2 en 3
negeren `DialStyle`.

#### 3.3.4 Layout per stijl (454×454)

Gedeeld (alle stijlen):

- **VU-vensters:** links `(76, 170, 144, 104)`, rechts `(234, 170, 144, 104)` — gutter 14 px.
  Inhoud per venster: 120°-boogschaal met 5 streepjes + redline-zone (≥ 85 %), naald, waarde 26 px,
  label 15 px.
- **Pods (4):** `(59,282,78,70)` · `(145,282,78,70)` · `(231,282,78,70)` · `(317,282,78,70)`,
  gutter 8 px, hoeken r ≤ 209,4 px.

| Stijl | Bovenband | Tijd | Bijzonderheden |
| --- | --- | --- | --- |
| 1 | Tellerband `(96, 66, 262, 94)` | Hero 76 px op (190, 113); seconden-trommel `(286, 86, 58, 54)` met 36 px cijfers | Roostertextuur in de band; geen spoelen |
| 2 | Lineaire schaal in dezelfde band | Uurschaal (12 stappen, met 12/3/6/9 als cijfers 16 px) op y 74–100 en minuutschaal (60 stappen) op y 108–150, beide over x 106–270; teller 31 px op (316, 113) | Geen spoelen; de schaal is de "slide rule" |
| 3 | Spoelen r 38 op (122, 124) en (332, 124); teller `(168, 106, 118, 52)` | Teller 48 px op (227, 132) | Design-forward: de spoelen dragen het beeld |
| 4 | Tellerband idem stijl 1 | Hero 76 px | Geen textuur, hairline-panelen |
| 5 | Tellerband idem stijl 1 | Hero 76 px | Alles hairline op `#000000` |

#### 3.3.5 Complicatieslots (6)

| Slot | Positie | Default | Opmerking |
| --- | --- | --- | --- |
| 1 | VU-links | Battery | `allowAny="true"`; grootste vlak (144×104) |
| 2 | VU-rechts | Heart Rate | Naald = % van `HrMax` |
| 3 | Pod 1 | Steps | Naald/balk = % van doel |
| 4 | Pod 2 | Body Battery | % |
| 5 | Pod 3 | Calories | % van `CalGoal` |
| 6 | Pod 4 | Current Temperature | Lineaire schaal −10…40 °C |

**Naald-mapping:** elke VU-naald toont de *fractie* van de bijbehorende waarde; de waarde zelf
staat altijd als tekst (26 px) in het venster, zodat de naald sfeer + trend geeft en nooit de enige
informatiedrager is.

#### 3.3.6 Kleurpaletten

**16 accentkleuren (+ secundair):**

| # | Naam | Hex | Secundair |
| --- | --- | --- | --- |
| 1 | VFD Amber *(default)* | `#FFB02E` | `#FF7A3D` |
| 2 | Tube Orange | `#FF7A3D` | `#FFB02E` |
| 3 | Redline | `#FF4A3D` | `#FFB02E` |
| 4 | Phosphor Green | `#5BE37A` | `#2FE0D8` |
| 5 | Cyan VFD | `#2FE0D8` | `#4D9BFF` |
| 6 | Blue VFD | `#4D9BFF` | `#A77BFF` |
| 7 | Violet VFD | `#A77BFF` | `#FF5CB8` |
| 8 | Magenta VFD | `#FF5CB8` | `#FF8FA3` |
| 9 | Warm White | `#F5F1E8` | `#C8CCD2` |
| 10 | Aluminium | `#C8CCD2` | `#F5F1E8` |
| 11 | Brass | `#D9A441` | `#FFB02E` |
| 12 | Copper | `#D98A4E` | `#FFB02E` |
| 13 | Rose | `#FF8FA3` | `#FF5CB8` |
| 14 | Lime | `#C8F53B` | `#5BE37A` |
| 15 | Ice | `#8FE4FF` | `#4D9BFF` |
| 16 | Slate | `#9AA3AE` | `#C8CCD2` |

**10 datakleuren:** Warm White `#F5F1E8` *(default)*, Pure White `#FFFFFF`, Aluminium `#D5D9DF`,
Amber Tint `#FFDFA8`, Mint `#C8F5E0`, Ice `#CFE9FF`, Lilac `#DCD0FF`, Blush `#FFD3DA`, Sand
`#EADFC8`, Slate `#A9AEB8`.

**Vaste constanten:** canvas `#141416`, paneel `#1C1D21`, geborsteld `#2A2C31`, label-inkt
`#A9AEB8`, redline `#FF4A3D`, lage-batterij `#FF4557`.

**4 presets:** `0 On-watch colors` · `1 VFD Amber` (`#FFB02E` / `#FF7A3D` / `#F5F1E8`) ·
`2 Phosphor Green` (`#5BE37A` / `#2FE0D8` / `#F5F1E8`) · `3 Redline` (`#FF4A3D` / `#FFB02E` /
`#F5F1E8`) · `4 Aluminium Mono` (`#C8CCD2` / `#F5F1E8` / `#F5F1E8`) · optioneel `5 Pure AMOLED Black`.

#### 3.3.7 Typografie

| Rol | Font | Grootte | Kleur |
| --- | --- | --- | --- |
| Hero (teller) | Roboto Condensed Bold, tabulair | 76 px | data |
| Hero (stijl 3) | Roboto Condensed Bold | 48 px | data |
| Seconden-trommel | Roboto Condensed Bold | 36 px | secundair accent |
| Kleine teller (stijl 2) | Roboto Condensed Bold | 31 px | data |
| VU-waarde | Roboto Condensed Bold | 26 px | data |
| VU-label / pod-label | Roboto Condensed Bold | 15 px | label-inkt |
| Pod-waarde | Roboto Condensed Bold | 26 px (compact 22 px) | data |
| Schaalcijfers 12/3/6/9 (stijl 2) | Roboto Condensed Bold | 16 px | data |
| Datum | Roboto Condensed Bold | 18 px | label-inkt |

#### 3.3.8 Animaties per stijl

| Element | Beweging | Duur / easing | fps | Kost |
| --- | --- | --- | --- | --- |
| VU-naalden (2) | Veer-gedempt naar de nieuwe fractie, met lichte overshoot | 700 ms, gedempte veer | 12,5 | 2 lijnen + 2 vullingen |
| Pod-level-balken (4) | Cubic ease-out | 650 ms | 12,5 | 4 balken |
| Trommelrol (minuutwissel) | Cijfer rolt in het vak | 400 ms, ease-in-out | 12,5 | 1–2 cijfers |
| Spoelen (stijl 3) | Continue rotatie | 1 omwenteling / 180 s | 12,5 | 2× 3 gaten + 1 marker |
| Lineaire naalden (stijl 2 / `DialStyle=1`) | Uur- en minuutnaald schuiven over de schaal | continu | 12,5 | 2 lijnen |
| Stijl 4/5 | Alleen naalden + balken (geen spoelen) | — | 12,5 | lager |

De timer mag uit zodra naalden, balken en trommel klaar zijn — behalve in stijl 3 (draaiende spoelen)
en in stijl 2 of bij `DialStyle = 1` (lineaire naalden). **Edit mode:** naalden bevroren op hun
doelwaarde, spoelen stil.

#### 3.3.9 AOD-gedrag

Statisch, `#000000`, 0 px diff.
- Stijl 1/3/4/5: teller in gedimd warm wit (76 px) + datum + batterij; VU-vensters vervallen
  (naalden zouden in AOD als ruis lezen).
- Stijl 2: lineaire schaal met twee dimme naalden + kleine teller.
- Burn-in shift: minute-stepped.

#### 3.3.10 Minimale implementatiestructuur

```
faces/deck/
├── manifest.xml · monkey.jungle · preview.html
├── resources/{configs/watchface.xml, drawables/, properties/, settings/, strings/}
└── source/
    ├── FaceApp.mc · FaceDelegate.mc
    ├── Cfg.mc                5 stijl-id's, SLOT_COUNT=6, DIAL_STYLE, paletten, fonts
    ├── DeckLayout.mc         BAND_RECT, VU_RECTS[2], POD_RECTS[4], REEL_CIRCLES, hitTest()
    ├── DeckHighlight.mc      highlight per VU-venster of pod
    ├── ComplicationStore.mc  + fractie-mapping (doel/HrMax/temperatuurschaal)
    ├── FaceView.mc           drawBrushed(), drawCounter(), drawVU(needleAngle),
    │                         drawSlideRule(), drawReels(), drawPods(), drawAlwaysOn()
    └── DeckTests.mc          6 slots binnen r ≤ 210, gutter ≥ 8, hit-test, naald-mapping,
                              palet, AOD-statisch
```

`watchface.xml`: 5 styles, 6 complications (id 1 `allowAny`), 16 accents (default `#FFB02E`),
10 data (default `#F5F1E8`).

`settings`: `ColorTheme`, `DialStyle` (0 Teller / 1 Lineaire naalden), `NeedleMotion` (boolean),
`TimeFormat`, `ShowSeconds`, `ShowDate`, `DateFormat`, `AodContent`, `BurnInShift`, `CalGoal`,
`HrMax`.

#### 3.3.11 Risico's en open punten

- De lineaire minuutschaal (60 stappen over ~250 px ≈ 4 px per minuut) is als *exacte* minuutlezing
  te grof; daarom staat er altijd een teller (31 px) naast. Dat is een bewuste,
  gedocumenteerde afweging.
- Stijl 3 heeft een 48 px teller (onder de 76 px hero-regel): stijl 3 is expliciet de
  design-forward variant; de minimumregel voor de *hero* geldt hier als "≥ 44 px, met een
  tweede, grotere leesbron elders" — **te bevestigen in review** (zie [§6](#6-te-verifiëren-in-de-simulator--open-punten)).
- Zes slots op een rond scherm: de pods zijn 78×70 px; dat is de ondergrens van de
  pod-regel (76×70).

---

### 3.4 Trace (`trace`) — Printplaat & signaalroutes

**Pitch:** een matte zwarte printplaat. Een afgeschuinde chip in het midden met de tijd, zes pads
eromheen als complicaties, 45°-gerouteerde sporen ertussen en een stroomlus die als secondewijzer
rond de chip loopt.

#### 3.4.1 Waarom dit een top-face kan worden (verkoopargumenten)

1. **Het PCB-thema met 45°-routing is uniek in de collectie** en spreekt een grote
   engineer-/maker-doelgroep aan.
2. **De stroompuls-animatie is goedkoop én duidelijk:** één pakketje per spoor, per dataverandering.
3. **Zes pads + chip = hoge datadichtheid zonder ruis**, omdat alle pads even groot zijn (76×76 px) en de
   silkscreen-typografie bewust geen designators bevat.
4. **De stroomlus als secondewijzer** is een slimme vondst: de seconden staan buiten de leeszone van
   de tijd, precies waar je ze niet hoeft te lezen.
5. **Zwart + immersie-zilver + signaalgroen** is een sterke, eigen palet die niet lijkt op de
   neon- of goud-faces.

#### 3.4.2 Signatuurconcept

| As | Keuze |
| --- | --- |
| Layout-skelet | **Chip + perifere pads**: afgeschuind vierkant in het midden (tijd), 6 pads eromheen (4 kardinaal + 2 diagonaal), sporen met 90°/45°-routing, een afgeschuinde stroomlus rond de chip. |
| Geometrie | 45°-afschuiningen, pads (afgeronde rechthoeken met twee soldeer-ogen), via's (kleine cirkels met ring), sporen 2 px met 45°-knikken. |
| Typografie | Silkscreen-caps: HOOFDLETTERS met wijde spatiëring, waarden in een "component"-blok. **Geen** designators (`R1`, `C7`) — dat zou micro-labelruis zijn. |
| Kleurwereld | Matzwart soldeermasker `#0A0D0B`, bord `#121614`, immersie-zilver `#C9D1D6`, signaalgroen `#3BE38A`, silkscreen-wit `#E9EEF0`. |
| Achtergrondtextuur | Maskerglans (2–3 subtiele diagonale vegen) + "ground plane"-hatch (fijne 45°-lijnen, ~4 % contrast) in de hoeken; statisch. |
| Micro-interacties | Stroompuls over het spoor naar de pad bij dataverandering; pad "reflowt" (korte gloed); de stroomlus-dot tikt per seconde. |
| Animatiekarakter | Discreet en pakket-achtig: korte one-shots met een duidelijke richting, plus één continue, trage lus. Geen gloed, geen vering. |

#### 3.4.3 Stijlen (5, on-watch)

| id | Label | Archetype | Korte beschrijving |
| --- | --- | --- | --- |
| 1 | `Board Hybrid` *(default)* | Hybride | Chip 200×200 met wijzers (uur 58, minuut 82) + digitale tijd 31 px erin; 6 pads; stroomlus met 12 testpunten. |
| 2 | `Silkscreen Digital` | Digitaal | Chip 216×216 met hero 88 px + datum; 6 pads; stroomlus. |
| 3 | `Signal Paths` | Analoog | Chip 200×200 met wijzers, geen digitaal; datum in de chip; 6 pads; stroomlus als secondewijzer. |
| 4 | `Bare Board` | Digitaal, minimaal | Geen maskerglans, geen hatch: alleen sporen, pads en hairlines; hero 88 px. |
| 5 | `AMOLED Black Board` | Digitaal, `#000000` | Puur zwart: sporen als felle hairlines, pads als hairline-rechthoeken met zilveren ogen, hero 88 px. |

**Analog/digitaal:** via de stijlen (1/3 analoog, 2/4/5 digitaal). **Geen `DialStyle`.**

#### 3.4.4 Layout per stijl (454×454)

Gedeeld:

- **Pads (6):** N `(189, 26, 76, 76)` · E `(352, 189, 76, 76)` · S `(189, 352, 76, 76)` ·
  W `(26, 189, 76, 76)` · NE `(299, 79, 76, 76)` · SW `(79, 299, 76, 76)`. Alle hoeken r ≤ 209,3 px.
- **Sporen:** vanaf het midden van een chip-zijde 90° naar de kardinale pad (2 px, zilver gedimd
  45 %); vanaf de afschuining 45° naar de diagonale pads.
- **Stroomlus:** afgeschuinde lus op 8 px buiten de chip, met 12 testpunten (uren) en een felle
  "stroom"-dot die één omwenteling per minuut maakt.

| Stijl | Chip | Tijd | Bijzonderheden |
| --- | --- | --- | --- |
| 1 | `(127, 127, 200, 200)`, afschuining 40 px | Wijzers centrum (227,227): uur 58, minuut 82; digitale tijd 31 px op (227, 286) | Datum 18 px op (227, 168); datum en digitale tijd worden als **inset boven de wijzers** getekend |
| 2 | `(119, 119, 216, 216)`, afschuining 44 px | Hero 88 px op (227, 200); datum 18 px op (227, 262) | Pads N/E/S/W op 17 px van de chip |
| 3 | idem stijl 1 | Wijzers idem stijl 1, geen digitaal | Datum 18 px op (227, 168), eveneens als inset boven de wijzers |
| 4 | idem stijl 2 | Hero 88 px | Geen textuur, hairline-sporen |
| 5 | idem stijl 2 | Hero 88 px | `#000000`, felle hairlines |

Diagonale pads en de afschuining: de afschuine lijn van de 216-chip loopt langs `x + y = 410`; de
binnenhoek van de NE-pad ligt op `x + y = 454` → 31 px vrije ruimte voor het 45°-spoor
(28 px bij de 200-chip). Geverifieerd.

#### 3.4.5 Complicatieslots (6)

| Slot | Positie | Default | Opmerking |
| --- | --- | --- | --- |
| 1 | N-pad (kroon) | Battery | `allowAny="true"` |
| 2 | E-pad | Heart Rate | 26 native types |
| 3 | S-pad | Steps | 26 native types |
| 4 | W-pad | Body Battery | 26 native types |
| 5 | NE-pad | Current Temperature | 26 native types |
| 6 | SW-pad | Calories | 26 native types |

#### 3.4.6 Kleurpaletten

**16 accentkleuren (+ secundair):**

| # | Naam | Hex | Secundair |
| --- | --- | --- | --- |
| 1 | Signal Green *(default)* | `#3BE38A` | `#C9D1D6` |
| 2 | Mask Teal | `#2FD6C9` | `#C9D1D6` |
| 3 | Cyan | `#2FC8FF` | `#C9D1D6` |
| 4 | Cobalt | `#4D7CFF` | `#9B6BFF` |
| 5 | Violet | `#9B6BFF` | `#FF4FA8` |
| 6 | Magenta | `#FF4FA8` | `#FF8A3D` |
| 7 | Red | `#FF4A4A` | `#FFB02E` |
| 8 | Orange | `#FF8A3D` | `#FFD23F` |
| 9 | Amber | `#FFB02E` | `#FF8A3D` |
| 10 | Yellow | `#FFD23F` | `#FF8A3D` |
| 11 | Lime | `#C6F03C` | `#3BE38A` |
| 12 | Emerald | `#1FCB7A` | `#3BE38A` |
| 13 | Immersion Silver | `#C9D1D6` | `#3BE38A` |
| 14 | ENIG Gold | `#E8C27A` | `#C9D1D6` |
| 15 | Copper | `#E08A4E` | `#FFD23F` |
| 16 | Silkscreen White | `#F2F5F7` | `#C9D1D6` |

**10 datakleuren:** Silkscreen `#E9EEF0` *(default)*, Pure White `#FFFFFF`, Silver `#C9D1D6`, Pale
Green `#C6F5DA`, Ice `#CFE9FF`, Lilac `#DCD0FF`, Sand `#EADFC8`, Amber Tint `#FFDFA8`, Grey
`#A9B4B0`, Slate `#98A4AA`.

**Vaste constanten:** masker `#0A0D0B`, bord `#121614`, label-inkt `#A9B4B0`, lage-batterij
`#FF4557`.

**4 presets:** `0 On-watch colors` · `1 Signal Green` (`#3BE38A` / `#C9D1D6` / `#E9EEF0`) ·
`2 ENIG Gold` (`#E8C27A` / `#C9D1D6` / `#E9EEF0`) · `3 Cobalt` (`#4D7CFF` / `#9B6BFF` / `#E9EEF0`) ·
`4 Immersion Silver` (`#C9D1D6` / `#3BE38A` / `#E9EEF0`) · optioneel `5 Pure AMOLED Black`.

#### 3.4.7 Typografie

| Rol | Font | Grootte | Kleur |
| --- | --- | --- | --- |
| Hero | Roboto Condensed Bold | 88 px | data |
| Digitale tijd (stijl 1) | Roboto Condensed Bold | 31 px | data |
| Pad-waarde | Roboto Condensed Bold | 24 px (compact 21 px) | data |
| Pad-label | Roboto Condensed Bold | 15 px | label-inkt |
| Datum | Roboto Condensed Bold | 18 px | label-inkt |

Pads zijn 76×76 px: waarden worden compact geformatteerd (≤ 5 tekens, bijv. `10.2K`, `72`, `68%`,
`21°`).

#### 3.4.8 Animaties per stijl

| Element | Beweging | Duur / easing | fps | Kost |
| --- | --- | --- | --- | --- |
| Stroompuls (per spoor) | Helder pakketje reist van chip naar pad | 600 ms, lineair met ease-out staart | 15 | 1 lijnsegment per actief spoor |
| Pad-reflow | Korte gloed op de pad-rand | 250 ms, ease-out | 15 | 1 rechthoek |
| Stroomlus-dot | 1 omwenteling/minuut over de afgeschuinde lus | continu | 15 | 1 cirkel + 1 kort spoor |
| Testpunten (uren) | Het actieve uur-punt licht op | bij minuutwissel | 15 | 1 cirkel |
| Pad-voortgang | Dunne balk langs de pad-onderrand | 650 ms, cubic ease-out | 15 | 6 balken |
| Stijl 4/5 | Alleen puls + lus (geen textuur) | — | 15 | lager |

De lus loopt altijd, dus de timer blijft aan zolang het scherm wakker is; de pulsen, reflows en
voortgangsbalken zijn one-shot. **Edit mode:** lus bevroren op 12 uur, geen pulsen.

#### 3.4.9 AOD-gedrag

Statisch, `#000000`, 0 px diff.
- Stijl 1/3 (analoog): dimme wijzers + één hairline-chip-contour; pads vervallen.
- Stijl 2/4/5: hero 86 px gedimd + batterijregel.
- Burn-in shift: minute-stepped.

#### 3.4.10 Minimale implementatiestructuur

```
faces/trace/
├── manifest.xml · monkey.jungle · preview.html
├── resources/{configs/watchface.xml, drawables/, properties/, settings/, strings/}
└── source/
    ├── FaceApp.mc · FaceDelegate.mc
    ├── Cfg.mc                5 stijl-id's, SLOT_COUNT=6, paletten, fonts
    ├── TraceLayout.mc        CHIP_RECT + CHAMFER per stijl, PAD_RECTS[6], TRACE_POLYLINES[6],
    │                         LOOP_PATH, hitTest()
    ├── TraceHighlight.mc     highlight per pad
    ├── ComplicationStore.mc
    ├── FaceView.mc           drawBoard(), drawChip(), drawTraces(), drawPads(),
    │                         drawLoopDot(), drawAlwaysOn()
    └── TraceTests.mc         pads binnen r ≤ 210, geen overlap, afschuining-vrijheid,
                              hit-test, palet, AOD-statisch
```

`watchface.xml`: 5 styles, 6 complications (id 1 `allowAny`), 16 accents (default `#3BE38A`),
10 data (default `#E9EEF0`).

`settings`: `ColorTheme`, `PulseMotion` (boolean), `TimeFormat`, `ShowSeconds`, `ShowDate`,
`DateFormat`, `AodContent`, `BurnInShift`, `CalGoal`, `HrMax`.

#### 3.4.11 Risico's en open punten

- Zes pads + chip + lus is de **dichtste** compositie van de set; de hiërarchie moet bewaakt
  worden (geen extra tekst, geen designators, geen via-labels).
- De afgeschuinde lus moet exact 8 px buiten de chip lopen om de N-pad (onderrand y = 102) niet te
  raken; bij de 200-chip is die afstand 25 px, bij de 216-chip 17 px.

---

### 3.5 Folio (`folio`) — Letterpress almanak

**Pitch:** een afscheurbare almanakpagina in beenwit papier met inktzwarte letterpress-typografie,
een blauwe gedrukte regel als accent en een ledger van complicaties onderaan.

#### 3.5.1 Waarom dit een top-face kan worden (verkoopargumenten)

1. **De enige lichte, papieren face in de collectie** → onmiddellijke differentiatie in een store
   die bijna volledig uit donkere faces bestaat.
2. **Letterpress-typografie is een premium-signaal**: ruime spatiëring, ingeslagen regels en een
   rustige hiërarchie lezen als drukwerk in plaats van als een dashboard.
3. **Maximale leesbaarheid**: een kaart met veel witruimte, één hero, één datumregel, brede
   ledger-rijen (216×54 px) met het label links en de waarde rechts.
4. **De lichtste animatie van de set** (one-shot, timer stopt vanzelf) → de beste batterijclaim.
5. **Twee palet-tabellen (papier en zwart)** geven twee totaal verschillende looks uit één face.

#### 3.5.2 Signatuurconcept

| As | Keuze |
| --- | --- |
| Layout-skelet | **Portretkaart met ledger**: één kaart (236×342) met hero + datum + 3 ledger-rijen erin, plus 2 marge-pods links/rechts buiten de kaart. Eén variant (stijl 3) zet de ledger als losse pods onder de kaart. |
| Geometrie | Kaart met afgeronde hoeken (r 8 in stijl 1, r 14 elders), geperforeerde bovenrand met 2 bindgaten in de bovenhoeken, gedrukte regels (1–2 px), brede ledger-rijen met scheidingslijn, schaalring met alleen 12 streepjes (geen cijfers). |
| Typografie | Letterpress: hero met ruime spatiëring en een "ingeslagen" 1 px schaduw; labels in kleine kapitalen met wijde tracking; waarden rechts uitgelijnd in de ledger. |
| Kleurwereld | Beenwit papier `#EFE9DC`, inktzwart `#14110F`, Pruisisch blauw `#1F4E8C`, postrood `#B3371F`. |
| Achtergrondtextuur | Papiervezel (spaarzame 1 px stippen/vegen, 3–5 % variatie, statisch), lichte vignettering in 2 stappen, ingeslagen regels. |
| Micro-interacties | Pagina "zet zich" bij wakker worden; de blauwe regel "drukt" bij dataverandering; pagina scheurt om middernacht (éénmalig). |
| Animatiekarakter | Eénmalig, kort en papierachtig — geen continue beweging. De timer stopt vanzelf. |

#### 3.5.3 Stijlen (5, on-watch)

| id | Label | Archetype | Korte beschrijving |
| --- | --- | --- | --- |
| 1 | `Almanac Analog` *(default)* | Analoog | Kaart met inktwijzers op een gedrukte schaalring (r 62) en de datum ín de ring; 3 ledger-rijen + 2 marge-pods. |
| 2 | `Letterpress Digital` | Digitaal | Kaart met hero 88 px + datumregel + blauwe regel; 3 ledger-rijen + 2 marge-pods. |
| 3 | `Broadside Analog` | Analoog | Korte, brede kaart (236×190) met wijzers; 3 ledger-**pods** eronder + 2 marge-pods. |
| 4 | `Rubric Minimal` | Digitaal, minimaal | Geen papiertextuur, hairline-regels, hero 88 px; rustige variant. |
| 5 | `AMOLED Black Folio` | Digitaal, `#000000` | Zwart papier, witte inkt, hairline-regels, hero 88 px; gebruikt de zwarte palet-tabel. |

**Analog/digitaal:** via de stijlen (1/3 analoog, 2/4/5 digitaal). **Geen `DialStyle`.**

#### 3.5.4 Layout per stijl (454×454)

| Stijl | Kaart | Tijd | Ledger (slots 1–3) | Marge-pods (slots 4–5) |
| --- | --- | --- | --- | --- |
| 1 | `(109, 56, 236, 342)`, hoekradius 8 | Schaalring r 62 op (227, 146) met 12 streepjes; wijzers uur 44 / minuut 58; **datum 18 px ín de ring** op (227, 180) | `(119,216,216,54)` · `(119,278,216,54)` · `(119,340,216,54)` | `(20,192,76,70)` · `(358,192,76,70)` |
| 2 | idem stijl 1 | Hero 88 px op (227, 144); datum 18 px op (227, 200) | `(119,214,216,54)` · `(119,276,216,54)` · `(119,338,216,54)` | idem stijl 1 |
| 3 | `(109, 70, 236, 190)` | Schaalring r 66 op (227, 150) met 12 streepjes; wijzers uur 46 / minuut 62; datum 18 px ín de ring op (227, 184) | `(91,276,84,70)` · `(185,276,84,70)` · `(279,276,84,70)` | idem stijl 1 |
| 4 | idem stijl 1 | Hero 88 px op (227, 144); datum op (227, 200) | idem stijl 2 | idem stijl 1 |
| 5 | idem stijl 1 | Hero 88 px op (227, 144); datum op (227, 200) | idem stijl 2 | idem stijl 1 |

Extra (alle stijlen): geperforeerde bovenrand (stippelrij 2 px stippen, 8 px h.o.h.) op y 66 (hoge
kaart) of y 80 (stijl 3), met twee bindgaten (Ø 10) in de bovenhoeken op (135, 80) en (319, 80)
(stijl 3: (135, 92) en (319, 92)); de **blauwe gedrukte regel** (3 px, `#1F4E8C`) onder de hero of
de schaalring; ledger-scheidingslijnen `#A89C84` (2,24:1, decoratief). De schaalring draagt alleen
12 streepjes — geen cijfers — zodat de datum in de ring alle ruimte krijgt.

**Waarom de datum ín de ring staat:** een schaalring plus een datumregel plus drie ledger-rijen van
54 px past alleen als de datum in de ring wordt geplaatst (stijl 1: y 171–189, ruim binnen r 62).
Gevolg: de wijzers kruisen de datum kortstondig; ze krijgen daarom een 2 px papierkleurige contour,
zodat de datum ook tijdens die kruising leesbaar blijft. Kaart-hoekradius 8 px in stijl 1, zodat de
onderste rij (y 340–394) volledig binnen de kaart (y 398) valt.

#### 3.5.5 Complicatieslots (5)

| Slot | Positie | Default | Opmerking |
| --- | --- | --- | --- |
| 1 | Ledger-rij 1 (bovenste, 216 px breed) | Battery | `allowAny="true"`; breedste vlak, dus geschikt voor third-party |
| 2 | Ledger-rij 2 | Steps | 26 native types |
| 3 | Ledger-rij 3 | Calories | 26 native types |
| 4 | Marge-pod links | Heart Rate | 76×70 px |
| 5 | Marge-pod rechts | Current Temperature | 76×70 px |

#### 3.5.6 Kleurpaletten

Folio heeft **twee** tabellen: de editor-keuzes (16 accents, 10 data) verwijzen naar een index; de
actieve stijl bepaalt welke tabel geldt (papier of zwart).

**Papier-set — 16 accentkleuren (+ secundair), alle ≥ 4,5:1 op `#EFE9DC`:**

| # | Naam | Hex | Secundair |
| --- | --- | --- | --- |
| 1 | Prussian Blue *(default)* | `#1F4E8C` | `#8C2F3A` |
| 2 | Post Red | `#B3371F` | `#1F4E8C` |
| 3 | Ink Black | `#14110F` | `#B3371F` |
| 4 | Forest | `#1F6B4A` | `#7E5617` |
| 5 | Plum | `#6B2F6B` | `#8C2F3A` |
| 6 | Ochre | `#7E5617` | `#1F6B4A` |
| 7 | Teal | `#146B6B` | `#0E6B8C` |
| 8 | Slate | `#3F4A57` | `#1F4E8C` |
| 9 | Sepia | `#6B4A2F` | `#7E5617` |
| 10 | Ultramarine | `#2B3FA8` | `#8C2F3A` |
| 11 | Bordeaux | `#8C2F3A` | `#1F4E8C` |
| 12 | Olive | `#5B6B1F` | `#1F6B4A` |
| 13 | Graphite | `#4A4A4A` | `#B3371F` |
| 14 | Cyan Ink | `#0E6B8C` | `#146B6B` |
| 15 | Magenta Ink | `#8C1F6B` | `#2B3FA8` |
| 16 | Gold Ink | `#7A5C18` | `#6B4A2F` |

**Zwart-set (stijl 5), zelfde volgorde:** `#7FB2FF` · `#FF8A73` · `#F2EDE4` · `#6FE0A8` ·
`#D89BFF` · `#F0C060` · `#5FE0D8` · `#A9B8C8` · `#D9A87A` · `#8FA8FF` · `#FF8FA3` · `#C6E06B` ·
`#C8CCD2` · `#5FC8F0` · `#FF8AD0` · `#E8C27A` (secundair respectievelijk `#FF8A73` · `#7FB2FF` ·
`#FF8A73` · `#F0C060` · `#FF8FA3` · `#6FE0A8` · `#5FC8F0` · `#7FB2FF` · `#F0C060` · `#FF8FA3` ·
`#7FB2FF` · `#6FE0A8` · `#FF8A73` · `#5FE0D8` · `#8FA8FF` · `#D9A87A`).

**10 datakleuren (papier / zwart):** Ink `#14110F` / `#F2EDE4` *(default)* · Deep Ink `#241F1B` /
`#E4DDD0` · Sepia Ink `#3A2E24` / `#D9CFC0` · Slate Ink `#3F4A57` / `#C8D2DE` · Blue Ink `#1B467E` /
`#A9C8F5` · Red Ink `#7E2A34` / `#F5B8C0` · Green Ink `#17523A` / `#A8E0C4` · Grey Ink `#4F483F` /
`#A9A297` · Graphite `#4A4A4A` / `#C8CCD2` · Black `#000000` / `#FFFFFF`.

**Vaste constanten:** papier `#EFE9DC`, kaartschaduw `#D9D0BE`, regel `#A89C84`, label-inkt
`#5A5248` (6,35:1 op papier) / `#A9A297` (8,30:1 op zwart), lage-batterij `#B3371F` op papier /
`#FF6B5E` op zwart.

**4 presets:** `0 On-watch colors` · `1 Prussian Ink` (`#1F4E8C` / `#8C2F3A` / `#14110F`) ·
`2 Post Red` (`#B3371F` / `#1F4E8C` / `#14110F`) · `3 Forest` (`#1F6B4A` / `#7E5617` / `#14110F`) ·
`4 Ink Mono` (`#14110F` / `#B3371F` / `#14110F`) · `5 Pure AMOLED Black` (past de zwarte tabel toe
op élke stijl).

#### 3.5.7 Typografie

| Rol | Font | Grootte | Kleur |
| --- | --- | --- | --- |
| Hero | Roboto Condensed Bold | 88 px | data (ink) |
| Ledger-waarde | Roboto Condensed Bold | 26 px (compact 22 px) | data |
| Ledger-label | Roboto Condensed Bold | 15 px | label-inkt |
| Marge-pod-waarde | Roboto Condensed Bold | 22 px | data |
| Marge-pod-label | Roboto Condensed Bold | 15 px | label-inkt |
| Datum | Roboto Condensed Bold | 18 px | accent (blauw) |

De hero krijgt een 1 px "ingeslagen" schaduw (`#C9BFA8` op papier, `#2A2A2A` op zwart) — subtiel,
nooit als outline.

#### 3.5.8 Animaties per stijl

| Element | Beweging | Duur / easing | fps | Kost |
| --- | --- | --- | --- | --- |
| Pagina zetten (bij wakker worden) | Kaart schuift 6 px omhoog + inkt vloeit in | 250 ms, ease-out | 12,5 | 1 kaart + 1 tekst |
| Blauwe regel "drukken" | Regellengte 0 → 100 % | 400 ms, ease-out | 12,5 | 1 lijn |
| Pagina scheuren (middernacht) | Bovenrand scheurt los en schuift weg | 600 ms, ease-in | 12,5 | 2–3 vormen |
| Ledger-waarde | Waarde vloeit in (alpha) | 300 ms | 12,5 | 1 tekst |
| Wijzers (stijl 1/3) | Analoge tijd, **zonder** secondewijzer | per minuut | — | 0 (statisch tussen minuten) |

**De timer stopt vanzelf** zodra alle one-shots klaar zijn — Folio is de enige face die in rust
géén timer laat lopen. Bij het scheuren om middernacht geldt: alleen als het scherm wakker is;
anders wisselt de pagina direct (geen animatie in low-power).

#### 3.5.9 AOD-gedrag

**Altijd zwart**, ook voor de papier-stijlen (een lichte AOD is ongewenst voor AMOLED en
burn-in): stijl 1–4 tonen in AOD de hero (of de wijzers) in gedimd papierwit op `#000000` met één
hairline-regel; stijl 5 is identiek aan zijn eigen awake-stijl, gedimd. 0 px diff, minute-stepped
burn-in shift.

#### 3.5.10 Minimale implementatiestructuur

```
faces/folio/
├── manifest.xml · monkey.jungle · preview.html
├── resources/{configs/watchface.xml, drawables/, properties/, settings/, strings/}
└── source/
    ├── FaceApp.mc · FaceDelegate.mc
    ├── Cfg.mc                5 stijl-id's, SLOT_COUNT=5, ACCENT_PAPER[16], ACCENT_BLACK[16],
    │                         DATA_PAPER[10], DATA_BLACK[10], isBlackStyle(), mapping
    ├── FolioLayout.mc        CARD_RECT per stijl, LEDGER_RECTS[3], MARGIN_RECTS[2], hitTest()
    ├── FolioHighlight.mc     highlight per ledger-rij of marge-pod
    ├── ComplicationStore.mc
    ├── FaceView.mc           drawPaper(), drawCard(), drawPerforation(), drawHero(),
    │                         drawLedger(), drawMarginPods(), drawAlwaysOn()
    └── FolioTests.mc         kaart + rijen + pods binnen r ≤ 210, gutter ≥ 8, hit-test,
                              palet-mapping (papier/zwart), AOD-statisch en altijd #000000
```

`watchface.xml`: 5 styles, 5 complications (id 1 `allowAny`), 16 accents (default `#1F4E8C`),
10 data (default `#14110F`). **Let op:** de editor toont de papier-set; de zwarte set is een interne
mapping (geen extra XML).

`settings`: `ColorTheme`, `PageMotion` (boolean), `TimeFormat`, `ShowSeconds`, `ShowDate`,
`DateFormat`, `AodContent`, `BurnInShift`, `CalGoal`, `HrMax`.

#### 3.5.11 Risico's en open punten

- **Grootste geometrische spanning (stijl 1):** de combinatie van schaalring, datum en drie
  ledger-rijen van 54 px past alleen met de datum **ín** de ring (r 62) en een kaart-hoekradius van
  8 px. Dat is in [§3.5.4](#354-layout-per-stijl-454454) uitgewerkt en moet in de layout-test worden
  afgedwongen (rij 3 volledig binnen de kaart, datum binnen de ring, geen overlap met de wijzers).
  De minuutwijzer kruist de datum één keer per uur; mitigatie is de 2 px papierkleurige contour.
- Een lichte face vraagt een aparte QA-ronde op zonlicht, AMOLED-helderheid en batterij; de AOD is
  daarom bewust altijd zwart.
- De palet-mapping (papier ↔ zwart) moet in de testsuite worden afgedwongen: elke index in de
  papier-set heeft een tegenhanger in de zwart-set, en geen enkele papier-accent mag in de zwarte
  stijl onder 4,5:1 zakken (geverifieerd: minimum 9,13:1).

---

## 4. Vergelijking met de bestaande 18 faces

### 4.1 De vijf onderling (zeven assen)

| As | Focal | Kintsugi | Deck | Trace | Folio |
| --- | --- | --- | --- | --- | --- |
| Layout-skelet | Concentrische vatting + annulaire pods | Asymmetrische breuk: plaat + scherven + zegel | Drie horizontale banden (teller / VU / pods) | Chip + perifere pads + stroomlus | Portretkaart + ledger + marge-pods |
| Geometrie | Octogonale iris, sectoren, knurling | Onregelmatige veelhoeken, gekartelde naden, nietjes | Rechthoeken, 120°-boogschalen, naalden, spoelen | 45°-afschuiningen, pads, via's, sporen | Afgeronde kaart, perforatie, regels |
| Typografie | Gegraveerde schaal, 12/3/6/9 | Breed gespatieerd, gouden onderstreping | Tabulaire teller in vaste vakken | Silkscreen-caps | Letterpress met ingeslagen schaduw |
| Kleurwereld | Matzwart + lensoranje + coating-violet | Urushi-zwart + goud + vermiljoen | Houtskool + amber + aluminium | Maskerzwart + zilver + signaalgroen | Beenwit papier + inkt + Pruisisch blauw |
| Achtergrondtextuur | Draairingen + knurling | Lakspikkeling + goudstof langs naden | Geborsteld metaal + rooster | Maskerglans + ground-plane-hatch | Papiervezel + vignettering |
| Micro-interacties | Iris, focus-index, belichtingsboog | Naad geneest, zegel stempelt, seconden-spark | Veerballistiek van naalden, trommelrol | Stroompuls naar pad, pad-reflow | Pagina zet zich, regel drukt, pagina scheurt |
| Animatiekarakter | Mechanisch, continu + detent-puls | Traag, ceremonieel, one-shot + spark | Veer-gedempt, fysiek, one-shot | Discreet, pakket-achtig, lus continu | Eénmalig, papierachtig, timer stopt |

### 4.2 Per nieuwe face: meest verwante bestaande face(s) en het concrete verschil

| Nieuwe face | Meest verwant | Waarom het toch echt anders is |
| --- | --- | --- |
| **Focal** | Vesper (6 gauge-arcs), Mosaic `Chrono Analog` (6 subdials), Onyx (guilloché) | Vesper/Mosaic/Onyx gebruiken **ringen van losse elementen**; Focal gebruikt **annulaire sectoren met tekst erin** plus een **geanimeerde iris** als tijdbron, een knurled buitenring en gegraveerde 12/3/6/9. Geen enkele bestaande face heeft een bewegende iris of een focus-index als secondewijzer. |
| **Kintsugi** | Mosaic `Minimal Editorial`, Prisma (facets), Onyx (goud-op-zwart) | Prisma's facetten zijn **regelmatig en glazig**, Kintsugi's scherven zijn **onregelmatig en door gouden naden verbonden**; Onyx' goud zit in guilloché en registers, Kintsugi's goud zit in **breuklijnen**. Mosaic Minimal is een typografisch raster; Kintsugi heeft **geen enkel kader of raster** — alleen naden. |
| **Deck** | Pulse (meters), Velocita (LED-balken), Ember (retro), Tempo (teller-achtig) | Pulse/Velocita/Tempo meten met **balken en strepen**; Deck meet met **naalden op een boogschaal** en heeft een **tabulaire trommelteller** als tijd. Ember is LCD/7-seg; Deck is VFD/analoog-instrument. Het **horizontale rack-skelet** bestaat nergens anders in de collectie. |
| **Trace** | Atlas (rechthoekig), Vantage (HUD), Pulse (technisch) | Atlas is een **2×2 vlak raster**; Trace is een **chip met perifere pads en 45°-routing**. Vantage/Pulse zijn HUD/ECG, Trace is printplaat met soldeer-ogen, via's en een stroomlus. De **45°-geometrie en de lus als secondewijzer** zijn uniek. |
| **Folio** | Chrono (lichte enamel-dial), Meridian (typografisch), Duo (plaque) | Chrono is een **horlogedial**; Folio is een **papieren pagina met perforatie en ledger**. Meridian is typografie op zwart; Folio is typografie **op beenwit papier** met ingeslagen regels. Duo heeft split-flap-tegels; Folio heeft **geen tegels maar gedrukte rijen**. Het is bovendien de enige lichte face. |

### 4.3 Alle 18 bestaande faces: dichtstbijzijnde nieuwe face en het verschil

| # | Bestaande face | Dichtstbij | Waarom de nieuwe face anders is |
| --- | --- | --- | --- |
| 1 | Vesper | Focal | Focal vervangt de 6 gauge-arcs door 5 gevulde annulaire pods en voegt een bewegende iris + knurling toe; Vesper blijft ring-met-widgets. |
| 2 | Solstice | Folio | Solstice is een minimalistische boog op donker; Folio is een papieren kaart met ledger. Geen gedeelde geometrie. |
| 3 | Meridian | Folio | Beide zijn typografisch, maar Meridian is 12/3/6/9 + verticale balken op zwart; Folio is een lichte kaart met brede rijen. |
| 4 | Atlas | Trace | Atlas is een vlak 2×2-rooster; Trace is een chip met 45°-afschuiningen, pads en sporen. Geen gedeelde skeleton. |
| 5 | Aurora | — | Geen verwante nieuwe face: Aurora's gordijnen en speerwijzers hebben geen tegenhanger. Focal komt het dichtstbij in "natuurlijke beweging", maar is mechanisch in plaats van organisch. |
| 6 | Pulse | Deck | Pulse meet met een ECG-strip en staafmeters; Deck meet met naalden op een boogschaal in een rack. |
| 7 | Tempo | Deck | Tempo is een tachometer met RPM-balk; Deck is een hi-fi-rack met VU-naalden en teller. Andere geometrie, andere kleurwereld. |
| 8 | Chrono | Folio | Chrono is een emaille-panda-chronograaf; Folio is een papieren almanak. Beide licht, maar totaal andere vormtaal. |
| 9 | Duo | Folio | Duo heeft split-flap-tegels en een 24-uurs GMT-ring; Folio heeft gedrukte rijen en geen ring. |
| 10 | Vantage | Trace | Vantage is een tactische HUD met kompastape; Trace is een printplaat met pads en stroomlus. |
| 11 | Tide | — | Geen verwante: Tide's deining en bladwijzers hebben geen tegenhanger. |
| 12 | Luna | — | Geen verwante: Luna's maan-orrery en Breguet-ring blijven uniek. |
| 13 | Ember | Deck | Ember is een retro LCD/7-seg ana-digi; Deck is een analoog instrumentenrack met VFD-amber en naalden. |
| 14 | Mosaic | Kintsugi, Deck | Mosaic is een modulair tegelraster met 7 stijlen; Kintsugi (scherven) en Deck (rack) gebruiken geen tegels. Focal's sectoren en Trace's pads zijn eveneens geen tegels. |
| 15 | Onyx | Kintsugi | Beide zijn goud-op-zwart, maar Onyx is guilloché + tourbillon + keramische registers; Kintsugi is breuklijnen, scherven en een zegel. |
| 16 | Prisma | Kintsugi, Focal | Prisma's facetten zijn regelmatig en glazig; Kintsugi's scherven zijn onregelmatig en gelakt. Focal's iris is een mechanisch, geen optisch-brekend, element. |
| 17 | Terranova | Focal | Terranova's 360°-kompas en topo-contouren zijn cartografisch; Focal's ringen zijn optisch. Geen gedeelde textuur. |
| 18 | Velocita | Deck, Trace | Velocita is een cockpit met tachometer en LED-shiftlights; Deck is een hi-fi-rack, Trace een printplaat. Geen van beide heeft LED-balken of een 270°-tachometer. |

### 4.4 Botsingsrisico (0 = geen overlap, 3 = hoog)

| Nieuwe face | Skelet | Geometrie | Typografie | Kleur | Textuur | Micro-interactie | Animatie | Totaal |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Focal | 1 (Vesper/Mosaic: ringen) | 0 | 0 | 1 (Onyx: zwart) | 0 | 0 | 0 | **2** |
| Kintsugi | 0 | 1 (Prisma: facetten) | 1 (Meridian) | 2 (Onyx: goud-op-zwart) | 0 | 0 | 0 | **4** |
| Deck | 0 | 1 (Pulse/Velocita: meters) | 0 | 1 (Ember: warm) | 0 | 0 | 0 | **2** |
| Trace | 1 (Atlas: rechthoekig) | 0 | 0 | 0 | 0 | 0 | 0 | **1** |
| Folio | 0 | 0 | 1 (Meridian/Duo) | 1 (Chrono: licht) | 0 | 0 | 0 | **2** |

Kintsugi heeft het hoogste restrisico (goud-op-zwart overlapt met Onyx; facet-achtige geometrie met
Prisma). Mitigatie: **geen guilloché, geen ringen, geen kaders, geen subdials** in Kintsugi, en een
warme, matte laktextuur in plaats van Onyx' gepolijste keramiek.

---

## 5. Prioriteitsvolgorde voor implementatie

### 5.1 Volgorde en rationale

| Rang | Face | Inspanning | Risico | Waarom deze plek |
| --- | --- | --- | --- | --- |
| 1 | **Deck** | M | Laag | Eenvoudigste geometrie (rechthoeken + bogen + lijnen), geen polygonen, geen sectoren, geen palet-mapping. Zes slots en een `DialStyle` maken het meteen de breedste face. Goede "leerface" voor de gedeelde infrastructuur. |
| 2 | **Trace** | M | Laag | 45°-routing is lijnwerk; pads zijn rechthoeken; de stroomlus is een polyline. Zes slots. Laagste botsingsrisico van de set (1). |
| 3 | **Kintsugi** | M–L | Middel | Onregelmatige veelhoeken + gekartelde naden + punt-in-veelhoek-hit-test; de naad-animatie is goedkoop. Hoogste differentiatie in "verhaal", maar ook het hoogste botsingsrisico (4) → vraagt een strenge review op goud-op-zwart. |
| 4 | **Focal** | L | Hoog | Annulaire sectoren (polygonen + sector-hit-test) en 8-bladige iris; de grootste "wow" maar het meeste tekenwerk en de meeste layout-verificatie. |
| 5 | **Folio** | L | Middel–hoog | Twee palet-tabellen (papier/zwart), lichte rendering, AOD altijd zwart en de krapste geometrie van de set (stijl 1: datum ín de ring). Vraagt een aparte QA-ronde op zonlicht en helderheid. |

### 5.2 Fasering

- **Fase 0 — Gedeelde infrastructuur (eenmalig):** kopieer de Mosaic-architectuur
  (`FaceApp`/`FaceDelegate`/`Cfg`/`Layout`/`Highlight`/`ComplicationStore`/`Tests`) als sjabloon,
  inclusief de animatielifecycle, de AOD-conventie en de testsuite. Bouw één face (Deck) en
  verifieer de hele keten (checks → strict build → simulator → editor → AOD).
- **Fase 1 — Deck + Trace:** twee faces met lage risico's en hoge datadichtheid; samen 11 slots aan
  ervaring met de editor en Hold-to-Launch.
- **Fase 2 — Kintsugi + Focal:** de twee "statement"-faces; Focal levert het meeste tekenwerk,
  Kintsugi de meeste review-tijd (kleurwereld).
- **Fase 3 — Folio:** de lichte face; inclusief de palet-mapping, de altijd-zwarte AOD en de
  geometrische oplossing voor stijl 1.

**Acceptatie per face (vóór opname in de build):** `check_face_resources.py` groen · strict `-l 3`
build zonder warnings · testsuite groen (bezel, overlap, gutter, hit-test, palet, AOD-statisch) ·
simulator-render van alle stijlen · editor-tap en hold-to-launch voor alle slots · AOD 0 px diff.

### 5.3 Repo-brede follow-ups (buiten scope van dit document)

Deze wijzigingen raken bestaande bestanden en horen bij de implementatie, niet bij dit ontwerp:

1. `tools/build-all.sh`: nieuwe `case`-takken + `TARGETS`-entries voor de 5 slugs.
2. `tools/face_specs/<slug>.json` voor elk van de 5 (de generator laadt deze automatisch).
3. `README.md`, `docs/COLLECTION.md` en `docs/UPLOAD_FIELDS.md`: collectietabellen, App-ID's en
   store-assets.
4. `docs/assets/<slug>-*.png` (cover/hero/screen) gerenderd vanuit `preview.html`.
5. `docs/MOSAIC.md`-achtige notities per face (optioneel).

---

## 6. Te verifiëren in de simulator / open punten

1. **Aantal bewaarde editor-configuraties (`configId`)**: `docs/MOSAIC.md` noemt "tot 4"; verifieer
   wat de fēnix 8-editor daadwerkelijk toestaat voordat "4 presets" als OS-feature wordt geclaimd.
2. **Maximum aantal `accentColors`/`dataColors`** dat de editor toont (bestaande faces: 16–18 + 10–12).
3. **Niet-rechthoekige highlight**: of `getComplicationDrawable` een sector- (Focal) of
   veelhoek-bounding box (Kintsugi) correct animeert.
4. **Zes slots + `allowAny`**: bevestig dat 6 slots in alle 5 stijlen zonder overlap in de editor
   selecteerbaar blijven (bestaande Velocita/Prisma/Mosaic doen dit al).
5. **Tekst zonder rotatie**: bevestig visueel dat Focal's 12/3/6/9 en de pod-tekst rechtopstaand
   leesbaar blijven.
6. **AOD**: 0 px diff na settle voor alle 5 × 5 stijlen; burn-in shift; Folio's AOD altijd `#000000`.
7. **Folio's lichte stijlen**: zonlicht, AMOLED-helderheid en batterij-impact.
8. **Tekenkost**: Focal (8 irisbladen + 5 sectoren per frame) en Trace (lus + 6 sporen) binnen het
   15 fps-budget; bevestig dat 67 ms/80 ms boven Garmin's 50 ms-minimum blijft.
9. **`Complications.exitTo`** voor alle 26 types; alle exception-paden blijven stil (geen crash).
10. **Deck stijl 3**: is een 48 px teller acceptabel als hero, of moet stijl 3 een tweede, grotere
    leesbron krijgen?
11. **Folio stijl 1**: bevestig in de simulator dat de datum ín de ring (r 62) niet botst met de
    minuutwijzer en dat de derde ledger-rij (y 340–394) volledig binnen de kaart valt.
12. **Kintsugi vs Onyx**: een review op goud-op-zwart voordat Kintsugi wordt gebouwd (botsingsrisico 4).

---

## Appendix A — Minimale tekstgroottes en contrast per face

| Face | Hero (px) | Pod-waarde (px) | Pod-label (px) | Datum (px) | Label-inkt (hex / contrast) | Hero-contrast |
| --- | --- | --- | --- | --- | --- | --- |
| Focal | 92 / 104 (pil 31) | 26 (21 compact) | 15 | 18 | `#AEB7C2` · 9,59:1 | 17,66:1 |
| Kintsugi | 92 / 84 (hybride 31) | 26 (22 compact) | 15 | 18 | `#C8BEAE` · 10,96:1 | 17,57:1 |
| Deck | 76 (stijl 3: 48) | 26 (22 compact) | 15 | 18 | `#A9AEB8` · 8,26:1 | 16,32:1 |
| Trace | 88 (hybride 31) | 24 (21 compact) | 15 | 18 | `#A9B4B0` · 9,15:1 | 16,70:1 |
| Folio | 88 | 26 (22 compact) | 15 | 18 | `#5A5248` · 6,35:1 (papier) / `#A9A297` · 8,30:1 (zwart) | 15,54:1 (papier) / 18,01:1 (zwart) |

Alle waarden zijn gecontroleerd tegen de regels in [§2.1](#21-leesbaarheid-op-454454-harde-regels):
labels ≥ 15 px, waarden ≥ 22 px, datum ≥ 18 px, hero ≥ 76 px.

## Appendix B — Geverifieerde contrastwaarden

Berekend met de WCAG-formule (relatieve luminantie) voor de voorgestelde hex-waarden. "Canvas" is de
achtergrond, "plaat/paneel" het vlak waar tekst op staat.

| Face | Paar | Ratio | Oordeel |
| --- | --- | --- | --- |
| Focal | hero `#F2F4F7` op `#0B0D10` | 17,66:1 | uitstekend |
| Focal | label `#AEB7C2` op `#0B0D10` / op plaat `#12151A` | 9,59:1 / 9,02:1 | uitstekend |
| Focal | accent `#FF6A2B` op `#0B0D10` / op irisblad `#1B2028` | 6,81:1 / 5,72:1 | goed |
| Focal | secundair `#9B7BFF` op `#0B0D10` | 6,18:1 | goed |
| Focal | alle 16 accenten (min–max) op `#0B0D10` | 5,69–17,66:1 | ≥ 4,5:1 ✓ |
| Focal | alle 10 datakleuren (min–max) | 9,59–19,46:1 | ≥ 7:1 ✓ |
| Kintsugi | hero `#F4EFE6` op `#080706` | 17,57:1 | uitstekend |
| Kintsugi | label `#C8BEAE` op `#080706` / op plaat `#0D0B09` | 10,96:1 / 10,70:1 | uitstekend |
| Kintsugi | accent `#E8C27A` op `#080706` | 11,91:1 | uitstekend |
| Kintsugi | zegeltekst `#FFF4EC` op `#C6362A` | 4,90:1 | goed (≥ 4,5:1) |
| Kintsugi | alle 16 accenten (min–max) | 4,94–17,57:1 | ≥ 4,5:1 ✓ |
| Kintsugi | alle 10 datakleuren (min–max) | 7,88–20,13:1 | ≥ 7:1 ✓ |
| Deck | hero `#F5F1E8` op `#141416` / op paneel `#1C1D21` | 16,32:1 / 14,94:1 | uitstekend |
| Deck | label `#A9AEB8` op `#141416` / op paneel | 8,26:1 / 7,56:1 | uitstekend |
| Deck | accent `#FFB02E` op `#141416` / op paneel / op geborsteld `#2A2C31` | 10,08:1 / 9,22:1 / 7,65:1 | uitstekend |
| Deck | alle 16 accenten (min–max) | 5,52–16,32:1 | ≥ 4,5:1 ✓ |
| Deck | alle 10 datakleuren (min–max) | 8,26–18,40:1 | ≥ 7:1 ✓ |
| Trace | hero `#E9EEF0` op `#0A0D0B` / op bord `#121614` | 16,70:1 / 15,60:1 | uitstekend |
| Trace | label `#A9B4B0` op `#0A0D0B` / op bord | 9,15:1 / 8,55:1 | uitstekend |
| Trace | accent `#3BE38A` op `#0A0D0B` | 11,66:1 | uitstekend |
| Trace | alle 16 accenten (min–max) | 5,25–17,84:1 | ≥ 4,5:1 ✓ |
| Trace | alle 10 datakleuren (min–max) | 7,65–19,53:1 | ≥ 7:1 ✓ |
| Folio (papier) | inkt `#14110F` op `#EFE9DC` | 15,54:1 | uitstekend |
| Folio (papier) | label `#5A5248` op `#EFE9DC` | 6,35:1 | goed |
| Folio (papier) | accent `#1F4E8C` op `#EFE9DC` | 6,87:1 | goed |
| Folio (papier) | alle 16 accenten (min–max) | 4,87–15,54:1 | ≥ 4,5:1 ✓ |
| Folio (papier) | alle 10 datakleuren (min–max) | 7,33–17,36:1 | ≥ 7:1 ✓ |
| Folio (zwart) | papierwit `#F2EDE4` op `#000000` | 18,01:1 | uitstekend |
| Folio (zwart) | alle 16 accenten (min–max) | 9,13–18,01:1 | ≥ 4,5:1 ✓ |
| Folio (zwart) | alle 10 datakleuren (min–max) | 8,30–21,00:1 | ≥ 7:1 ✓ |
| Referentie | Mosaic label `#B2C0D4` op `#000000` | 11,38:1 | huisconventie |

## Appendix C — Animatiebudget per face

| Face | fps / timer | Continue elementen | One-shot elementen | Timer stopt in rust? | Geschatte extra draw-calls/frame |
| --- | --- | --- | --- | --- | --- |
| Focal | 15 fps / 67 ms | iris, seconden-index, wijzers | pod-bogen, index-puls | nee | ≤ 14 |
| Kintsugi | 12,5 fps / 80 ms | seconden-spark over de hoofdnaad | naad-genezing, zegel-stempel, scherf-voortgang, trage naadglans | nee (spark actief) | ≤ 8 |
| Deck | 12,5 fps / 80 ms | spoelen (stijl 3), lineaire naalden (stijl 2 / `DialStyle=1`) | VU-naalden, pod-balken, trommelrol | ja, behalve stijl 2/3 | ≤ 12 |
| Trace | 15 fps / 67 ms | stroomlus-dot, actief uurpunt | stroompuls, pad-reflow, pad-voortgang | nee (lus actief) | ≤ 12 |
| Folio | 12,5 fps / 80 ms | geen (wijzers zonder secondewijzer) | pagina zetten, regel drukken, scheuren, waarde-invloei | ja | ≤ 6 |

Alle faces: geen allocaties per frame, gecachede strings, `System.getTimer()` als fasebron, timer
gestopt in `onHide`/`onEnterSleep`/low-power/`onStop`, nooit gestart in edit mode, AOD volledig
statisch.

## Appendix D — Slot-geometrie per face (454×454)

Alle coördinaten in logische pixels op 454×454; centrum (227,227); veilige straal r ≤ 210 px.
Geverifieerd: alle hoeken binnen de straal, geen overlap tussen slots, gutters ≥ 8 px.

**Focal — 5 annulaire sectoren (r 112–190, 36° per sector, 4° gutters, kompassysteem):**

| Slot | Sector (°) | Tekstanker (x, y) | Bounding box | Vrije ruimte |
| --- | --- | --- | --- | --- |
| 5 | 82–118 | (378, 239) | (326, 201, 91, 116) | 8,0 px |
| 3 | 122–158 | (318, 351) | (269, 286, 119, 117) | 8,0 px |
| 1 | 162–198 | (227, 385) | (168, 334, 117, 83) | 13,3 px |
| 2 | 202–238 | (136, 351) | (66, 286, 119, 117) | 8,0 px |
| 4 | 242–278 | (76, 239) | (37, 201, 91, 116) | 8,0 px |

Tekstblok per sector: waarde gecentreerd op `(x, y − 11)`, label op `(x, y + 11)`; de opgegeven
"vrije ruimte" is de kleinste afstand van de inkt-doos tot een sector-rand (radiaal of hoek,
omgerekend naar px). Voortgangsboog langs r 118. Bounding boxes zijn de werkelijke omhullende
rechthoeken (boog meegerekend); alle bbox-hoeken vallen binnen r ≤ 192 px.

**Kintsugi:**

| Stijl | Zegel (slot 1) | Scherven (slots 2–5) |
| --- | --- | --- |
| 1, 2, 4, 5 | `(68, 92, 80, 80)` | `(55,268,76,70)` · `(139,274,84,70)` · `(231,274,84,70)` · `(323,268,76,70)` |
| 3 | `(70, 90, 76, 76)` | `(83,212,140,82)` · `(231,212,140,82)` · `(98,302,122,80)` · `(230,302,122,80)` |

**Deck:**

| Element | Rect |
| --- | --- |
| Tellerband (stijl 1/2/4/5) | `(96, 66, 262, 94)` |
| Teller (stijl 3) | `(168, 106, 118, 52)`; spoelen r 38 op (122,124) en (332,124) |
| VU-links (slot 1) | `(76, 170, 144, 104)` |
| VU-rechts (slot 2) | `(234, 170, 144, 104)` |
| Pods (slots 3–6) | `(59,282,78,70)` · `(145,282,78,70)` · `(231,282,78,70)` · `(317,282,78,70)` |

**Trace:**

| Element | Rect |
| --- | --- |
| Chip (stijl 2/4/5) | `(119, 119, 216, 216)`, afschuining 44 px |
| Chip (stijl 1/3) | `(127, 127, 200, 200)`, afschuining 40 px |
| N-pad (slot 1) | `(189, 26, 76, 76)` |
| E-pad (slot 2) | `(352, 189, 76, 76)` |
| S-pad (slot 3) | `(189, 352, 76, 76)` |
| W-pad (slot 4) | `(26, 189, 76, 76)` |
| NE-pad (slot 5) | `(299, 79, 76, 76)` |
| SW-pad (slot 6) | `(79, 299, 76, 76)` |

**Folio:**

| Stijl | Kaart | Ledger (slots 1–3) | Marge-pods (slots 4–5) |
| --- | --- | --- | --- |
| 1 | `(109, 56, 236, 342)`, hoekradius 8 px | `(119,216,216,54)` · `(119,278,216,54)` · `(119,340,216,54)` | idem |
| 2, 4, 5 | `(109, 56, 236, 342)` | `(119,214,216,54)` · `(119,276,216,54)` · `(119,338,216,54)` | `(20,192,76,70)` · `(358,192,76,70)` |
| 3 | `(109, 70, 236, 190)` | `(91,276,84,70)` · `(185,276,84,70)` · `(279,276,84,70)` | idem |

Stijl 1: schaalring r 62 op (227, 146), 12 streepjes, wijzers uur 44 / minuut 58, datum 18 px ín de
ring op (227, 180). Stijl 3: schaalring r 66 op (227, 150), wijzers uur 46 / minuut 62, datum op
(227, 184). Bindgaten (Ø 10) op (135, 80) en (319, 80); in stijl 3 op (135, 92) en (319, 92).

**Geverifieerde uitersten (maximale hoek-afstand tot het centrum):** Focal 192 px (bounding boxes) ·
Kintsugi 208,6 px (zegel stijl 1) en 208,4 px (zegel stijl 3) · Deck 209,4 px (pods) · Trace 209,3 px
(diagonale pads) · Folio 209,9 px (marge-pods). Alle ≤ 210 px.
