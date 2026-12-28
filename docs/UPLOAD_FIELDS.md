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
