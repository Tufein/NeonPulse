# Vesper — Garmin Connect IQ Store invulvelden (Step 2: Enter Details)

Kant-en-klare copy-paste-lijst voor <https://apps-developer.garmin.com/developer/upload> (Step 2), in de exacte volgorde van het formulier.

> **Limieten & regels:** Title max. **50** tekens · Description en What's New max. **4000** tekens · **Geen emoji's, geen HTML, geen vet/tabellen** (emoji's leiden tot harde afwijzing) · URL's max. **500** tekens · Hero **1440×720** px (≤ 2048 KB) · Cover **500×500** px (< 300 KB, niet-zwart, niet-transparant, min. 10 px padding, geen tekst) · Screenshots **< 150 KB** per stuk (max. 5).

---

## Statusbox (automatisch gevuld na Step 1)
- **Manifest AppID:** `4063ba0e-07e1-4037-a2e1-56b8397c8a29`
- **Status:** `Verified`
- **Version:** `1`
- **App Type:** `Watch Face`
- **Compatible Devices:** `fēnix 8 - 47mm / 51mm AMOLED` (`fenix847mm`)

---

## Title and Description — English (standaardtaal)

**Title** *(6 / 50 tekens)*
```text
Vesper
```

**Description** *(906 / 4000 tekens — geen HTML, geen emoji's)*
```text
Vesper is a customizable ring-style watch face for the Garmin fenix 8 AMOLED (454x454).

Six rounded gauge arcs (top, right, three left, bottom) and three circular progress widgets display your stats around a clean digital clock, with dim tracks, bright fills, and optional neon glow designed for dark AMOLED screens.

Key features:
- 4 color themes (Neon, Sunset, Arctic, Mono) plus Custom mode with per-element colors and two hex color slots
- Configurable metrics: battery, heart rate, steps, calories, active minutes, body battery, floors, distance (follows watch km/mi setting), stress, temperature, and notifications
- Tick ring with line or glowing dot seconds marker
- Charging, phone-disconnected, and low-battery (20%) alerts
- Always-on mode with dimmed time, date, and battery plus optional burn-in shift

Vesper is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New** *(optioneel, 151 / 4000 tekens)*
```text
Initial beta release of Vesper for Garmin fenix 8 AMOLED (454x454) with 6 gauge arcs, 3 ring widgets, 4 color themes, glow effects, and always-on mode.
```

---

## Optioneel: tweede taal — Nederlands
Klik bij *Title and Description* op **Select a Language** → **Dutch** → **Add** als je ook een Nederlandse listing wilt aanbieden.

**Title** *(6 / 50 tekens)*
```text
Vesper
```

**Description** *(647 / 4000 tekens — geen HTML, geen emoji's)*
```text
Vesper is een aanpasbare ring-wijzerplaat voor de Garmin fenix 8 AMOLED (454x454).

Zes afgeronde bogen en drie ronde widgets met pictogram, waarde en label tonen je belangrijkste gegevens rond een overzichtelijke tijdweergave, met optionele neongloed voor donkere AMOLED-schermen. Kies uit vier kleurthema's (Neon, Sunset, Arctic, Mono) of stel elke boog en widget afzonderlijk in. Inclusief instelbare secondenmarkering, oplaad- en telefoonstatusbadge, batterijwaarschuwing bij 20% en gedimde always-on modus met burn-in shift.

Vesper werkt volledig offline; er worden geen gegevens verzonden en alle instellingen blijven lokaal op het horloge.
```

**What's New** *(optioneel, 66 / 4000 tekens)*
```text
Eerste betaversie van Vesper voor Garmin fenix 8 AMOLED (454x454).
```

---

## Category
- **Category:** `Utility` *(Garmin-indeling voor datarijke wijzerplaten — past bij 6 bogen + 3 widgets. Alternatief: `Stylish`.)*
- **Subcategory:** *(leeg laten / uitgeschakeld)*

---

## Privacy, ANT+ & regio
- **Privacy Policy** (*"Does your app collect user data?"*): **`No`**
  *(Vesper is volledig offline, heeft geen netwerktoegang en exporteert geen gegevens; instellingen blijven op het horloge.)*
- **ANT+ Profiles** (*"Does your app decode/encode any ANT+ profiles?"*): **`No`**
- **Regional Limits** (*"Does your app have regional limits?"*): **`No`**

---

## Afbeeldingen (in `docs/assets/`)
Alle afbeeldingen zijn direct gerenderd uit de echte Vesper-wijzerplaat (`docs/preview.html`, gebaseerd op `source/FaceView.mc`).

| Veld | Bestand | Afmetingen | Grootte | Limiet | Opmerking |
| --- | --- | --- | --- | --- | --- |
| **Hero Image** *(optioneel)* | `docs/assets/vesper-hero-1440x720.png` | 1440×720 px | 730,2 KB | ≤ 2048 KB | Donkere gradient-achtergrond (niet puur zwart), Vesper-render + titel/tagline |
| **Cover Image (Web/Mobile)** | `docs/assets/vesper-cover-500x500.png` | 500×500 px | 83,7 KB | < 300 KB | Effen achtergrond `#101826`, 23 px padding, geen tekst, geen transparantie |
| **Screen Image 1** | `docs/assets/vesper-screen-01.png` | 454×454 px | 69,4 KB | < 150 KB | Standaard/Custom thema met glow, pulse-dot & telefoonbadge |
| **Screen Image 2** | `docs/assets/vesper-screen-02.png` | 454×454 px | 65,5 KB | < 150 KB | Kleurthema: Neon |
| **Screen Image 3** | `docs/assets/vesper-screen-03.png` | 454×454 px | 9,3 KB | < 150 KB | Always-on modus (gedimd, burn-in shift) |

- **Add Icons for App Store on Device (Optional):** **`No`**
- **Preview Video (Optional):** *(leeg laten — alleen YouTube/Vimeo)*

> **Tip voor later (publieke release):** de meegeleverde screenshots zijn browser/canvas-renders van `docs/preview.html`. Overweeg ze bij een publieke release te vervangen door echte captures uit de Connect IQ simulator (**File > Save Screen Capture**).

---

## Additional Information
- **Email Address:** `<vul-een-niet-persoonlijk-emailadres-in@voorbeeld.nl>`
  *(Let op: dit e-mailadres wordt **publiek** op de Connect IQ Store-pagina getoond. Gebruik bij voorkeur een speciaal alias of publiek contactadres in plaats van je privéadres.)*
- **Source Code URL (Optional):** `https://github.com/Tufein/NeonPulse` *(34 / 500 tekens)*
- **Review Notification** (*"Do you want to get notified about new reviews for your app via email?"*): **`Yes`**
- **App Migration** (*"Allow the app store to add support for newly compatible devices?"*): **`No`**

---

## Monetization & Companion App
- **Monetization** (*"Do you plan on earning money from your Connect IQ app?"*): **`No`**
- **iOS Companion App URL (Optional):** *(leeg laten)*
- **Android Companion App URL (Optional):** *(leeg laten)*

Daarna: klik **Submit**.

---

## Vaste antwoorden voor de 3 nieuwe faces (Solstice, Meridian, Atlas)
Gebruik voor alle vier de faces exact dezelfde vaste velden in het formulier:
- **Version:** `1` (Beta App aangevinkt in Step 1)
- **App Type:** `Watch Face` (`fenix847mm`, 454×454 AMOLED)
- **Privacy Policy** (*collect user data?*): **`No`**
- **ANT+ Profiles:** **`No`**
- **Regional Limits:** **`No`**
- **Add Icons for App Store on Device (Optional):** **`No`**
- **Preview Video (Optional):** *(leeg)*
- **Email Address:** `<vul-een-niet-persoonlijk-emailadres-in@voorbeeld.nl>` *(publiek zichtbaar!)*
- **Source Code URL (Optional):** `https://github.com/Tufein/NeonPulse`
- **Review Notification:** **`Yes`**
- **App Migration:** **`No`**
- **Monetization:** **`No`**
- **iOS / Android Companion App URL:** *(leeg)*

---

## 2. Solstice — Minimalist Analog-Digital
- **Bestand:** `bin/Solstice.iq`
- **Manifest AppID:** `3c7fdaea-5e0d-4162-a90b-3b846d3e9500`
- **Category:** `Stylish` *(alternatief: `Simple`)* · **Subcategory:** *(leeg)*

**Title** *(8 / 50 tekens)*
```text
Solstice
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Solstice is a minimalist analog-digital watch face crafted for the Garmin fenix 8 AMOLED (454x454).

A clean dark dial with tapered hour and minute hands pairs with an upper solar daylight arc featuring a glowing sun marker that tracks sunrise to sunset (falling back to 06:00-20:00 when no location is available). Below the hub sits a crisp digital clock and a slim three-stat footer.

Key features:
- 3 palettes (Solar, Ice, Mono) plus selectable accent color override
- Upper daylight progress arc with horizon ticks and sun marker
- Slender analog hands with optional sweeping seconds hand and counterweight
- Centered digital time (watch setting, 12h, or 24h) and formatted date
- Configurable 3-stat footer: battery, steps, heart rate, calories, body battery, floors, or distance (km/mi)
- Dimmed always-on mode with optional burn-in shift (hands + time, or time only)

Solstice is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New** *(optioneel)*
```text
Initial beta release of Solstice for Garmin fenix 8 AMOLED (454x454) with solar daylight arc, analog hands, digital clock, 3 palettes, and always-on mode.
```

**Description (NL, optionele tweede taal)**
```text
Solstice is een minimalistische analoog-digitale wijzerplaat voor de Garmin fenix 8 AMOLED (454x454).

Slanke analoge wijzers rusten op een rustige donkere wijzerplaat met bovenaan een halve zonboog die de daglengte volgt met een lichtende zonstip, en onderaan een heldere digitale tijd plus een smalle voettekst met drie statistieken (standaard batterij, stappen en hartslag). Kies uit drie paletten (Solar, Ice, Mono), een eigen accentkleur en gedimde always-on modus met burn-in shift.

Solstice werkt volledig offline; er worden geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):**
- **Hero Image:** `docs/assets/solstice-hero-1440x720.png` (1440×720, 550,8 KB)
- **Cover Image:** `docs/assets/solstice-cover-500x500.png` (500×500, 44,7 KB, achtergrond `#1A1612`, geen tekst)
- **Screen Image 1:** `docs/assets/solstice-screen-01.png` (454×454, 28,0 KB — Solar palet)
- **Screen Image 2:** `docs/assets/solstice-screen-02.png` (454×454, 28,1 KB — Ice palet)
- **Screen Image 3:** `docs/assets/solstice-screen-03.png` (454×454, 7,2 KB — Always-on)

---

## 3. Meridian — Typographic Digital
- **Bestand:** `bin/Meridian.iq`
- **Manifest AppID:** `34c945a5-8a60-44fc-8d7e-96f6945b3ca3`
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title** *(8 / 50 tekens)*
```text
Meridian
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Meridian is a high-contrast typographic digital watch face built for instant legibility on the Garmin fenix 8 AMOLED (454x454).

Oversized stacked hours and minutes anchor the center of the display, framed by slim vertical edge progress bars for steps, battery, and heart rate, a clean date header above, and three rounded complication chips below.

Key features:
- Bold stacked digital time with optional accent tint on minutes
- Vertical progress bars for steps (left), battery (top right), and heart rate (bottom right)
- 5 high-contrast accent themes (Cyan, Lime, Amber, Coral, Azure) plus pure Monochrome
- 3 configurable bottom chips: calories, body battery, notifications, heart rate, floors, distance (km/mi), temperature, or stress
- Low-battery color cue at 20% or below and selectable date/time formats
- Dimmed always-on mode with optional burn-in shift

Meridian is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New** *(optioneel)*
```text
Initial beta release of Meridian for Garmin fenix 8 AMOLED (454x454) with stacked bold time, vertical edge bars, 3 data chips, monochrome option, and always-on mode.
```

**Description (NL, optionele tweede taal)**
```text
Meridian is een contrastrijke typografische digitale wijzerplaat voor directe leesbaarheid op de Garmin fenix 8 AMOLED (454x454).

De grote gestapelde tijd staat centraal, geflankeerd door smalle verticale voortgangsbalken voor stappen, batterij en hartslag, een strakke datum bovenaan en drie compacte chips onderaan. Kies uit vijf accentkleuren of puur monochroom, stel de onderste chips naar wens in en gebruik de gedimde always-on modus met burn-in shift.

Meridian werkt volledig offline; er worden geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):**
- **Hero Image:** `docs/assets/meridian-hero-1440x720.png` (1440×720, 562,0 KB)
- **Cover Image:** `docs/assets/meridian-cover-500x500.png` (500×500, 36,8 KB, achtergrond `#0F1824`, geen tekst)
- **Screen Image 1:** `docs/assets/meridian-screen-01.png` (454×454, 21,7 KB — Signal Cyan)
- **Screen Image 2:** `docs/assets/meridian-screen-02.png` (454×454, 21,8 KB — Monochrome)
- **Screen Image 3:** `docs/assets/meridian-screen-03.png` (454×454, 9,8 KB — Always-on)

---

## 4. Atlas — Modular Grid
- **Bestand:** `bin/Atlas.iq`
- **Manifest AppID:** `9d5379bb-b059-45fd-b12c-f2eb97d0aed4`
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Atlas
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Atlas is a precision modular grid watch face for the Garmin fenix 8 AMOLED (454x454), designed without arcs or circular widgets.

Crisp horizontal and vertical hairline dividers frame four large-number corner cells around a bold central digital time band with optional seconds and AM/PM indicator. Every progress meter uses a clean flat bar for an instrument-inspired look.

Key features:
- Clean rectilinear 2x2 modular grid with zero arcs or circles
- 3 color schemes (Tactical, Amber, Slate) and 3 dark background tones
- 4 configurable corner cells: date, battery, steps, heart rate, calories, body battery, floors, distance (km/mi), temperature, notifications, or stress
- Toggleable flat meter bars, seconds readout, and charging / phone-disconnected status tag
- Low-battery red alert at 20% or below
- Dimmed always-on mode with optional grid lines, battery line, and burn-in shift

Atlas is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New** *(optioneel)*
```text
Initial beta release of Atlas for Garmin fenix 8 AMOLED (454x454) with modular 2x2 grid, flat meter bars, 3 color schemes, and always-on mode.
```

**Description (NL, optionele tweede taal)**
```text
Atlas is een strakke modulaire raster-wijzerplaat zonder bogen of cirkels voor de Garmin fenix 8 AMOLED (454x454).

Fijne horizontale en verticale scheidingslijnen verdelen vier hoekvakken met grote cijfers rondom een centrale digitale tijdbalk, aangevuld met vlakke voortgangsbalkjes. Kies uit drie kleurschema's (Tactical, Amber, Slate), stel alle vier de vakken zelf in en gebruik de gedimde always-on modus met burn-in shift.

Atlas werkt volledig offline; er worden geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):**
- **Hero Image:** `docs/assets/atlas-hero-1440x720.png` (1440×720, 543,2 KB)
- **Cover Image:** `docs/assets/atlas-cover-500x500.png` (500×500, 37,7 KB, achtergrond `#101B18`, geen tekst)
- **Screen Image 1:** `docs/assets/atlas-screen-01.png` (454×454, 22,2 KB — Tactical)
- **Screen Image 2:** `docs/assets/atlas-screen-02.png` (454×454, 21,6 KB — Amber)
- **Screen Image 3:** `docs/assets/atlas-screen-03.png` (454×454, 9,3 KB — Always-on)

---

# Vesper Collection — 12 nieuwe watchfaces (items 5 t/m 16)

Gebruik voor elke face hieronder exact dezelfde vaste antwoorden uit de sectie hierboven:
- **Version:** `1` (Beta App aangevinkt in Step 1) · **App Type:** `Watch Face` (`fenix847mm`, 454×454 AMOLED)
- **Privacy Policy:** **`No`** · **ANT+ Profiles:** **`No`** · **Regional Limits:** **`No`**
- **Add Icons for App Store on Device:** **`No`** · **Preview Video / iOS / Android Companion URL:** *(leeg)*
- **Email Address:** `<vul-een-niet-persoonlijk-emailadres-in@voorbeeld.nl>` *(publiek zichtbaar)*
- **Source Code URL:** `https://github.com/Tufein/NeonPulse`
- **Review Notification:** **`Yes`** · **App Migration:** **`No`** · **Monetization:** **`No`**

---

## 5. Aurora — Minimal Glow Rings
- **Bestand:** `bin/Aurora.iq` (`upload/Aurora.iq`)
- **Manifest AppID:** `ed2af5d5-3456-4807-8eef-fb8d03e7e93e`
- **Category:** `Stylish` *(alternatief: `Simple`)* · **Subcategory:** *(leeg)*

**Title** *(6 / 50 tekens)*
```text
Aurora
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Aurora is a minimalist digital watch face from the Vesper Collection, crafted for the Garmin fenix 8 AMOLED (454x454).

Soft layered glowing halo arcs wrap a crisp condensed clock, a rounded date pill, an orbiting seconds glow bead, and a single configurable readout nestled beneath the time.

Key features:
- 4 dark AMOLED palettes (Aurora Teal, Violet Dusk, Rose Polar, Ice Blue)
- Concentric glow arcs for your chosen primary metric and battery
- Smooth orbiting seconds bead in high-power mode
- Configurable time/date format and bottom metric (heart rate, steps, battery, calories, active minutes, body battery, floors, distance, temperature, notifications, stress, altitude)
- Dimmed always-on mode with optional burn-in shift

Aurora is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Aurora (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with layered glow rings, seconds bead, 4 themes, and always-on mode.
```

**Description (NL, optioneel)**
```text
Aurora is een minimalistische digitale wijzerplaat uit de Vesper Collection met zachte glow-ringen, een rondgaande secondenstip, een rustige datumpil en 1 instelbaar dataveld. Keuze uit 4 donkere AMOLED-thema's en gedimde always-on modus met burn-in shift. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `aurora-hero-1440x720.png` (1440×720, 642,5 KB) · `aurora-cover-500x500.png` (500×500, 73,6 KB, `#0D1622`, geen tekst) · `aurora-screen-01.png` (454×454, 58,7 KB — Aurora Teal) · `aurora-screen-02.png` (454×454, 60,3 KB — Violet Dusk) · `aurora-screen-03.png` (454×454, 18,6 KB — Always-on)

---

## 6. Helio — Hybrid Solar Daylight
- **Bestand:** `bin/Helio.iq` (`upload/Helio.iq`)
- **Manifest AppID:** `dcb95000-8491-4b45-b4bb-038401535ae8`
- **Category:** `Nature` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Helio
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Helio is a hybrid analog-digital watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A glowing daylight arc tracks sunrise to sunset with a pulsing sun marker (falling back to 06:00-20:00 when no location is cached), framing a temperature pill, slender sweeping analog hands, a rounded digital clock, and two customizable stats.

Key features:
- 4 warm and cool themes (Solar Gold, Dawn Coral, Zenith Cyan, Dusk Amber)
- Real sunrise and sunset horizon times with current temperature badge
- Tapered analog hands with smooth sweeping seconds hand (awake only)
- Centered digital time pill and 2 configurable bottom data fields
- Dimmed always-on mode (hands + time + arc, or time only) with burn-in shift

Helio is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Helio (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with solar daylight arc, weather pill, sweeping hands, and 4 themes.
```

**Description (NL, optioneel)**
```text
Helio is een hybride analoog-digitale wijzerplaat rond een levende daglichtboog met zonsopkomst/ondergang, temperatuurbadge, slanke wijzers en 2 vrije datavelden. Keuze uit 4 thema's en gedimde always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `helio-hero-1440x720.png` (1440×720, 562,8 KB) · `helio-cover-500x500.png` (500×500, 41,4 KB, `#1A140F`, geen tekst) · `helio-screen-01.png` (454×454, 26,8 KB — Solar Gold) · `helio-screen-02.png` (454×454, 26,8 KB — Zenith Cyan) · `helio-screen-03.png` (454×454, 13,5 KB — Always-on)

---

## 7. Eclipse — Ultra-High-Contrast Big Time
- **Bestand:** `bin/Eclipse.iq` (`upload/Eclipse.iq`)
- **Manifest AppID:** `aaf72787-d3e8-4aa3-90d7-223390a7695a`
- **Category:** `Simple` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(7 / 50 tekens)*
```text
Eclipse
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Eclipse is an ultra-high-contrast big-time digital watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A serene luminous crescent rim arches above oversized condensed digits for instant glance legibility in bright sun or dark rooms, with a pulsing seconds dot and one clean data field below.

Key features:
- 4 crisp themes (Corona White, Amber Rim, Ice Rim, Mint Rim)
- Toggleable crescent corona glow and seconds pulse dot
- Watch setting, 12-hour, or 24-hour format and 3 date styles
- One configurable bottom metric (battery by default) with low-battery alert
- Minimal dimmed always-on mode with optional burn-in shift

Eclipse is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Eclipse (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with high-contrast big time, crescent corona glow, and always-on mode.
```

**Description (NL, optioneel)**
```text
Eclipse is een extreem contrastrijke big-time wijzerplaat met een lichtende sikkelrand, direct leesbare grote cijfers, een subtiele secondenpuls en 1 instelbaar veld onderaan. Ideaal voor directe leesbaarheid. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `eclipse-hero-1440x720.png` (1440×720, 594,7 KB) · `eclipse-cover-500x500.png` (500×500, 48,6 KB, `#12151C`, geen tekst) · `eclipse-screen-01.png` (454×454, 33,9 KB — Corona White) · `eclipse-screen-02.png` (454×454, 33,8 KB — Amber Rim) · `eclipse-screen-03.png` (454×454, 12,7 KB — Always-on)

---

## 8. Pulse — Health & Fitness Rings
- **Bestand:** `bin/Pulse.iq` (`upload/Pulse.iq`)
- **Manifest AppID:** `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d`
- **Category:** `Utility` · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Pulse
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Pulse is a health and fitness dashboard watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

Four color-coded concentric arcs sweep up the left edge to track daily steps, active minutes, calories, and Body Battery alongside a crisp right-hand time block, an animated ECG heart rate card with zone indicator, and a clean legend.

Key features:
- 4 vibrant palettes (Vital Mint, Cardio Coral, Electric Cyan, Warm Volt)
- Smooth ease-out ring animations on wake (stopped completely in always-on mode)
- Live heart rate card with animated ECG waveform sweep and HR zone readout
- Configurable step goal override, calorie goal, and max heart rate
- Dimmed always-on mode (time + HR, or time only) with burn-in shift

Pulse is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Pulse (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with 4 activity rings, ECG heart rate card, HR zones, and always-on mode.
```

**Description (NL, optioneel)**
```text
Pulse is een gezondheids- en fitnessdashboard met 4 gekleurde ringen (stappen, actieve minuten, calorieen, Body Battery), een geanimeerde ECG-hartslagkaart met HR-zone en instelbare doelen. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `pulse-hero-1440x720.png` (1440×720, 600,6 KB) · `pulse-cover-500x500.png` (500×500, 56,8 KB, `#0D1620`, geen tekst) · `pulse-screen-01.png` (454×454, 42,9 KB — Vital Mint) · `pulse-screen-02.png` (454×454, 42,3 KB — Cardio Coral) · `pulse-screen-03.png` (454×454, 8,9 KB — Always-on)

---

## 9. Tempo — Sport & Running Blocks
- **Bestand:** `bin/Tempo.iq` (`upload/Tempo.iq`)
- **Manifest AppID:** `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7`
- **Category:** `Utility` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Tempo
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Tempo is a sport and running watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A 5-segment heart rate zone bar crowns bold block numerals paired with a boxed seconds badge, a smooth horizontal seconds rail, and four rounded workout metric tiles with flat progress bars.

Key features:
- 4 high-energy themes (Volt Lime, Track Orange, Sprint Cyan, Racer Red)
- 5-zone HR bar highlighting your active zone with gentle pulse
- Smooth horizontal seconds progress rail (awake only)
- 2x2 rounded tiles featuring HR, calories vs goal, and 2 configurable metrics
- Dimmed always-on mode (time + HR + battery, or time only) with burn-in shift

Tempo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Tempo (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with 5-zone HR bar, seconds rail, 2x2 workout tiles, and always-on mode.
```

**Description (NL, optioneel)**
```text
Tempo is een sport- en hardloopwijzerplaat met een 5-zone hartslagbalk, grote bloktijd met secondenbadge, een vloeiende secondenbalk en 2x2 afgeronde metrische tegels met voortgangsbalkjes. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tempo-hero-1440x720.png` (1440×720, 565,7 KB) · `tempo-cover-500x500.png` (500×500, 33,6 KB, `#10171B`, geen tekst) · `tempo-screen-01.png` (454×454, 19,0 KB — Volt Lime) · `tempo-screen-02.png` (454×454, 19,0 KB — Track Orange) · `tempo-screen-03.png` (454×454, 10,3 KB — Always-on)

---

## 10. Chrono — Classic 3-Subdial Chronograph
- **Bestand:** `bin/Chrono.iq` (`upload/Chrono.iq`)
- **Manifest AppID:** `b187fed2-6967-4373-94ae-eaf9bac4f5fe`
- **Category:** `Analog` · **Subcategory:** *(leeg)*

**Title** *(6 / 50 tekens)*
```text
Chrono
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Chrono is a classic three-subdial analog chronograph watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

Tapered luminous hands and a silky sweeping central chronograph seconds hand glide over an outer chapter ring, crisp baton hour markers, a 12 o'clock date window, and three recessed subdials.

Key features:
- 4 heritage palettes (Heritage Gold, Steel Blue, Racing Red, Emerald)
- Configurable left subdial (small seconds, heart rate, battery, or steps)
- Fixed right 24-hour subdial and configurable bottom subdial (day of week, Body Battery, or step goal)
- Toggleable outer tachymeter bezel ticks and date window
- Minimal dimmed analog always-on mode with optional burn-in shift

Chrono is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Chrono (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with 3 recessed subdials, 24h dial, sweeping seconds, and always-on mode.
```

**Description (NL, optioneel)**
```text
Chrono is een klassieke analoge chronograaf met 3 verzonken subdials (seconde/HR/batterij/stappen, 24u en weekdag/Body Battery/stappen), strakke indexen en een vloeiende centrale secondewijzer. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `chrono-hero-1440x720.png` (1440×720, 642,5 KB) · `chrono-cover-500x500.png` (500×500, 63,7 KB, `#13171F`, geen tekst) · `chrono-screen-01.png` (454×454, 49,7 KB — Heritage Gold) · `chrono-screen-02.png` (454×454, 49,6 KB — Steel Blue) · `chrono-screen-03.png` (454×454, 7,6 KB — Always-on)

---

## 11. Duo — World Time & Dual Timezone
- **Bestand:** `bin/Duo.iq` (`upload/Duo.iq`)
- **Manifest AppID:** `481ee766-770c-4d4a-80b2-6380e9679e16`
- **Category:** `Around the world` *(alternatief: `Utility`)* · **Subcategory:** *(leeg)*

**Title** *(3 / 50 tekens)*
```text
Duo
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Duo is a world-time and dual-timezone watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A 24-hour day-and-night bezel frames your primary local clock with twin glowing markers for local and away hours, paired with a crisp secondary timezone pill supporting UTC-12 through UTC+12 (including UTC+5:30).

Key features:
- 4 travel palettes (Meridian Cyan, Amber GMT, Violet Jet, Sage)
- Configurable second timezone offset (UTC-12 to UTC+12) and city label (UTC, NYC, LON, AMS, DXB, TYO, SYD, SFO, SIN, HKG, DEL, HOME)
- 24-hour bezel with bright daylight arc and local/away hour dots
- Smooth orbiting seconds dot on the inner track (awake only)
- Dimmed always-on mode (local + dual time, or local only) with burn-in shift

Duo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Duo (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with 24h day/night bezel, dual timezone offsets, city labels, and always-on mode.
```

**Description (NL, optioneel)**
```text
Duo is een wereldtijd-wijzerplaat met een 24-uurs dag/nacht-rand, dubbele uurmarkeringen, hoofdtijd en instelbare tweede tijdzone (UTC-12 t/m UTC+12 incl. UTC+5:30) plus stadcode. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `duo-hero-1440x720.png` (1440×720, 610,9 KB) · `duo-cover-500x500.png` (500×500, 49,6 KB, `#0E1626`, geen tekst) · `duo-screen-01.png` (454×454, 35,6 KB — Meridian Cyan) · `duo-screen-02.png` (454×454, 36,3 KB — Amber GMT / TYO) · `duo-screen-03.png` (454×454, 9,5 KB — Always-on)

---

## 12. Lumen — Oversized Readability
- **Bestand:** `bin/Lumen.iq` (`upload/Lumen.iq`)
- **Manifest AppID:** `8c9d47e6-d8bf-4ec6-adcf-d9f7a1341913`
- **Category:** `Simple` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Lumen
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Lumen is a maximum-legibility stacked digital watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

Oversized hours and minutes fill the dark dial cleanly for effortless outdoor and low-light reading, framed by a glowing perimeter battery ring, clear date header, and a rounded status pill at the bottom.

Key features:
- 4 high-contrast tones (Warm Ivory, Crisp Mint, Sky Glow, Soft Amber)
- Extra-large stacked condensed numerals with generous contrast
- Toggleable perimeter battery progress ring and travelling seconds dot
- Configurable top and bottom status fields (battery and heart rate by default)
- High-contrast dimmed always-on mode with burn-in shift

Lumen is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Lumen (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with giant stacked numerals, battery ring, and always-on mode.
```

**Description (NL, optioneel)**
```text
Lumen biedt maximale leesbaarheid met extra grote gestapelde cijfers, een zachte batterijring rondom, heldere datum en twee eenvoudige statusvelden. Ideaal buiten en bij weinig licht. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `lumen-hero-1440x720.png` (1440×720, 631,9 KB) · `lumen-cover-500x500.png` (500×500, 56,7 KB, `#14181F`, geen tekst) · `lumen-screen-01.png` (454×454, 42,1 KB — Warm Ivory) · `lumen-screen-02.png` (454×454, 41,7 KB — Crisp Mint) · `lumen-screen-03.png` (454×454, 9,6 KB — Always-on)

---

## 13. Vantage — Field Aviator Compass
- **Bestand:** `bin/Vantage.iq` (`upload/Vantage.iq`)
- **Manifest AppID:** `7c21bca9-0b29-490a-a0f3-660f093022ca`
- **Category:** `Utility` *(alternatief: `Nature`)* · **Subcategory:** *(leeg)*

**Title** *(7 / 50 tekens)*
```text
Vantage
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Vantage is a field and aviator outdoor watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A 360-degree compass rose bezel with cardinal markers and a North beacon triangle frames crisp digital time, heading readout (when active), a slim battery bar, and two symmetric data compartments below.

Key features:
- 4 instrument palettes (Tactical Sage, Aviator Amber, Polar Cyan, Night Red)
- Toggleable compass degree ring with N/E/S/W markers and 10-degree ticks
- Live heading pip when sensor heading is available, or subtle radar sweep while awake
- 2 configurable framed data compartments (altitude and temperature by default)
- Dimmed always-on mode with optional burn-in shift

Vantage is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Vantage (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with compass rose bezel, heading pip, 2 data bays, and always-on mode.
```

**Description (NL, optioneel)**
```text
Vantage is een field/aviator-wijzerplaat met een 360-graden kompasroos, N-baken, koersmarkering, batterijbalk en 2 gekaderde datacompartimenten (standaard hoogte en temperatuur). Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `vantage-hero-1440x720.png` (1440×720, 580,2 KB) · `vantage-cover-500x500.png` (500×500, 42,1 KB, `#101A17`, geen tekst) · `vantage-screen-01.png` (454×454, 27,0 KB — Tactical Sage) · `vantage-screen-02.png` (454×454, 26,9 KB — Aviator Amber) · `vantage-screen-03.png` (454×454, 19,6 KB — Always-on)

---

## 14. Tide — Weather & Elevation Wave
- **Bestand:** `bin/Tide.iq` (`upload/Tide.iq`)
- **Manifest AppID:** `ad58bdb7-645b-4f9d-85db-ea0929519f74`
- **Category:** `Marine` *(alternatief: `Nature`)* · **Subcategory:** *(leeg)*

**Title** *(4 / 50 tekens)*
```text
Tide
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Tide is an outdoor and weather watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A wide layered wave curve anchors the dial, visualizing hourly temperature forecast or recent elevation history (gracefully falling back to a smooth daylight wave when sensor data is unavailable), paired with a temperature pill, sunrise/sunset strip, and two clean stats.

Key features:
- 4 coastal palettes (Ocean Teal, Deep Azure, Surf Amber, Foam Mint)
- Selectable wave data source: hourly temperature trend or elevation profile
- Smooth animated wave shimmer and glowing current-time crest dot (awake only)
- Top temperature pill, sunrise/sunset times, and 2 configurable bottom fields
- Dimmed always-on mode (time + temp, or time only) with burn-in shift

Tide is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Tide (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with live temperature/elevation wave curve, sun times, and always-on mode.
```

**Description (NL, optioneel)**
```text
Tide is een outdoor- en weerwijzerplaat met een gelaagde golflijn voor temperatuur- of hoogteverloop, temperatuurbadge, zonsopgang/ondergang en 2 vrije datavelden. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tide-hero-1440x720.png` (1440×720, 583,2 KB) · `tide-cover-500x500.png` (500×500, 48,6 KB, `#0D1922`, geen tekst) · `tide-screen-01.png` (454×454, 34,1 KB — Ocean Teal) · `tide-screen-02.png` (454×454, 33,8 KB — Surf Amber) · `tide-screen-03.png` (454×454, 7,9 KB — Always-on)

---

## 15. Luna — Evening Astronomy & Moon Phase
- **Bestand:** `bin/Luna.iq` (`upload/Luna.iq`)
- **Manifest AppID:** `eec914a9-bcbb-49a7-99fe-0a1a59263081`
- **Category:** `Nature` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(4 / 50 tekens)*
```text
Luna
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Luna is an evening and astronomy watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

An astronomically calculated moon phase disc glows gently beneath an orbital seconds track and subtle twinkling stars, paired with phase name, illumination percentage, day of the year, and two calm evening stats.

Key features:
- 4 calm night palettes (Lunar Silver, Indigo Glow, Warm Moon, Aurora Rose)
- Accurate synodic moon phase disc rendered for every waxing and waning day
- Phase label, illumination %, date, and day-of-year readout (DAY NNN)
- Toggleable twinkling starfield and 2 configurable bottom fields (Body Battery and HR by default)
- Sleep-friendly dimmed always-on mode with burn-in shift

Luna is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Luna (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with calculated moon phase disc, starfield, day of year, and always-on mode.
```

**Description (NL, optioneel)**
```text
Luna is een rustige astronomie-wijzerplaat met een berekende maanfase-schijf, verlichtingspercentage, sterrenveld, dag van het jaar en 2 slaapvriendelijke velden onderaan. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `luna-hero-1440x720.png` (1440×720, 543,7 KB) · `luna-cover-500x500.png` (500×500, 44,3 KB, `#121226`, geen tekst) · `luna-screen-01.png` (454×454, 29,4 KB — Lunar Silver) · `luna-screen-02.png` (454×454, 29,7 KB — Indigo Glow) · `luna-screen-03.png` (454×454, 9,2 KB — Always-on)

---

## 16. Ember — Retro-Neon Synthwave
- **Bestand:** `bin/Ember.iq` (`upload/Ember.iq`)
- **Manifest AppID:** `ea929444-3225-4132-9f9a-d86c25d3d6b1`
- **Category:** `Retro` *(alternatief: `Geek`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Ember
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Ember is a retro-neon synthwave watch face from the Vesper Collection for the Garmin fenix 8 AMOLED (454x454).

A horizontal-striped glowing horizon sun floats over a scrolling perspective neon grid floor, framed by optional CRT scanlines, crisp chromatic-offset time, a pulsing horizon line, and two clean telemetry pills.

Key features:
- 4 outrun palettes (Synth Magenta, Outrun Cyan, Sunset Orange, Laser Violet)
- Smooth scrolling perspective neon floor grid and rhythmic second pulse line (awake only)
- Toggleable CRT scanline overlay for authentic retro character
- 2 configurable lower telemetry pills (steps and battery by default)
- Minimal dimmed always-on mode with burn-in shift

Ember is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Initial beta release of Ember (Vesper Collection) for Garmin fenix 8 AMOLED (454x454) with sliced horizon sun, scrolling neon grid, CRT scanlines, and always-on mode.
```

**Description (NL, optioneel)**
```text
Ember is een retro-neon synthwave-wijzerplaat met een gestreepte horizonzon, scrollend perspectiefraster, optionele CRT-scanlines, secondenpuls en 2 strakke telemetriepillen. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `ember-hero-1440x720.png` (1440×720, 632,5 KB) · `ember-cover-500x500.png` (500×500, 61,2 KB, `#191026`, geen tekst) · `ember-screen-01.png` (454×454, 46,6 KB — Synth Magenta) · `ember-screen-02.png` (454×454, 44,7 KB — Sunset Orange) · `ember-screen-03.png` (454×454, 7,2 KB — Always-on)
