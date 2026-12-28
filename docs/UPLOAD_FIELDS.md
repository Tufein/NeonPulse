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

## 5. Aurora — Organic Living Borealis
- **Bestand:** `bin/Aurora.iq` (`upload/Aurora.iq`)
- **Manifest AppID:** `ed2af5d5-3456-4807-8eef-fb8d03e7e93e`
- **Category:** `Nature` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(6 / 50 tekens)*
```text
Aurora
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Aurora is an organic living northern lights watch face for the Garmin fenix 8 AMOLED (454x454).

Four layered borealis curtains undulate continuously across a deep Arctic twilight sky above a calm fjord mountain silhouette, paired with asymmetric wide dual-weight typography, drifting polar shimmer particles, and a sleek horizontal progress bar with zero circular rings.

Key features:
- 4 atmospheric borealis palettes (Boreal Emerald, Polar Violet, Arctic Rose, Solar Ice)
- Smooth multi-layer undulating northern lights ribbons, luminous vertical shimmer rays, and drifting polar dust (awake only)
- Asymmetric wide Roboto typography with pulsing colon, date, battery, and configurable secondary readout
- Sleek horizontal horizon goal bar supporting steps, battery, calories, active minutes, body battery, floors, or distance
- Pure-black dimmed always-on mode with optional burn-in shift

Aurora is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Aurora for Garmin fenix 8 AMOLED (454x454): organic multi-layer flowing northern lights curtains, Arctic fjord silhouette, asymmetric wide typography, and horizontal progress bar.
```

**Description (NL, optioneel)**
```text
Aurora is een organische noorderlicht-wijzerplaat zonder ringen: vier vloeiend golvende poollichtgordijnen boven een Arctische fjord, met asymmetrische typografie, optioneel zwevend poolstof en een strakke horizontale voortgangsbalk. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `aurora-hero-1440x720.png` (1440×720, 605,8 KB) · `aurora-cover-500x500.png` (500×500, 42,8 KB, `#0B1F29`, geen tekst) · `aurora-screen-01.png` (454×454, 27,1 KB — Boreal Emerald) · `aurora-screen-02.png` (454×454, 27,3 KB — Polar Violet) · `aurora-screen-03.png` (454×454, 7,6 KB — Always-on)

---

## 6. Helio — Warm Ceramic Solar Hybrid
- **Bestand:** `bin/Helio.iq` (`upload/Helio.iq`)
- **Manifest AppID:** `dcb95000-8491-4b45-b4bb-038401535ae8`
- **Category:** `Nature` *(alternatief: `Analog`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Helio
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Helio is a warm sunlit ceramic-dial horizon hybrid watch face for the Garmin fenix 8 AMOLED (454x454).

An upper sunlit sky hemisphere tracks live daylight from sunrise to sunset with a rotating 12-ray geometric sun orb, resting over a matte lower stone deck with sunrise/sunset times, a recessed digital time aperture, two flanking data fields, faceted two-tone Dauphine analog hands, and a sweeping seconds needle.

Key features:
- 4 ceramic and warm stone palettes including light dials (Tuscan Ivory, Desert Clay, Golden Dusk, Nordic Sand)
- Live daylight sun orb with continuously rotating rays and sunrise/sunset horizon times (06:00-20:00 fallback offline)
- Faceted 3D-shaded Dauphine hands with smooth sweeping seconds needle (awake only)
- Upper weather temperature, date, recessed digital clock, and 2 configurable lower fields
- Automatic OLED-safe pure-black always-on mode with dimmed hands and burn-in shift

Helio is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Helio for Garmin fenix 8 AMOLED (454x454): warm ceramic ivory horizon split, rotating 12-ray sun orb, faceted Dauphine analog hands, and OLED-safe always-on mode.
```

**Description (NL, optioneel)**
```text
Helio is een warme keramische horizon-hybride (o.a. Tuscan Ivory en Nordic Sand) met een ronddraaiende zon langs het daglichtpad, strakke tweekleurige Dauphine-wijzers, een verzonken digitaal tijdvenster en een puur zwarte OLED-veilige always-on modus. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `helio-hero-1440x720.png` (1440×720, 674,8 KB) · `helio-cover-500x500.png` (500×500, 43,5 KB, `#D8C9B0`, geen tekst) · `helio-screen-01.png` (454×454, 26,7 KB — Tuscan Ivory) · `helio-screen-02.png` (454×454, 27,3 KB — Desert Clay) · `helio-screen-03.png` (454×454, 8,4 KB — Always-on)

---

## 7. Eclipse — Swiss Duotone Editorial
- **Bestand:** `bin/Eclipse.iq` (`upload/Eclipse.iq`)
- **Manifest AppID:** `aaf72787-d3e8-4aa3-90d7-223390a7695a`
- **Category:** `Simple` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(7 / 50 tekens)*
```text
Eclipse
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Eclipse is a Swiss graphic editorial watch face for the Garmin fenix 8 AMOLED (454x454) built around stark 50/50 duotone contrast with zero neon glow and zero rings.

Colossal inverted hours and minutes sit above and below a sharp horizontal split line, while a razor-crisp eclipsing crescent slider glides smoothly across the equator every 60 seconds alongside live numeric seconds and a single quiet corner metric.

Key features:
- 4 bold Swiss graphic palettes (Swiss Mono, Vermilion Ink, Cobalt Print, Acid Noir)
- High-contrast 50/50 split field with giant 124px inverted Roboto Medium numerals
- Smooth kinetic gliding eclipse crescent slider across the horizon (awake only)
- Configurable 12h/24h time, date header, and single bottom telemetry field
- Pure-black dimmed stacked always-on mode with optional burn-in shift

Eclipse is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Eclipse for Garmin fenix 8 AMOLED (454x454): stark 50/50 Swiss duotone editorial split, giant inverted typography, kinetic gliding eclipse slider, and zero glow.
```

**Description (NL, optioneel)**
```text
Eclipse is een Zwitsers grafisch duotoon-ontwerp met een scherpe 50/50-splitsing, gigantische geinverteerde cijfers, een strak glijdende eclips-indicator langs de horizon en nul neongloed. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `eclipse-hero-1440x720.png` (1440×720, 523,5 KB) · `eclipse-cover-500x500.png` (500×500, 32,7 KB, `#D4D3CE`, geen tekst) · `eclipse-screen-01.png` (454×454, 16,4 KB — Swiss Mono) · `eclipse-screen-02.png` (454×454, 16,0 KB — Vermilion Ink) · `eclipse-screen-03.png` (454×454, 8,8 KB — Always-on)

---

## 8. Pulse — Clinical Biometric Telemetry Monitor
- **Bestand:** `bin/Pulse.iq` (`upload/Pulse.iq`)
- **Manifest AppID:** `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d`
- **Category:** `Utility` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Pulse
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Pulse is a clinical biometric oscilloscope health monitor watch face for the Garmin fenix 8 AMOLED (454x454) designed without circular rings.

Set over a subtle etched coordinate grid, a full-width cardiac monitor frame drives a real-time sweeping phosphor ECG trace with trailing fade, erase gap, and large heart-rate/zone readout, supported by three vertical segmented equalizer bar meters for steps, Body Battery, and calories.

Key features:
- 4 clinical telemetry palettes (Biometric Green, Cardiac Coral, Clinical Cyan, Amber Lab)
- Full-width live phosphor ECG oscilloscope sweep scaled subtly to your heart rate (awake only)
- Real-time BPM and HR Zone readout (Z1-Z5 based on configurable Max HR)
- 3 vertical 7-segment bar columns for steps, Body Battery, and calories with wake-up ease animation
- Compact battery micro-bar and dimmed always-on mode with time and heart rate

Pulse is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Pulse for Garmin fenix 8 AMOLED (454x454): clinical oscilloscope grid, full-width sweeping phosphor ECG beam with erase gap, and 3 vertical segmented equalizer meters.
```

**Description (NL, optioneel)**
```text
Pulse is een klinische biometrische gezondheidsmonitor zonder ringen: met een fijn oscilloscoopraster, een breed bewegend ECG-signaal met live hartslag/zone en drie verticale blokjesmeters voor stappen, Body Battery en calorieen. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `pulse-hero-1440x720.png` (1440×720, 561,9 KB) · `pulse-cover-500x500.png` (500×500, 36,5 KB, `#111E18`, geen tekst) · `pulse-screen-01.png` (454×454, 21,4 KB — Biometric Green) · `pulse-screen-02.png` (454×454, 21,4 KB — Cardiac Coral) · `pulse-screen-03.png` (454×454, 8,5 KB — Always-on)

---

## 9. Tempo — Motorsport Speed Telemetry
- **Bestand:** `bin/Tempo.iq` (`upload/Tempo.iq`)
- **Manifest AppID:** `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7`
- **Category:** `Utility` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Tempo
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Tempo is an athletic motorsport and running telemetry watch face for the Garmin fenix 8 AMOLED (454x454).

Built with slanted parallelograms, bold forward-leaning italic numerals, a 10-block F1-style RPM heart-rate zone counter, a skewed live seconds badge, a sweeping 12-chevron seconds rev-bar, and an asymmetric diagonal-split telemetry deck for your key training metrics.

Key features:
- 4 high-energy racing palettes (Volt Yellow, Track Orange, Racing Cyan, Scuderia Red)
- 10-block slanted RPM heart-rate zone counter (Z1-Z5 with live pulse on active zone)
- Large forward-leaning italic clock paired with a high-contrast skewed seconds tag
- Sweeping 12-chevron kinetic seconds rev-strip and eased diagonal split telemetry deck (awake only)
- 2 configurable training metrics (distance and active minutes by default), Max HR and calorie goal settings, plus dimmed italic always-on mode

Tempo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Tempo for Garmin fenix 8 AMOLED (454x454): forward-leaning italic speedometer numerals, 10-block F1 RPM HR zone counter, chevron seconds rev-strip, and diagonal split telemetry deck.
```

**Description (NL, optioneel)**
```text
Tempo is een sportieve motorsport- en hardloopwijzerplaat met cursieve snelheidsmetercijfers, een 10-bloks F1 RPM-hartslagbalk, schuine secondenbadge, bewegende chevronbalk en diagonaal gedeelde telemetrievelden. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tempo-hero-1440x720.png` (1440×720, 579,5 KB) · `tempo-cover-500x500.png` (500×500, 39,2 KB, `#1B2027`, geen tekst) · `tempo-screen-01.png` (454×454, 24,4 KB — Volt Yellow) · `tempo-screen-02.png` (454×454, 24,2 KB — Track Orange) · `tempo-screen-03.png` (454×454, 8,4 KB — Always-on)

---

## 10. Chrono — Heritage Dress Chronograph
- **Bestand:** `bin/Chrono.iq` (`upload/Chrono.iq`)
- **Manifest AppID:** `b187fed2-6967-4373-94ae-eaf9bac4f5fe`
- **Category:** `Analog` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(6 / 50 tekens)*
```text
Chrono
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Chrono is a classic mechanical dress chronograph watch face for the Garmin fenix 8 AMOLED (454x454) crafted with authentic horological detail and zero neon glow.

Subtle sunburst dial etching, a crisp outer railway minute track, applied metallic baton indices with a double-baton 12, a framed date aperture, three recessed Tri-Compax subdials, two-tone faceted Dauphine hands, and a silky sweeping central chronograph needle bring timeless watchmaking to your wrist.

Key features:
- 4 classic watchmaking dials (Champagne Enamel with blued-steel hands, British Racing Green, Midnight Rose, and Silver Panda with contrasting black subdials)
- Three recessed Tri-Compax subdials: left (small seconds, HR, battery, or steps), right (24-hour dial), and bottom (day of week, Body Battery, or steps goal)
- High-beat smooth sweeping central chronograph hand with lollipop counterweight (awake only)
- Toggleable railway minute track and framed mechanical date window
- Automatic pure-black OLED-safe always-on mode with dimmed hands and indices

Chrono is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Chrono for Garmin fenix 8 AMOLED (454x454): Champagne Enamel and Silver Panda dials, railway minute track, sunburst etching, recessed Tri-Compax subdials, and two-tone faceted Dauphine hands.
```

**Description (NL, optioneel)**
```text
Chrono is een klassieke mechanische dress-chronograaf zonder neon: keuze uit Champagne Enamel met geblauwd stalen wijzers, Racing Green, Midnight Rose en Silver Panda met zwarte subdials, railway-minutenring en vloeiende centrale secondewijzer. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `chrono-hero-1440x720.png` (1440×720, 749,5 KB) · `chrono-cover-500x500.png` (500×500, 90,3 KB, `#D9CEB8`, geen tekst) · `chrono-screen-01.png` (454×454, 74,2 KB — Champagne Enamel) · `chrono-screen-02.png` (454×454, 76,4 KB — Silver Panda) · `chrono-screen-03.png` (454×454, 7,2 KB — Always-on)

---

## 11. Duo — Solari Split-Flap World Clock
- **Bestand:** `bin/Duo.iq` (`upload/Duo.iq`)
- **Manifest AppID:** `481ee766-770c-4d4a-80b2-6380e9679e16`
- **Category:** `Around the world` *(alternatief: `Utility`)* · **Subcategory:** *(leeg)*

**Title** *(3 / 50 tekens)*
```text
Duo
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Duo is a Solari airport split-flap departure board world clock for the Garmin fenix 8 AMOLED (454x454).

Four hinged mechanical split-flap digit tiles display local time beneath a linear 24-hour day/night world timeline bar with dual markers for HOME and your second city, separated by a perforated boarding-pass progress line from a secondary timezone card and an animated mechanical shutter-flip seconds tile.

Key features:
- 4 travel palettes including a light theme (Terminal Amber, Eurostar Cyan, Aviation Gold, Boarding Paper)
- Linear 24-hour daylight/night ribbon showing both home and destination time at a glance
- 4 hinged mechanical split-flap digit tiles plus animated 220ms mechanical shutter-flip seconds tile (awake only)
- 26 UTC offsets (UTC-12 through UTC+12 including UTC+5:30) and 12 airport/city IATA badges (UTC, NYC, LON, AMS, DXB, TYO, SYD, SFO, SIN, HKG, DEL, HOME) with day/night sun-moon icon
- Configurable lower boarding metric and dimmed always-on mode showing local and world time

Duo is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Duo for Garmin fenix 8 AMOLED (454x454): Solari split-flap digit tiles, linear 24h world daylight bar, perforated boarding-pass tear line, and animated mechanical shutter-flip seconds tile.
```

**Description (NL, optioneel)**
```text
Duo is een Solari split-flap vertrekbord-wereldklok met vier scharnierende klapbordcijfers, een lineaire 24-uurs dag/nachtbalk, een tweede tijdzone met luchthavencode en een mechanisch klappende secondentegel. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `duo-hero-1440x720.png` (1440×720, 593,1 KB) · `duo-cover-500x500.png` (500×500, 32,1 KB, `#1F242C`, geen tekst) · `duo-screen-01.png` (454×454, 16,9 KB — Terminal Amber) · `duo-screen-02.png` (454×454, 17,4 KB — Boarding Paper) · `duo-screen-03.png` (454×454, 7,1 KB — Always-on)

---

## 12. Lumen — Kinetic Poster Typography
- **Bestand:** `bin/Lumen.iq` (`upload/Lumen.iq`)
- **Manifest AppID:** `8c9d47e6-d8bf-4ec6-adcf-d9f7a1341913`
- **Category:** `Simple` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Lumen
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Lumen is a kinetic editorial poster watch face for the Garmin fenix 8 AMOLED (454x454) engineered for effortless instant readability with zero rings and zero clutter.

Colossal 148px stacked dual-tone numerals dominate the dial over a smooth full-bleed color veil that rises continuously across the screen every 60 seconds with a gentle wave meniscus, framed only by quiet top and bottom pole readouts.

Key features:
- 4 contemporary graphic poster palettes (Bone and Coral, Klein Cobalt, Matcha Ink, Obsidian Volt)
- Giant 148px stacked dual-tone numerals readable from across the room
- Smooth rising 60-second kinetic color veil with toggleable hairline crest (awake only)
- Configurable top and bottom micro-readouts (battery and heart rate by default) plus date
- Pure-black OLED-safe always-on mode with huge dimmed stacked numerals and burn-in shift

Lumen is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Lumen for Garmin fenix 8 AMOLED (454x454): colossal 148px dual-tone stacked poster typography over a rising 60-second kinetic liquid color veil across 4 graphic palettes.
```

**Description (NL, optioneel)**
```text
Lumen is een kinetische postertypografie-wijzerplaat zonder ringen of kaders: enorme gestapelde tweekleurige cijfers (148 px) boven een vloeiend stijgend 60-seconden kleurveld in vier grafische kleurpaletten. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `lumen-hero-1440x720.png` (1440×720, 636,6 KB) · `lumen-cover-500x500.png` (500×500, 31,5 KB, `#DDD0BA`, geen tekst) · `lumen-screen-01.png` (454×454, 16,4 KB — Bone & Coral) · `lumen-screen-02.png` (454×454, 16,9 KB — Klein Cobalt) · `lumen-screen-03.png` (454×454, 9,3 KB — Always-on)

---

## 13. Vantage — Field Expedition Avionics HUD
- **Bestand:** `bin/Vantage.iq` (`upload/Vantage.iq`)
- **Manifest AppID:** `7c21bca9-0b29-490a-a0f3-660f093022ca`
- **Category:** `Utility` *(alternatief: `Geek`)* · **Subcategory:** *(leeg)*

**Title** *(7 / 50 tekens)*
```text
Vantage
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Vantage is a military field expedition and aviation cockpit HUD watch face for the Garmin fenix 8 AMOLED (454x454).

A linear sliding fighter-HUD compass heading tape runs along the top over subtle topographic contour lines, framing bold stencil time inside four corner reticle brackets with gently oscillating artificial-horizon wing ticks, a scanning tactical sweep bar, two chamfered octagonal telemetry bays, and a 10-block segmented power bar.

Key features:
- 4 tactical expedition palettes (Olive Field, Coyote Sand, Cockpit Amber, Night Ops Red)
- Linear sliding HUD compass heading tape with live heading lock (graceful scanning simulation when stationary)
- Oscillating artificial-horizon pitch ticks, corner reticle brackets, and live scanning sweep bar (awake only)
- 2 chamfered octagonal telemetry bays (altitude and temperature by default, configurable across 12 metrics)
- 10-block segmented power gauge and dimmed reticle always-on mode with burn-in shift

Vantage is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Vantage for Garmin fenix 8 AMOLED (454x454): linear sliding fighter-HUD compass tape, oscillating artificial horizon ticks, topographic contours, and chamfered octagonal telemetry bays.
```

**Description (NL, optioneel)**
```text
Vantage is een tactische cockpit-HUD en veldwijzerplaat met een schuivende lineaire kompasband, kunstmatige horizon, topografische hoogtelijnen, twee afgeschuinde telemetrievakken en een 10-bloks batterijbalk. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `vantage-hero-1440x720.png` (1440×720, 565,7 KB) · `vantage-cover-500x500.png` (500×500, 37,6 KB, `#1B2618`, geen tekst) · `vantage-screen-01.png` (454×454, 24,1 KB — Olive Field) · `vantage-screen-02.png` (454×454, 24,6 KB — Coyote Sand) · `vantage-screen-03.png` (454×454, 7,4 KB — Always-on)

---

## 14. Tide — Illustrated Coastal Horizon
- **Bestand:** `bin/Tide.iq` (`upload/Tide.iq`)
- **Manifest AppID:** `ad58bdb7-645b-4f9d-85db-ea0929519f74`
- **Category:** `Marine` *(alternatief: `Nature`)* · **Subcategory:** *(leeg)*

**Title** *(4 / 50 tekens)*
```text
Tide
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Tide is an illustrated layered coastal horizon watch face for the Garmin fenix 8 AMOLED (454x454).

Calm wide typography floats across a smooth multi-band coastal sky with date and live temperature above three overlapping parallax ocean swells driven by hourly temperature trend or elevation history, complete with a foam crest line, a gently bobbing marker buoy, sunrise/sunset times, and two quiet deep-sea telemetry readouts.

Key features:
- 4 coastal landscape palettes including bright daylight (Nordic Sea, Pacific Daylight, Golden Cove, Storm Slate)
- Three overlapping parallax ocean wave layers rolling at distinct speeds with a bobbing crest buoy (awake only)
- Swell contour shaped by live hourly weather temperature trend or elevation history with smooth offline fallback
- Sunrise and sunset horizon times plus 2 configurable lower fields (steps and battery by default)
- Pure-black dimmed always-on mode with time, horizon wave line, and temperature

Tide is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Tide for Garmin fenix 8 AMOLED (454x454): illustrated gradient coastal sky, three parallax rolling ocean swells driven by weather or elevation, bobbing buoy, and sunrise/sunset strip.
```

**Description (NL, optioneel)**
```text
Tide is een geillustreerde kustwijzerplaat met een zachte luchtgradient, kalme typografie en drie over elkaar rollende zeegolven op basis van temperatuur- of hoogtetrend, met dobberende boei en zonsopgang/ondergang. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `tide-hero-1440x720.png` (1440×720, 680,5 KB) · `tide-cover-500x500.png` (500×500, 40,0 KB, `#173D50`, geen tekst) · `tide-screen-01.png` (454×454, 23,7 KB — Nordic Sea) · `tide-screen-02.png` (454×454, 23,3 KB — Pacific Daylight) · `tide-screen-03.png` (454×454, 7,7 KB — Always-on)

---

## 15. Luna — Celestial Observatory Orrery
- **Bestand:** `bin/Luna.iq` (`upload/Luna.iq`)
- **Manifest AppID:** `eec914a9-bcbb-49a7-99fe-0a1a59263081`
- **Category:** `Nature` *(alternatief: `Stylish`)* · **Subcategory:** *(leeg)*

**Title** *(4 / 50 tekens)*
```text
Luna
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Luna is a celestial observatory planisphere watch face for the Garmin fenix 8 AMOLED (454x454).

A large astronomically calculated cratered moon disc sits encircled by an inclined elliptical brass orbit carrying a live orbiting seconds planetoid, flanked by delicate constellation asterisms, twinkling 4-point diamond stars, airy luxury typography, moon illumination metadata, day of year, and two calm observatory fields.

Key features:
- 4 celestial observatory palettes (Royal Brass, Obsidian Silver, Rose Nebula, Midnight Emerald)
- Scanline-accurate synodic moon phase disc with soft lunar mare shading, phase label, and illumination percentage
- Inclined elliptical orbit with smooth orbiting seconds planetoid and individually phased twinkling stars (awake only)
- Date, day-of-year readout (DAY NNN), and 2 configurable lower fields (Body Battery and HR by default)
- Sleep-friendly dimmed always-on mode with miniature moon silhouette and burn-in shift

Luna is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Luna for Garmin fenix 8 AMOLED (454x454): royal celestial observatory planisphere with cratered synodic moon disc, inclined brass orbit with orbiting planetoid, and constellation starfield.
```

**Description (NL, optioneel)**
```text
Luna is een hemelkaart- en astronomiewijzerplaat met een nauwkeurig berekende kratermaan, een gekantelde messing omloopbaan met bewegende secondenplaneet, sterrenbeelden, dag van het jaar en 2 rustige datavelden. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `luna-hero-1440x720.png` (1440×720, 645,5 KB) · `luna-cover-500x500.png` (500×500, 46,6 KB, `#141B3B`, geen tekst) · `luna-screen-01.png` (454×454, 31,2 KB — Royal Brass) · `luna-screen-02.png` (454×454, 31,4 KB — Rose Nebula) · `luna-screen-03.png` (454×454, 9,3 KB — Always-on)

---

## 16. Ember — Retro 1980s Quartz LCD
- **Bestand:** `bin/Ember.iq` (`upload/Ember.iq`)
- **Manifest AppID:** `ea929444-3225-4132-9f9a-d86c25d3d6b1`
- **Category:** `Retro` *(alternatief: `Digital`)* · **Subcategory:** *(leeg)*

**Title** *(5 / 50 tekens)*
```text
Ember
```

**Description** *(English, geen HTML, geen emoji's)*
```text
Ember is an authentic 1980s retro digital LCD and warm VFD quartz watch face for the Garmin fenix 8 AMOLED (454x454).

Custom geometric 7-segment polygon numerals display hours, minutes, and live seconds inside a recessed multi-zone LCD glass window complete with optional unlit ghost segments, an inverted 7-day weekday bar, a 4-bar battery icon, a blinking LCD colon, a sweeping 10-block cadence bar, and two recessed lower telemetry cells.

Key features:
- 4 authentic retro display styles (Ember VFD glowing amber, Classic Sage reflective LCD, Amber Illuminator, and Indiglo Teal)
- Custom beveled vector 7-segment digits for HH:MM and SS with toggleable ghosted unlit segments
- Live ticking 7-segment seconds, blinking square LCD colon, and sweeping 10-block sub-second cadence bar (awake only)
- 7-day weekday indicator with inverted active day box, 24H/AM/PM tag, date, and 2 configurable LCD data panels
- Pure-black dimmed 7-segment always-on mode with optional burn-in shift

Ember is fully offline, no data is transmitted. All settings stay locally on the watch.
```

**What's New**
```text
Complete studio redesign of Ember for Garmin fenix 8 AMOLED (454x454): authentic 1980s quartz digital LCD and Ember VFD display with custom vector 7-segment numerals, ghost segments, weekday bar, and cadence meter.
```

**Description (NL, optioneel)**
```text
Ember is een authentieke retro jaren-80 digitale LCD- en VFD-wijzerplaat (o.a. Ember VFD en Classic Sage LCD) met eigen 7-segmentcijfers, optionele ghost-segmenten, weekdagbalk, kloppende dubbele punt en 10-bloks cadansbalk. Volledig offline; geen gegevens verzonden.
```

**Afbeeldingen (`docs/assets/`):** `ember-hero-1440x720.png` (1440×720, 566,7 KB) · `ember-cover-500x500.png` (500×500, 30,5 KB, `#261910`, geen tekst) · `ember-screen-01.png` (454×454, 15,8 KB — Ember VFD) · `ember-screen-02.png` (454×454, 16,1 KB — Classic Sage LCD) · `ember-screen-03.png` (454×454, 4,0 KB — Always-on)
