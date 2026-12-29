# Vesper Collection (18 Watch Faces: v2 + Mosaic + 4 Premium Flagships) — Garmin Connect IQ Store invulvelden

Kant-en-klare copy-paste-lijst voor <https://apps-developer.garmin.com/developer/upload> en updates van bestaande apps (**18 faces**: **13 v2-faces met expliciete keuze Analog / Digital via `Dial style`** + **flagship Mosaic** + **4 nieuwe Premium Collection flagships: Onyx, Prisma, Terranova en Velocita** met native fēnix 8 on-watch editor, Full AMOLED Black `#000000` en Hold-to-Launch; **Lumen**, **Helio** en **Eclipse** zijn verwijderd).

> **Limieten & regels:** Title max. **50** tekens · Description en What's New max. **4000** tekens · **Geen emoji's, geen HTML, geen `<` of `>`, geen vet/tabellen** · Hero **1440×720** px (≤ 2048 KB) · Cover **500×500** px (< 300 KB, niet-zwart, niet-transparant, min. 10 px padding, geen tekst) · Screenshots **< 150 KB** per stuk (max. 5).

## Vaste antwoorden voor alle 18 faces
- **Version:** **`2`** voor alle 13 losse v2-faces (Vesper, Solstice, Meridian, Atlas, Aurora, Pulse, Tempo, Chrono, Duo, Vantage, Tide, Luna, Ember); **`1`** voor **Mosaic** en de 4 nieuwe Premium Collection flagships (**Onyx**, **Prisma**, **Terranova**, **Velocita**).
- **Beta App:** aangevinkt (privé beta, update op bestaande app met dezelfde app-ID en developer key)
- **App Type:** `Watch Face` (`fenix847mm`, 454×454 AMOLED)
- **Privacy Policy** (*collect user data?*): **`No`**
- **ANT+ Profiles:** **`No`**
- **Regional Limits:** **`No`**
- **Add Icons for App Store on Device (Optional):** **`No`**
- **Preview Video / iOS / Android Companion URL:** *(leeg)*
- **Email Address:** `<vul-een-niet-persoonlijk-emailadres-in@voorbeeld.nl>` *(publiek zichtbaar)*
- **Source Code URL (Optional):** `https://github.com/Tufein/NeonPulse`
- **Review Notification:** **`Yes`** · **App Migration:** **`No`** · **Monetization:** **`No`**

---

## 1. Vesper — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Vesper.iq` (`upload/Vesper.iq`)
- **Manifest AppID:** `4063ba0e-07e1-4037-a2e1-56b8397c8a29`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Vesper
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Vesper is a customizable ring-style watch face for the Garmin fenix 8 AMOLED (454x454), now with a new analog dial as the default in version 2 while keeping the original digital style.

Six rounded gauge arcs (top, right, three left, bottom) and three circular progress widgets surround luminous skeletonized analog hands and a smooth sweeping seconds needle (or pulse dot), with dim tracks, bright fills, and optional neon glow. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Analog (default) or original Digital layout
- 4 color themes (Neon, Sunset, Arctic, Mono) plus Custom mode with per-element colors and two hex slots
- Configurable metrics: battery, heart rate, steps, calories, active minutes, body battery, floors, distance (km/mi), stress, temperature, and notifications
- Charging, phone-disconnected, and low-battery (20%) alerts
- Pure-black dimmed always-on mode (analog hands without seconds or digital time) with optional burn-in shift

Vesper is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a custom analog dial as the new default with luminous skeletonized hands and smooth sweeping seconds inside the 6 gauge arcs and 3 ring widgets. The original digital layout remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Vesper is een aanpasbare ring-wijzerplaat voor de Garmin fenix 8 AMOLED (454x454). Versie 2 introduceert een nieuwe analoge wijzerplaat als standaard (skeletwijzers met vloeiende secondewijzer binnen de 6 bogen en 3 widgets), terwijl de originele digitale weergave volledig beschikbaar blijft via Instellingen - Dial style. Inclusief 4 kleurthema's, neongloed, statusbadges en burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `vesper-hero-1440x720.png` (674.5 KB) · `vesper-cover-500x500.png` (90.9 KB) · `vesper-screen-01.png` (76.9 KB — Analog v2) · `vesper-screen-02.png` (62.9 KB — Digital) · `vesper-screen-03.png` (9.1 KB — Always-on Analog)

---

## 2. Solstice — Version 2 (Analog default + Digital added)
- **Bestand:** `bin/Solstice.iq` (`upload/Solstice.iq`)
- **Manifest AppID:** `3c7fdaea-5e0d-4162-a90b-3b846d3e9500`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Stylish` · **Subcategory:** *(leeg)*

**Title**
```text
Solstice
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Solstice is a minimalist analog-digital watch face crafted for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with an explicit choice between the original Analog dial (default) and a dedicated Digital mode under Settings - Dial style.

In Analog mode, a clean dark dial with slender tapered hour and minute hands pairs with an upper solar daylight arc featuring a glowing sun marker that tracks sunrise to sunset (falling back to 06:00-20:00 when no location is available), optional digital time, and a slim three-stat footer. In Digital mode, a bold digital clock takes center stage beneath the glowing solar arc with a live sweeping seconds indicator and progress rail, 12h AM/PM support, formatted date, and the same three-stat footer.

Key features:
- Version 2 Dial style setting: original Analog (default) or new Digital mode
- 3 palettes (Solar, Ice, Mono) plus selectable accent color override and background shades
- Upper daylight progress arc with horizon ticks and breathing sun marker
- Analog mode: tapered hands, optional sweeping seconds hand, and optional secondary digital time (Digital time setting applies to Analog mode; Digital mode always displays the main clock)
- Digital mode: prominent digital time (watch setting, 12h, or 24h), live seconds readout, outer seconds dot, and sweeping progress rail
- Configurable 3-stat footer: battery, steps, heart rate, calories, body battery, floors, or distance (km/mi)
- Dimmed always-on mode matching your chosen Analog or Digital style with optional burn-in shift

Solstice is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 adds a dedicated Digital mode alongside the existing Analog dial. Switch anytime under Settings - Dial style (Analog default, or Digital). Digital mode features a bold primary clock, live sweeping seconds indicator and progress rail, the glowing solar daylight arc, 3-stat footer, and dimmed digital always-on mode with burn-in shift.
```

**Description (NL, optioneel)**
```text
Solstice v2 is een minimalistische wijzerplaat voor de Garmin fenix 8 AMOLED (454x454) met keuze tussen de bestaande analoge stijl (standaard) en een nieuwe digitale modus via Instellingen - Dial style. Inclusief daglicht-zonboog, vloeiende animaties, 3 thema's, 3-stat footer en burn-in-veilige always-on modus voor zowel analoog als digitaal. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `solstice-hero-1440x720.png` (588.4 KB) · `solstice-cover-500x500.png` (43.8 KB) · `solstice-screen-01.png` (26.5 KB — Analog) · `solstice-screen-02.png` (26.5 KB — Digital v2) · `solstice-screen-03.png` (7.4 KB — Always-on Analog)

---

## 3. Meridian — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Meridian.iq` (`upload/Meridian.iq`)
- **Manifest AppID:** `34c945a5-8a60-44fc-8d7e-96f6945b3ca3`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Meridian
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Meridian is a high-contrast typographic watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with a bespoke editorial analog dial as the new default while keeping the original stacked digital mode.

Bold 12/3/6/9 numerals and crisp rectangular architectural hands sit framed by slim vertical edge progress bars for steps, battery, and heart rate, a clean date header above, and three rounded complication chips below. Switch between Analog and Digital anytime under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Analog (default) or original stacked Digital layout
- Architectural rectangular hands with optional accent color on the minute hand
- Vertical progress bars for steps, battery, and heart rate
- 5 high-contrast accent themes (Cyan, Lime, Amber, Coral, Azure) plus pure Monochrome
- 3 configurable bottom chips and low-battery color cue at 20%
- Pure-black dimmed always-on mode with optional burn-in shift

Meridian is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a typographic analog dial with 12/3/6/9 numerals, rectangular architectural hands, and sweeping seconds alongside the existing vertical edge bars and chips. The original stacked digital style remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Meridian v2 introduceert een typografische analoge wijzerplaat met 12/3/6/9-cijfers, rechthoekige architecturale wijzers en vloeiende secondewijzer, gecombineerd met de verticale balken en 3 chips. De originele digitale stijl blijft behouden via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `meridian-hero-1440x720.png` (565.8 KB) · `meridian-cover-500x500.png` (35.3 KB) · `meridian-screen-01.png` (19.8 KB — Analog v2) · `meridian-screen-02.png` (20.1 KB — Digital) · `meridian-screen-03.png` (6.0 KB — Always-on Analog)

---

## 4. Atlas — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Atlas.iq` (`upload/Atlas.iq`)
- **Manifest AppID:** `9d5379bb-b059-45fd-b12c-f2eb97d0aed4`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Atlas
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Atlas is a rectilinear modular instrument watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with a square analog dial as the new default while keeping the original digital grid.

Strictly designed with zero arcs or circles, four configurable corner cells with flat meter bars frame a crisp square analog instrument with flat-tipped tactical hands and sweeping seconds. Switch between Analog and Digital anytime under Settings - Dial style.

Key features:
- Version 2 Dial style setting: square tactical Analog (default) or original Digital grid
- Zero arcs or circles: crisp hairline grid and flat meter bars
- 3 color schemes (Tactical, Amber, Slate) and 3 dark background tones
- 4 configurable corner cells across 11 metrics plus status tag and low-battery alert
- Pure-black dimmed always-on mode with optional burn-in shift

Atlas is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a rectilinear square analog tactical dial inside the 2x2 flat-bar grid with sweeping seconds. The original modular digital grid remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Atlas v2 voegt een strakke vierkante tactische analoge wijzerplaat (zonder bogen of cirkels) toe binnen het 2x2-raster met vlakke balkjes. De originele digitale weergave blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `atlas-hero-1440x720.png` (552.1 KB) · `atlas-cover-500x500.png` (35.1 KB) · `atlas-screen-01.png` (19.2 KB — Analog v2) · `atlas-screen-02.png` (20.2 KB — Digital) · `atlas-screen-03.png` (7.3 KB — Always-on Analog)

---

## 5. Aurora — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Aurora.iq` (`upload/Aurora.iq`)
- **Manifest AppID:** `ed2af5d5-3456-4807-8eef-fb8d03e7e93e`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Nature` · **Subcategory:** *(leeg)*

**Title**
```text
Aurora
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Aurora is an organic living northern lights watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with tapered Nordic spear analog hands as the new default while keeping the original asymmetric digital layout.

Four layered borealis curtains undulate continuously above a calm Arctic fjord silhouette, paired with floating star-diamond hour indices, sleek tapered analog hands, a sweeping comet seconds needle, and a horizontal horizon goal bar. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Analog (default) or original asymmetric Digital layout
- 4 atmospheric borealis palettes (Boreal Emerald, Polar Violet, Arctic Rose, Solar Ice)
- Multi-layer undulating northern lights ribbons, shimmer rays, and drifting polar dust (awake only)
- Configurable horizontal goal bar and secondary data field
- Pure-black dimmed always-on mode with optional burn-in shift

Aurora is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a floating star-diamond analog dial with tapered Nordic spear hands and sweeping comet seconds over the flowing northern lights curtains. The original asymmetric digital style remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Aurora v2 combineert de vloeiende noorderlichtgordijnen en Arctische fjord met een zwevende ster-wijzerplaat, ranke speerwijzers en komeet-secondewijzer. De originele digitale stijl blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `aurora-hero-1440x720.png` (610.9 KB) · `aurora-cover-500x500.png` (43.1 KB) · `aurora-screen-01.png` (28.0 KB — Analog v2) · `aurora-screen-02.png` (27.1 KB — Digital) · `aurora-screen-03.png` (5.6 KB — Always-on Analog)

---

## 6. Pulse — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Pulse.iq` (`upload/Pulse.iq`)
- **Manifest AppID:** `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Pulse
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Pulse is a clinical biometric oscilloscope health monitor watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with clinical syringe analog hands as the new default while keeping the original digital monitor.

Set over an etched coordinate grid, sharp syringe analog hands and a pulsing phosphor hub hover above a compact live sweeping ECG oscilloscope strip with BPM/Zone readout and three vertical segmented equalizer bar meters. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Analog (default) or original Digital ECG monitor
- 4 clinical telemetry palettes (Biometric Green, Cardiac Coral, Clinical Cyan, Amber Lab)
- Live sweeping phosphor ECG trace scaled subtly to your heart rate (awake only)
- 3 vertical 7-segment bar columns for steps, Body Battery, and calories
- Pure-black dimmed always-on mode with optional burn-in shift

Pulse is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a clinical analog crosshair dial with syringe hands, pulsing hub, compact live ECG strip, and 3 vertical bar meters. The original digital monitor remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Pulse v2 introduceert een klinische analoge wijzerplaat met spuitwijzers en kloppend centrum boven de live ECG-oscilloscoop en 3 verticale balkmeters. De originele digitale monitor blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `pulse-hero-1440x720.png` (563.0 KB) · `pulse-cover-500x500.png` (37.7 KB) · `pulse-screen-01.png` (22.8 KB — Analog v2) · `pulse-screen-02.png` (21.4 KB — Digital) · `pulse-screen-03.png` (6.3 KB — Always-on Analog)

---

## 7. Tempo — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Tempo.iq` (`upload/Tempo.iq`)
- **Manifest AppID:** `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Tempo
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Tempo is an athletic motorsport telemetry watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with a redline tachometer analog dial as the new default while keeping the original italic digital speedometer.

A 10-block slanted F1 RPM heart-rate zone counter crowns a bold analog tachometer dial with redline indices, tapered racing-needle hands, sweeping seconds, and a diagonal split telemetry deck below. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Motorsport Analog tachometer (default) or original Digital speedometer
- 4 high-energy racing palettes (Volt Yellow, Track Orange, Racing Cyan, Scuderia Red)
- 10-block slanted RPM heart-rate zone counter (Z1-Z5 with live pulse)
- 2 configurable training metrics in a diagonal split deck plus battery gauge
- Pure-black dimmed always-on mode with optional burn-in shift

Tempo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a motorsport tachometer analog dial with redline zone indices, tapered racing hands, sweeping seconds, 10-block F1 RPM bar, and diagonal split telemetry deck. The original italic digital layout remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Tempo v2 introduceert een motorsport-toerenteller als analoge wijzerplaat met redline-zone, spitse racewijzers, 10-bloks F1 RPM-balk en diagonaal gedeeld telemetrievak. De originele digitale stijl blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tempo-hero-1440x720.png` (586.6 KB) · `tempo-cover-500x500.png` (42.4 KB) · `tempo-screen-01.png` (27.7 KB — Analog v2) · `tempo-screen-02.png` (24.4 KB — Digital) · `tempo-screen-03.png` (8.8 KB — Always-on Analog)

---

## 8. Chrono — Version 2 (Analog default + Digital added)
- **Bestand:** `bin/Chrono.iq` (`upload/Chrono.iq`)
- **Manifest AppID:** `b187fed2-6967-4373-94ae-eaf9bac4f5fe`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Analog` · **Subcategory:** *(leeg)*

**Title**
```text
Chrono
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Chrono is a classic dress chronograph watch face for the Garmin fenix 8 AMOLED (454x454) crafted with authentic horological detail and zero neon glow. Version 2 keeps the heritage mechanical analog chronograph as the default and adds an original digital chronoscope mode under Settings - Dial style.

In Analog mode, subtle sunburst dial etching, a crisp outer railway minute track, applied metallic baton indices with a double-baton 12, a framed date aperture, three recessed Tri-Compax subdials, two-tone faceted Dauphine hands, and a silky sweeping central chronograph needle bring timeless watchmaking to your wrist. In Digital mode, a recessed beveled chronoscope aperture showcases bold digital time alongside a live crimson seconds register, sweeping chronoscope rail, twin recessed telemetry cards for your chosen subdial metrics, and a 24-hour scale bar.

Key features:
- Version 2 Dial style setting: original Analog chronograph (default) or new Digital chronoscope
- 4 classic watchmaking dials (Champagne Enamel, Racing Green, Midnight Rose, and Silver Panda with contrasting dark window and cards)
- Analog mode: three recessed Tri-Compax subdials, Dauphine hands, and sweeping central chronograph hand
- Digital mode: beveled time aperture with live seconds and 24H/AM/PM register, sweeping railway bezel marker, twin telemetry cards (SubLeft and SubBottom), and 24-hour scale bar
- Toggleable railway minute track and framed mechanical date window
- Automatic pure-black OLED-safe always-on mode matching Analog or Digital with burn-in shift

Chrono is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 adds a dedicated Digital chronoscope mode alongside the classic Analog dress chronograph. Switch anytime under Settings - Dial style (Analog default, or Digital). Digital mode brings a beveled time aperture with live seconds register, sweeping railway bezel marker, twin telemetry cards (SubLeft and SubBottom), 24-hour scale bar, all 4 watchmaking palettes (including contrasting Silver Panda), and dimmed digital always-on mode with burn-in shift.
```

**Description (NL, optioneel)**
```text
Chrono v2 is een klassieke dress-chronograaf zonder neon voor de Garmin fenix 8 AMOLED (454x454) met keuze tussen de bestaande analoge chronograaf (standaard) en een nieuwe digitale chronoscoop via Instellingen - Dial style. Inclusief alle 4 horlogethema's (o.a. Champagne Enamel en contrasterende Silver Panda), twin telemetriekaarten, 24u-schaal, vloeiende animaties en burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `chrono-hero-1440x720.png` (678.1 KB) · `chrono-cover-500x500.png` (93.5 KB) · `chrono-screen-01.png` (74.2 KB — Analog) · `chrono-screen-02.png` (46.2 KB — Digital v2, Silver Panda) · `chrono-screen-03.png` (7.2 KB — Always-on Analog)

---

## 9. Duo — Version 2 (Analog GMT default + Digital kept)
- **Bestand:** `bin/Duo.iq` (`upload/Duo.iq`)
- **Manifest AppID:** `481ee766-770c-4d4a-80b2-6380e9679e16`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Around the world` · **Subcategory:** *(leeg)*

**Title**
```text
Duo
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Duo is a dual-time world clock watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with a classic bi-color 24-hour GMT analog dial as the new default while keeping the original Solari split-flap digital board.

A gold-and-navy 24-hour day/night bezel pairs with a dedicated 24-hour GMT hand tracking your second timezone, faceted local hour and minute hands, a lollipop sweeping seconds needle, and a hinged Solari plaque displaying the IATA airport tag, dual time, and metric. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: 24h GMT Analog (default) or original Solari split-flap Digital board
- 4 travel palettes (Terminal Amber, Eurostar Cyan, Aviation Gold, Boarding Paper)
- 26 UTC offsets (including UTC+5:30) and 12 airport/city IATA badges
- Configurable lower boarding metric and dimmed always-on mode with burn-in shift

Duo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a bi-color 24-hour day/night GMT analog bezel, hollow-arrow GMT hand, faceted local hands, and a Solari dual-time plaque. The original split-flap digital departure board remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Duo v2 introduceert een tweekleurige 24-uurs dag/nacht GMT analoge wijzerplaat met eigen GMT-wijzer en Solari wereldtijdplaatje. Het originele split-flap vertrekbord blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `duo-hero-1440x720.png` (607.1 KB) · `duo-cover-500x500.png` (46.0 KB) · `duo-screen-01.png` (31.4 KB — Analog GMT v2) · `duo-screen-02.png` (16.9 KB — Digital) · `duo-screen-03.png` (8.2 KB — Always-on Analog)

---

## 10. Vantage — Version 2 (Analog HUD default + Digital kept)
- **Bestand:** `bin/Vantage.iq` (`upload/Vantage.iq`)
- **Manifest AppID:** `7c21bca9-0b29-490a-a0f3-660f093022ca`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Vantage
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Vantage is a military field expedition and aviation HUD watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with tactical broad-arrow analog hands as the new default while keeping the original stencil digital HUD.

The linear sliding compass heading tape stays overhead while rugged broad-arrow sword hands, sweeping crosshair seconds, oscillating horizon wing ticks, corner reticle brackets, two chamfered octagonal telemetry bays, and a 10-block power gauge anchor the dial. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Tactical HUD Analog (default) or original Digital HUD
- 4 tactical expedition palettes (Olive Field, Coyote Sand, Cockpit Amber, Night Ops Red)
- Linear sliding HUD compass tape and oscillating artificial-horizon wing ticks (awake only)
- 2 chamfered octagonal telemetry bays configurable across 12 metrics
- Pure-black dimmed always-on mode with optional burn-in shift

Vantage is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces tactical broad-arrow analog hands and a 360-degree reticle dial under the sliding HUD compass tape, paired with chamfered octagonal telemetry bays. The original stencil digital HUD remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Vantage v2 introduceert tactische broad-arrow analoge wijzers en een 360-graden vizierplaat onder de schuivende HUD-kompasband met afgeschuinde telemetrievakken. De originele digitale HUD blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `vantage-hero-1440x720.png` (573.5 KB) · `vantage-cover-500x500.png` (41.9 KB) · `vantage-screen-01.png` (27.5 KB — Analog HUD v2) · `vantage-screen-02.png` (24.1 KB — Digital) · `vantage-screen-03.png` (7.3 KB — Always-on Analog)

---

## 11. Tide — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Tide.iq` (`upload/Tide.iq`)
- **Manifest AppID:** `ad58bdb7-645b-4f9d-85db-ea0929519f74`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Marine` · **Subcategory:** *(leeg)*

**Title**
```text
Tide
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Tide is an illustrated layered coastal horizon watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with nautical leaf analog hands as the new default while keeping the original serene open-sky digital readout.

High-contrast outlined maritime hands and a sweeping buoy-amber seconds needle float smoothly above three overlapping parallax ocean swells driven by temperature or elevation trend, flanked by pearl indices, sunrise/sunset times, and two deep-sea telemetry fields. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Nautical Analog (default) or original Digital horizon
- 4 coastal landscape palettes including bright daylight (Nordic Sea, Pacific Daylight, Golden Cove, Storm Slate)
- Three parallax ocean swells with bobbing marker buoy (awake only)
- Sunrise/sunset horizon times and 2 configurable lower fields
- Pure-black dimmed always-on mode with optional burn-in shift

Tide is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces outlined nautical leaf analog hands, pearl indices, and a buoy-amber sweeping seconds needle over the three rolling coastal swells. The original open-sky digital layout remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Tide v2 voegt contrasterende nautische bladwijzers en een boei-kleurige secondewijzer toe boven de drie rollende zeegolven. De originele digitale stijl blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tide-hero-1440x720.png` (686.3 KB) · `tide-cover-500x500.png` (44.3 KB) · `tide-screen-01.png` (26.9 KB — Analog v2) · `tide-screen-02.png` (23.7 KB — Digital) · `tide-screen-03.png` (5.1 KB — Always-on Analog)

---

## 12. Luna — Version 2 (Analog default + Digital kept)
- **Bestand:** `bin/Luna.iq` (`upload/Luna.iq`)
- **Manifest AppID:** `eec914a9-bcbb-49a7-99fe-0a1a59263081`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Nature` · **Subcategory:** *(leeg)*

**Title**
```text
Luna
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Luna is a celestial observatory planisphere watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with antique Breguet-ring analog hands as the new default while keeping the original digital layout.

A cratered synodic moon disc and inclined elliptical brass orbit anchor an engraved celestial chapter ring, constellation asterisms, twinkling stars, sculpted Breguet-ring hands, and a sweeping brass star-tipped seconds needle. Switch anytime between Analog and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: Observatory Analog (default) or original Digital planisphere
- 4 celestial palettes (Royal Brass, Obsidian Silver, Rose Nebula, Midnight Emerald)
- Scanline-accurate moon phase disc with phase label and illumination percentage
- Inclined elliptical orbit with live planetoid and twinkling stars (awake only)
- Pure-black dimmed always-on mode with optional burn-in shift

Luna is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces an observatory analog chapter ring with antique Breguet-ring hands and a star-tipped brass seconds needle encircling the cratered moon orrery. The original digital planisphere remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Luna v2 introduceert antieke Breguet-wijzers en een gegraveerde hemelring rondom de kratermaan en gekantelde messing omloopbaan. De originele digitale stijl blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `luna-hero-1440x720.png` (659.9 KB) · `luna-cover-500x500.png` (55.8 KB) · `luna-screen-01.png` (41.4 KB — Analog v2) · `luna-screen-02.png` (31.2 KB — Digital) · `luna-screen-03.png` (7.9 KB — Always-on Analog)

---

## 13. Ember — Version 2 (Ana-Digi default + Digital kept)
- **Bestand:** `bin/Ember.iq` (`upload/Ember.iq`)
- **Manifest AppID:** `ea929444-3225-4132-9f9a-d86c25d3d6b1`
- **App Version (portal):** **`2`** (Beta App aangevinkt)
- **Category:** `Retro` · **Subcategory:** *(leeg)*

**Title**
```text
Ember
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Ember is an authentic 1980s retro quartz LCD and warm VFD watch face for the Garmin fenix 8 AMOLED (454x454), updated in version 2 with an ana-digi quartz layout as the new default while keeping the original full 7-segment digital display.

Inside a recessed LCD glass window, a blocky beveled quartz analog chamber sits beside a live 7-segment seconds sub-window with ghosted unlit segments, a 7-day inverted weekday bar, a 4-bar battery icon, a sweeping cadence meter, and two telemetry panels. Switch anytime between Analog (ana-digi) and Digital under Settings - Dial style.

Key features:
- Version 2 Dial style setting: retro Ana-Digi (default) or original full 7-segment Digital LCD
- 4 authentic retro styles (Ember VFD, Classic Sage LCD, Amber Illuminator, Indiglo Teal)
- Custom beveled vector 7-segment digits with toggleable ghost segments
- Inverted weekday bar, 4-bar battery icon, cadence bar, and 2 configurable data panels
- Pure-black dimmed always-on mode with optional burn-in shift

Ember is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Version 2 introduces a retro 1980s ana-digi hybrid layout combining a beveled quartz analog dial chamber with a live 7-segment seconds sub-window and ghost segments. The original full 7-segment digital LCD remains available under Settings - Dial style.
```

**Description (NL, optioneel)**
```text
Ember v2 introduceert een retro jaren-80 ana-digi layout met een analoge quartz-wijzerplaat naast een 7-segment secondenvenster en ghost-segmenten. De originele volledige 7-segment digitale LCD blijft beschikbaar via Instellingen - Dial style. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `ember-hero-1440x720.png` (557.8 KB) · `ember-cover-500x500.png` (31.3 KB) · `ember-screen-01.png` (16.6 KB — Ana-Digi v2) · `ember-screen-02.png` (15.8 KB — Digital) · `ember-screen-03.png` (4.6 KB — Always-on Analog)

---

## 14. Mosaic — Version 1 (Flagship On-Watch Customizable & Hold to Launch)
- **Bestand:** `bin/Mosaic.iq` (`upload/Mosaic.iq`)
- **Manifest AppID:** `04bf365b-cee7-487f-933f-e675686cb517`
- **App Version (portal):** **`1`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Mosaic
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Mosaic is the flagship modular watch face of the Vesper Collection for the Garmin fenix 8 AMOLED (454x454), combining sculpted horological depth, dedicated Full AMOLED Black (#000000) modes, rich on-watch color palettes, and interactive Hold-to-Launch complications.

Seven native on-watch styles share six customizable complication tiles with crisp category micro-icons and dual-tone luminous progress bars, all editable directly on your wrist in the native fenix 8 watch face editor. Choose between four rich architectural styles with layered tonal depth, radial guilloche engraving, lumed Dauphine hands, and beveled glass-ceramic tiles—Studio Hybrid, Grid Digital, Chrono Analog, and Minimal Editorial—or switch instantly to three dedicated Full AMOLED Black styles (AMOLED Black Studio, AMOLED Black Grid, and AMOLED Black Chrono) engineered with an exact #000000 canvas and pure-black tile interiors for maximum OLED contrast and battery efficiency.

Press and hold a panel to open its app on the watch; tap a panel in the watch face editor to configure it.

Key features:
- Native fenix 8 on-watch editor (API 5.1.0): choose from 7 styles (4 architectural + 3 Full AMOLED Black #000000), 6 complication panels, 18 harmonic AMOLED accent palettes (each paired with a curated secondary highlight), and 12 high-contrast data colors directly on the watch, with up to 4 saved presets
- Official Hold-to-Launch navigation on all 6 panels across all 7 styles: press and hold any tile to jump straight to its Garmin widget or Connect IQ publisher app
- Broad complication support: steps, heart rate, battery, weather, temperature, high/low temperature, date, weekday, calendar events, notifications, body battery, stress, calories, floors, active minutes, sunrise and sunset, weekly run/bike distance, altitude, pressure, Pulse Ox, VO2 max, recovery time, respiration rate, training status, plus third-party Connect IQ complications in the top crown panel
- Rich visual craftsmanship: 24-ray and concentric guilloche dial engraving, sculpted glass-ceramic tiles with specular top highlights, custom vector micro-icons, counterweight sweep seconds, orbital comet bezel, diamond colon pips, and smooth 15 fps High-Power motion that pauses automatically in sleep and edit mode
- Companion settings in Garmin Connect for curated color palette presets (including Pure AMOLED Black override for any style), dial finish detail, time format, seconds toggle, date format, tile frames, ambient glow, goals, always-on content, and burn-in shift
- Pure-black dimmed always-on display matching your chosen analog or digital style with optional burn-in shift

Mosaic is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial release of Mosaic: 7 native on-watch styles including 4 rich architectural designs (Studio Hybrid, Grid Digital, Chrono Analog, Minimal Editorial) and 3 dedicated Full AMOLED Black (#000000) editions (AMOLED Black Studio, AMOLED Black Grid, AMOLED Black Chrono), 6 tap-to-configure and hold-to-launch complication tiles with vector micro-icons, 18 harmonic on-watch accent palettes, 12 on-watch data colors, companion palette presets, smooth High-Power motion, and burn-in-safe always-on display.
```

**Description (NL, optioneel)**
```text
Mosaic is de flagship modulaire wijzerplaat van de Vesper Collection voor de Garmin fenix 8 AMOLED (454x454), met rijke horologische diepte, 3 echte Full AMOLED Black (#000000) stijlen, uitgebreide kleurkeuzes direct op het horloge en officiële Hold-to-Launch complicaties. Kies in de native fenix 8 watchface-editor uit 7 stijlen (Studio Hybrid, Grid Digital, Chrono Analog, Minimal Editorial, AMOLED Black Studio, AMOLED Black Grid en AMOLED Black Chrono), 6 aanpasbare complicatie-vlakken met micro-iconen en tweekleurige voortgangsbalken, 18 harmonische accentkleuren en 12 datakleuren. Houd een vlak ingedrukt op het horloge om de bijbehorende app of widget te openen; tik op een vlak in de watchface-editor om het vlak in te stellen. Inclusief guilloche-wijzerplaten, vloeiende High-Power animaties en een puur zwarte, burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `mosaic-hero-1440x720.png` (779.2 KB) · `mosaic-cover-500x500.png` (107.9 KB) · `mosaic-screen-01.png` (92.6 KB — Studio Hybrid, Luminous Teal) · `mosaic-screen-02.png` (33.7 KB — AMOLED Black Grid, Full #000000) · `mosaic-screen-03.png` (85.1 KB — Chrono Analog, Solar Gold)

---

## 15. Onyx — Version 1 (Premium Flagship Haute Horlogerie & Tourbillon)
- **Bestand:** `bin/Onyx.iq` (`upload/Onyx.iq`)
- **Manifest AppID:** `5dec93ea-cf13-4038-ba17-80237e09dedc`
- **App Version (portal):** **`1`** (Beta App aangevinkt)
- **Category:** `Analog` · **Subcategory:** *(leeg)*

**Title**
```text
Onyx
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Onyx is a haute horlogerie obsidian and black ceramic flagship watch face crafted for the Garmin fenix 8 AMOLED (454x454), blending Swiss mechanical craftsmanship with full native on-watch customization and Hold-to-Launch complications.

Five distinct on-watch styles showcase deep obsidian ceramic architecture, engine-turned radial and concentric guilloche dial engraving, an animated 6 o'clock open-heart tourbillon escapement with oscillating balance wheel and ruby jewel center, faceted lumed hands with Breguet crescent counterweight sweep seconds, and five sculpted bevelled ceramic registers. Choose from Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital, Skeleton Noir, or the dedicated AMOLED Black Tourbillon style engineered with an exact #000000 canvas and pure-black register interiors for maximum OLED depth and efficiency.

Press and hold a register to open its app on the watch; tap a register in the watch face editor to configure it.

Key features:
- Native fenix 8 on-watch editor (API 5.1.0): 5 luxury styles (including Full AMOLED Black #000000), 5 configurable complication registers, 16 precious-metal and enamel accent palettes (Champagne Gold, Rose Gold, Brushed Platinum, Royal Sapphire, Emerald Enamel, Ruby Crimson, and more), and 10 high-contrast data colors, with up to 4 saved presets
- Official Hold-to-Launch navigation on all 5 registers across all 5 styles: press and hold any register to open its Garmin widget or Connect IQ publisher app
- Broad complication support: battery, steps, heart rate, temperature, weather, high/low temperature, body battery, calories, stress, floors, active minutes, notifications, date, weekday, calendar events, sunrise and sunset, weekly run/bike distance, altitude, pressure, recovery time, Pulse Ox, VO2 max, respiration rate, training status, plus any native or third-party Connect IQ complication in the top crown aperture
- Living mechanical High-Power motion at 15 fps: rotating 3-arm tourbillon carriage, oscillating hairspring balance wheel, smooth sweeping seconds, subtle ceramic bezel sheen, and cubic-eased reserve bars that pause automatically in sleep and edit mode
- Companion settings in Garmin Connect under Settings - Color palette preset (including Pure AMOLED Black override), guilloche detail, time format, seconds toggle, date format, tourbillon motion toggle, register frames, goals, always-on content, and burn-in shift
- Pure-black dimmed always-on display matching your chosen analog or digital style with optional burn-in shift

Onyx is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial release of Onyx: 5 haute horlogerie on-watch styles (Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital, Skeleton Noir, and Full AMOLED Black Tourbillon #000000), animated open-heart tourbillon escapement, 5 tap-to-configure and hold-to-launch ceramic registers, 16 precious-metal accent palettes, 10 data colors, smooth High-Power motion, and burn-in-safe always-on display.
```

**Description (NL, optioneel)**
```text
Onyx is een haute horlogerie obsidiaan- en keramiek-flagship wijzerplaat voor de Garmin fenix 8 AMOLED (454x454) met volledige native on-watch editor en Hold-to-Launch complicaties. Kies direct op het horloge uit 5 luxe stijlen (Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital, Skeleton Noir en Full AMOLED Black Tourbillon #000000), 5 aanpasbare keramische registers met micro-iconen, 16 edelmetaal- en emaille-accentkleuren en 10 datakleuren. Met gegraveerde guilloche, een levend open-heart tourbillon-echappement met robijnlager, gelumde wijzers, vloeiende 15 fps High-Power beweging en een puur zwarte burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `onyx-hero-1440x720.png` (823.6 KB) · `onyx-cover-500x500.png` (131.4 KB) · `onyx-screen-01.png` (115.4 KB — Tourbillon Open-Heart, Champagne Gold) · `onyx-screen-02.png` (69.9 KB — AMOLED Black Tourbillon, Full #000000) · `onyx-screen-03.png` (98.5 KB — Skeleton Noir, Royal Sapphire)

---

## 16. Prisma — Version 1 (Premium Flagship Kinetic Glass & Light Refraction)
- **Bestand:** `bin/Prisma.iq` (`upload/Prisma.iq`)
- **Manifest AppID:** `5e994fc1-52ff-48c7-b3c9-419a1bf57903`
- **App Version (portal):** **`1`** (Beta App aangevinkt)
- **Category:** `Stylish` · **Subcategory:** *(leeg)*

**Title**
```text
Prisma
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Prisma is a kinetic glass and prismatic light refraction flagship watch face designed for the Garmin fenix 8 AMOLED (454x454), pairing bold contemporary editorial typography with iridescent dispersion waves, native on-watch customization, and Hold-to-Launch complications.

Five distinct on-watch styles bring optical crystal depth to life across every glance: Prism Editorial with sweeping angled crystal planes and frosted cut-crystal tiles, Stained Glass Stack with monumental stacked hours over minutes and architectural stained-glass flanks, Spectral Wave with flowing three-band iridescent dispersion sine waves, Facet Chrono with an octagonal refracting crystal analog-hybrid dial, and AMOLED Black Prism built on an exact #000000 canvas and pure-black crystal card interiors with luminous dual-spectrum borders.

Press and hold any crystal tile to open its app on the watch; tap a tile in the watch face editor to configure it.

Key features:
- Native fenix 8 on-watch editor (API 5.1.0): 5 kinetic styles (including Full AMOLED Black #000000), 6 customizable complication tiles, 16 curated spectral accent palettes (each generating a tri-spectral light harmony), and 10 high-contrast crystal data colors, with up to 4 saved presets
- Official Hold-to-Launch navigation on all 6 tiles across all 5 styles: press and hold any card to launch its Garmin widget or Connect IQ publisher app
- Broad complication support: battery, steps, heart rate, temperature, weather, high/low temperature, body battery, calories, stress, floors, active minutes, notifications, date, weekday, calendar events, sunrise and sunset, weekly run/bike distance, altitude, pressure, recovery time, Pulse Ox, VO2 max, respiration rate, training status, plus any native or third-party Connect IQ complication in the top crown capsule
- Fluid 15 fps High-Power light animations: drifting caustic refraction planes, undulating tri-spectral dispersion waves, orbiting spectral bezel light trail, shimmering crystal top bevels, and smooth bar easing that pause automatically in sleep and edit mode
- Companion settings in Garmin Connect under Settings - Color palette preset (including Pure AMOLED Black override), glass refraction intensity, time format, seconds toggle, date format, crystal card frames, ambient glow, goals, always-on content, and burn-in shift
- Pure-black dimmed always-on display matching your chosen digital or analog style with optional burn-in shift

Prisma is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial release of Prisma: 5 kinetic glass on-watch styles (Prism Editorial, Stained Glass Stack, Spectral Wave, Facet Chrono, and Full AMOLED Black Prism #000000), 6 tap-to-configure and hold-to-launch cut-crystal complication tiles, 16 tri-spectral accent palettes, 10 crystal data colors, living prismatic light animations, and burn-in-safe always-on display.
```

**Description (NL, optioneel)**
```text
Prisma is een kinetische glas- en prismalicht-flagship wijzerplaat voor de Garmin fenix 8 AMOLED (454x454), met iriserende lichtbreking, gedurfde editorial typografie, volledige native on-watch editor en Hold-to-Launch complicaties. Kies direct op het horloge uit 5 stijlen (Prism Editorial, Stained Glass Stack, Spectral Wave, Facet Chrono en Full AMOLED Black Prism #000000), 6 aanpasbare kristalvlakken met micro-iconen en tweekleurige spectrumbalken, 16 tri-spectrale accentpaletten en 10 datakleuren. Inclusief vloeiende 15 fps lichtanimaties en een puur zwarte burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `prisma-hero-1440x720.png` (707.5 KB) · `prisma-cover-500x500.png` (78.7 KB) · `prisma-screen-01.png` (63.1 KB — Prism Editorial, Prism Cyan) · `prisma-screen-02.png` (35.3 KB — AMOLED Black Prism, Full #000000) · `prisma-screen-03.png` (63.9 KB — Spectral Wave, Ultraviolet)

---

## 17. Terranova — Version 1 (Premium Flagship Luxury Expedition & Topography)
- **Bestand:** `bin/Terranova.iq` (`upload/Terranova.iq`)
- **Manifest AppID:** `2c633c29-a014-4982-81b6-4c35d5710602`
- **App Version (portal):** **`1`** (Beta App aangevinkt)
- **Category:** `Nature` · **Subcategory:** *(leeg)*

**Title**
```text
Terranova
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Terranova is a luxury alpine expedition and topographic cartography flagship watch face for the Garmin fenix 8 AMOLED (454x454), combining tactile outdoor instrument craft with native on-watch customization and Hold-to-Launch complications.

Five purpose-built on-watch styles adapt seamlessly from summit climbs to everyday wear: Alpine Expedition with engraved multi-peak topographic contour isolines, 360 degree compass bezel, glowing North chevron, broad-arrow expedition hands, and lower alpine elevation ridge; Topo Digital with a sliding upper compass heading tape and animated terrain waves; Compass Rose Hybrid featuring an etched 8-point navigator compass rose and framed 6 o'clock digital readout; Summit Horizon with a sweeping golden-hour daylight arc over a three-layer parallax mountain range; and AMOLED Black Field crafted on an exact #000000 canvas and pure-black chamfered bay interiors for crisp night-expedition clarity.

Press and hold any expedition bay to open its app on the watch; tap a bay in the watch face editor to configure it.

Key features:
- Native fenix 8 on-watch editor (API 5.1.0): 5 expedition styles (including Full AMOLED Black #000000), 5 configurable chamfered titanium bays (defaulting to battery, altitude, temperature, steps, and heart rate), 16 earthy outdoor accent palettes (Expedition Copper, Alpine Moss, Summit Gold, Glacier Cyan, Canyon Terracotta, Night Ops Red, and more), and 10 high-contrast data colors, with up to 4 saved presets
- Official Hold-to-Launch navigation on all 5 bays across all 5 styles: press and hold any bay to open its Garmin widget or Connect IQ publisher app
- Broad outdoor and health complication support: altitude, sea-level pressure, temperature, current weather, high/low temperature, sunrise, sunset, battery, steps, heart rate, body battery, calories, stress, floors, active minutes, notifications, date, weekday, calendar events, weekly run/bike distance, recovery time, Pulse Ox, VO2 max, respiration rate, training status, plus any native or third-party Connect IQ complication in the top crown bay
- Living 15 fps High-Power expedition motion: subtly breathing topographic contours, drifting alpine ridge shimmer, smooth compass-tip sweep seconds, solar horizon marker, and eased metric bars that pause automatically in sleep and edit mode
- Companion settings in Garmin Connect under Settings - Color palette preset (including Pure AMOLED Black override), topographic contour detail, time format, seconds toggle, date format, compass bezel toggle, bay frames, goals, always-on content, and burn-in shift
- Pure-black dimmed always-on display matching your chosen analog or digital style with optional burn-in shift

Terranova is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial release of Terranova: 5 luxury expedition on-watch styles (Alpine Expedition, Topo Digital, Compass Rose Hybrid, Summit Horizon, and Full AMOLED Black Field #000000), engraved topographic contours, 360 degree compass bezel, parallax mountain horizon, 5 tap-to-configure and hold-to-launch chamfered bays, 16 earthy accent palettes, 10 data colors, smooth High-Power motion, and burn-in-safe always-on display.
```

**Description (NL, optioneel)**
```text
Terranova is een luxe expeditie- en topografie-flagship wijzerplaat voor de Garmin fenix 8 AMOLED (454x454) met volledige native on-watch editor en Hold-to-Launch complicaties. Kies direct op het horloge uit 5 stijlen (Alpine Expedition, Topo Digital, Compass Rose Hybrid, Summit Horizon en Full AMOLED Black Field #000000), 5 afgeschuinde expeditie-vlakken (standaard batterij, hoogte, temperatuur, stappen en hartslag), 16 aardse outdoor-accentkleuren en 10 datakleuren. Met gegraveerde hoogtelijnen, 360 graden kompasrand, zonboog en bergsilhouet, vloeiende 15 fps High-Power animaties en een puur zwarte burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `terranova-hero-1440x720.png` (792.9 KB) · `terranova-cover-500x500.png` (99.5 KB) · `terranova-screen-01.png` (84.4 KB — Alpine Expedition, Expedition Copper) · `terranova-screen-02.png` (46.0 KB — AMOLED Black Field, Full #000000) · `terranova-screen-03.png` (64.2 KB — Summit Horizon, Summit Gold)

---

## 18. Velocita — Version 1 (Premium Flagship Motorsport & Avionics Cockpit)
- **Bestand:** `bin/Velocita.iq` (`upload/Velocita.iq`)
- **Manifest AppID:** `f4c7777a-18a2-4991-8c8c-25ec91caf3d9`
- **App Version (portal):** **`1`** (Beta App aangevinkt)
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title**
```text
Velocita
```

**Description** *(EN — geen HTML, geen emoji's)*
```text
Velocita is a motorsport and aviation cockpit telemetry flagship watch face engineered for the Garmin fenix 8 AMOLED (454x454), fusing supercar carbon-weave instrument design with full native on-watch customization and Hold-to-Launch complications.

Five precision on-watch styles turn your wrist into a race-grade instrument cluster: Apex Tachometer with a 270 degree graduated tachometer arc, redline sector, live 10-LED RPM shift-light brow, sculpted redline hands, and central gear/time window; Pitwall Telemetry with an F1 steering-wheel digital readout, 12-LED shift array, and live 5-zone color-coded heart rate telemetry bar; Avionics HUD with an angular fighter-cockpit pitch reticle and heading scale; Chrono GT with a full-diameter 60-400 tachymeter bezel and six orbital motorsport gauge subdials; and AMOLED Black Pitwall built on an exact #000000 canvas and pure-black cockpit pod interiors for razor-sharp stealth contrast.

Press and hold any telemetry pod to open its app on the watch; tap a pod in the watch face editor to configure it.

Key features:
- Native fenix 8 on-watch editor (API 5.1.0): 5 cockpit styles (including Full AMOLED Black #000000), 6 configurable chamfered telemetry pods with segmented LED bars, 16 motorsport accent palettes (Scuderia Red, Racing Amber, Telemetry Cyan, Pitwall Lime, Martini Blue, Papaya Orange, British Racing Green, Carbon Gold, and more), and 10 high-contrast instrument data colors, with up to 4 saved presets
- Official Hold-to-Launch navigation on all 6 pods across all 5 styles: press and hold any telemetry pod to open its Garmin widget or Connect IQ publisher app
- Broad performance and health complication support: heart rate, steps, battery, calories, body battery, temperature, weather, stress, floors, active minutes, weekly run/bike distance, VO2 max, recovery time, training status, altitude, pressure, sunrise and sunset, notifications, date, weekday, calendar events, Pulse Ox, respiration rate, plus any native or third-party Connect IQ complication in the top crown bay
- High-precision 15 fps High-Power motion: live sweeping tachometer and chrono seconds needles, animated RPM shift-light LED sweep, subtle avionics pitch horizon scan, HR-zone pulse dot, and eased segmented LED telemetry bars that pause automatically in sleep and edit mode
- Companion settings in Garmin Connect under Settings - Color palette preset (including Pure AMOLED Black override), carbon weave texture detail, time format, seconds toggle, date format, RPM shift lights toggle, pod frames, calorie and max HR goals, always-on content, and burn-in shift
- Pure-black dimmed always-on display matching your chosen analog or digital style with optional burn-in shift

Velocita is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial release of Velocita: 5 motorsport and avionics on-watch styles (Apex Tachometer, Pitwall Telemetry, Avionics HUD, Chrono GT, and Full AMOLED Black Pitwall #000000), live RPM shift-light LED array, 5-zone HR telemetry strip, 6 tap-to-configure and hold-to-launch cockpit pods with segmented LED meters, 16 racing accent palettes, 10 data colors, smooth High-Power motion, and burn-in-safe always-on display.
```

**Description (NL, optioneel)**
```text
Velocita is een motorsport- en luchtvaartcockpit-flagship wijzerplaat voor de Garmin fenix 8 AMOLED (454x454) met volledige native on-watch editor en Hold-to-Launch complicaties. Kies direct op het horloge uit 5 technische stijlen (Apex Tachometer, Pitwall Telemetry, Avionics HUD, Chrono GT en Full AMOLED Black Pitwall #000000), 6 aanpasbare telemetrie-pods met gesegmenteerde LED-balken, 16 motorsport-accentkleuren en 10 datakleuren. Met 270 graden toerenteller, live RPM shift-light LED's, 5-zone HR-balk, vloeiende 15 fps High-Power beweging en een puur zwarte burn-in-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `velocita-hero-1440x720.png` (773.8 KB) · `velocita-cover-500x500.png` (108.2 KB) · `velocita-screen-01.png` (92.5 KB — Apex Tachometer, Scuderia Red) · `velocita-screen-02.png` (35.3 KB — AMOLED Black Pitwall, Full #000000) · `velocita-screen-03.png` (99.5 KB — Chrono GT, Carbon Gold)
