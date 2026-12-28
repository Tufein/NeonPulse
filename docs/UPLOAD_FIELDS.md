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
