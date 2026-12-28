# Vesper Collection

The **Vesper Collection** is a cohesive family of **16 standalone Garmin Connect IQ watch faces** for the `fenix847mm` (fēnix 8 47mm / 51mm AMOLED, 454×454, API 6.0 / `minApiLevel="4.2.0"`): the 4 original faces (**Vesper**, **Solstice**, **Meridian**, **Atlas**) plus **12 new distinct faces** covering the most popular aesthetics, layouts, and user requests across the Garmin Connect IQ Store, Garmin forums, and Reddit (`r/Garmin`, `r/GarminWatches`).

## Shared Design DNA
Every face in the 12-face expansion shares a recognizable visual language while serving a distinct audience and layout:
- **Rich non-black AMOLED dials** (deep slate, midnight navy, warm espresso, forest charcoal, obsidian plum) paired with pure black OLED-efficient Always-On Display (AOD) mode and optional burn-in shift.
- **Crisp hairline geometry & rounded forms** with subtle blended glow underlays (`Cfg.lerp(_bg, accent, t)`) rather than harsh pure-primary neon lines.
- **Consistent condensed typography** (`RobotoCondensedBold` / `RobotoCondensedRegular`) scaled cleanly from `dc.getWidth() / 454.0`.
- **Consistent settings schema** across all 12 new faces (`Theme`, `TimeFormat`, `ShowDate`, `DateFormat`, `AodContent`, `BurnInShift`, plus face-specific data fields and toggles), generated via `tools/gen_face_settings.py`.
- **Proven 12.5–15 fps High-Power animation lifecycle** (`Timer.Timer` + monotonic `System.getTimer()`, started only while visible & awake, stopped in `onHide`, `onEnterSleep`, low-power `onUpdate`, and `FaceApp.onStop`; zero animation in `drawLowPower`).
- **Offline & private by design**: zero network calls, zero ANT+ decoding, zero `Properties.setValue`/`Storage.setValue`, API 4.2.0-safe `has` guards for optional sensor/weather fields with graceful `--` fallbacks.

## Research Rationale (Connect IQ Demand)
Across Connect IQ Store charts and community discussions, recurring favorites fall into distinct clusters:
1. **Clean modern minimal / aesthetic** (e.g., *Rondo*, *Easy Round*, Pixel/Fitbit-inspired typography) → **Aurora**, **Eclipse**, **Lumen**.
2. **Data-rich health & sport dashboards** (e.g., *Segment34*, *Data Lover*, *SHN* tactical layouts) with goal-driven rings/bars and smart wrist-raise-only seconds → **Pulse**, **Tempo**, **Vantage**.
3. **Classic horology & daylight/astronomy complications** (e.g., *Moonphase Chrono 2*, *MoonWatch*, *Sunpath*) → **Chrono**, **Helio**, **Luna**, **Tide**.
4. **Travel & retro personality** (dual-time/UTC for travelers, retro synthwave/neon on AMOLED) → **Duo**, **Ember**.

Community pain points addressed across the collection include crisp OLED burn-in-safe AOD dimming, real-time seconds strictly in High Power (never wasting battery in AOD), readable large numerals outdoors, and visual goal progress indicators (rings, arcs, bars).

## Complete Overview (16 Watch Faces)

| # | Face | Slug | App ID | Category | Concept & Focus | High-Power Animation | Source | Artifacts |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | **Vesper** | `vesper` | `4063ba0e-07e1-4037-a2e1-56b8397c8a29` | Utility | Original ring-style: 6 rounded gauge arcs + 3 ring widgets | Seconds marker + glow | `.` (root) | `bin/Vesper.iq` / `.prg` |
| 2 | **Solstice** | `solstice` | `3c7fdaea-5e0d-4162-a90b-3b846d3e9500` | Stylish | Minimalist analog-digital with upper solar daylight arc | ~15 fps sweep + solar pulse | `faces/solstice/` | `bin/Solstice.iq` / `.prg` |
| 3 | **Meridian** | `meridian` | `34c945a5-8a60-44fc-8d7e-96f6945b3ca3` | Utility | High-contrast typographic stacked digital + vertical bars | 12.5 fps bar ease + pulse | `faces/meridian/` | `bin/Meridian.iq` / `.prg` |
| 4 | **Atlas** | `atlas` | `9d5379bb-b059-45fd-b12c-f2eb97d0aed4` | Utility | Rectilinear modular 2×2 grid with flat meter bars | 12.5 fps bar ease + scan | `faces/atlas/` | `bin/Atlas.iq` / `.prg` |
| 5 | **Aurora** | `aurora` | `ed2af5d5-3456-4807-8eef-fb8d03e7e93e` | Stylish | Minimal aesthetic digital with concentric glowing halo arcs | ~15 fps halo breath + orbiting bead | `faces/aurora/` | `bin/Aurora.iq` / `.prg` |
| 6 | **Helio** | `helio` | `dcb95000-8491-4b45-b4bb-038401535ae8` | Nature | Hybrid analog-digital around daylight arc, sun times & temp pill | ~15 fps sweeping seconds + corona | `faces/helio/` | `bin/Helio.iq` / `.prg` |
| 7 | **Eclipse** | `eclipse` | `aaf72787-d3e8-4aa3-90d7-223390a7695a` | Simple | Ultra-high-contrast big time under crescent eclipse corona rim | 12.5 fps corona shimmer + pulse dot | `faces/eclipse/` | `bin/Eclipse.iq` / `.prg` |
| 8 | **Pulse** | `pulse` | `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d` | Utility | Health dashboard: 4 concentric activity rings + ECG HR card | 12.5 fps ring ease + ECG sweep | `faces/pulse/` | `bin/Pulse.iq` / `.prg` |
| 9 | **Tempo** | `tempo` | `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7` | Utility | Sport/running: 5-zone HR bar, seconds rail & 2×2 metric tiles | ~15 fps tile ease + seconds rail | `faces/tempo/` | `bin/Tempo.iq` / `.prg` |
| 10 | **Chrono** | `chrono` | `b187fed2-6967-4373-94ae-eaf9bac4f5fe` | Analog | Classic 3-subdial chronograph (small sec/HR, 24h, day/BB) | ~15 fps central + subdial sweep | `faces/chrono/` | `bin/Chrono.iq` / `.prg` |
| 11 | **Duo** | `duo` | `481ee766-770c-4d4a-80b2-6380e9679e16` | Around the world | Dual-timezone traveler face with 24h day/night bezel | 12.5 fps seconds bead + marker breath | `faces/duo/` | `bin/Duo.iq` / `.prg` |
| 12 | **Lumen** | `lumen` | `8c9d47e6-d8bf-4ec6-adcf-d9f7a1341913` | Simple | Maximum-legibility giant stacked time + perimeter battery ring | 12.5 fps ring glow + seconds dot | `faces/lumen/` | `bin/Lumen.iq` / `.prg` |
| 13 | **Vantage** | `vantage` | `7c21bca9-0b29-490a-a0f3-660f093022ca` | Utility | Field/aviator compass rose degree ring + 2 data compartments | 12.5 fps radar/heading pip + N pulse | `faces/vantage/` | `bin/Vantage.iq` / `.prg` |
| 14 | **Tide** | `tide` | `ad58bdb7-645b-4f9d-85db-ea0929519f74` | Marine | Outdoor/weather layered wave curve (forecast/elevation) + sun times | ~15 fps wave phase + crest marker | `faces/tide/` | `bin/Tide.iq` / `.prg` |
| 15 | **Luna** | `luna` | `eec914a9-bcbb-49a7-99fe-0a1a59263081` | Nature | Evening astronomy: astronomically calculated moon phase + DOY | 12.5 fps lunar glow + star twinkle | `faces/luna/` | `bin/Luna.iq` / `.prg` |
| 16 | **Ember** | `ember` | `ea929444-3225-4132-9f9a-d86c25d3d6b1` | Retro | Retro-neon synthwave horizon sun, CRT scanlines & floor grid | ~15 fps scrolling grid + sun pulse | `faces/ember/` | `bin/Ember.iq` / `.prg` |

## Build & Verify
```bash
# Check resources/settings drift + strict -l 3 signed builds for all 16 faces
./tools/build-all.sh

# Build a single face
./tools/build-all.sh aurora
```

Store listing copy and asset filenames for all 16 faces live in [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md).
