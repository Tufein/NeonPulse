# Mosaic — Flagship Modular Watch Face (Design & Research Notes)

**Mosaic** (`faces/mosaic/`, App ID `04bf365b-cee7-487f-933f-e675686cb517`, `minApiLevel="5.1.0"`) is the 14th watch face and flagship centerpiece of the **Vesper Collection**, engineered specifically for the Garmin fēnix 8 47mm / 51mm AMOLED (`fenix847mm`, 454×454).

---

## 1. Connect IQ Market Research (Lumeo, Rondo & 2025–2026 Bestsellers)

Before designing Mosaic, we studied top-rated and best-selling watch faces in the Garmin Connect IQ Store—focusing on **Lumeo**, **Rondo** (and **Rondo Analog**), and 2025–2026 AMOLED leaders (**Segment34**, **Glance**, **Data Lover**, **Portal**, **Astra**, **Falcon X**).

### Research Sources
- **Lumeo (Pixel Pathos)** — Garmin Connect IQ Store listings (`apps.garmin.com/apps/1330c898-8d68-4744-8886-41c13ae55151`, `apps.garmin.com/apps/22bb01ba-ace2-4662-8690-f4e56d0bdeb9`), developer site (`pixelpathos.co.uk`), and community reviews (`r/Garmin`).
- **Rondo & Rondo Analog (Nimble_Wings)** — Garmin Connect IQ Store listings (`apps.garmin.com/apps/e55067c1-0bc4-4ca8-96bc-bed2c83f5498`, `apps.garmin.com/apps/9bcb1530-d2df-464c-8d65-3edd4686d860`), editorial reviews (*Tom's Guide*, *the5krunner*).
- **2025–2026 fēnix 8 AMOLED Bestsellers** — Connect IQ Store rankings & community coverage (*the5krunner*, *Tom's Guide*, *myday24*, *r/Garmin*) covering *Segment34*, *Glance*, *Data Lover*, *Portal*, *Astra*, and *Falcon X*.

### What Users Consistently Demand (Adopted as Inspiration)
| Source / Trend | Core User Benefit | How Mosaic Realizes It (Original Implementation) |
| --- | --- | --- |
| **Lumeo** | Multiple genuinely distinct layouts inside one face (minimal to data-rich), glowing AMOLED hierarchy, on-watch customization, hold-to-launch widgets, dedicated burn-in-safe AOD. | 4 native on-watch styles (**Studio Hybrid**, **Grid Digital**, **Chrono Analog**, **Minimal Editorial**) via Garmin's official API 5.1.0 `<watchface-config>`, subtle toggleable OLED ambient glow, Hold-to-Launch on all 6 tiles, and style-matched pure-black AOD. |
| **Rondo / Rondo Analog** | Structured multi-field clarity without visual clutter, instant digital and analog options, rich color personalization on the wrist, long-press navigation, strong battery discipline. | 6 symmetrically proportioned obsidian mosaic tiles across every style (Slot 1 `allowAny="true"` for any native or 3rd-party Connect IQ complication + Slots 2–6 with distinct per-slot defaults across 26 Garmin complications), 10 curated AMOLED accent colors + 6 high-contrast data colors selectable on the watch, zero-allocation rendering, and official `Complications.exitTo()`. |
| **2025–2026 AMOLED Bestsellers** (*Glance*, *Portal*, *Segment34*, *Astra*) | Instant glanceability, true OLED `#000000` power efficiency, smooth progress indicators, broad complication support including 3rd-party Connect IQ complications, multi-slot saved watch faces on fēnix 8. | Pure OLED black base, per-tile cubic ease-out micro progress bars, broad native + 3rd-party Connect IQ complication support, and `:configId` support so users can save up to 4 independent Mosaic presets on the watch. |

### Originality Statement
**Nothing from Lumeo, Rondo, or any third-party watch face is copied.** Mosaic uses its own original name, architectural tile visual language (recessed glass-ceramic tiles with hairline luminous rims, faceted two-tone metallic lance hands, 60-tick orbital bezel with smooth comet sweep), original Monkey C codebase, original vector geometry, original launcher emblem, and original store artwork.

---

## 2. Mosaic Architecture & Features

### Four On-Watch Styles (`resources/configs/watchface.xml`)
All 4 styles are switchable directly in the fēnix 8 native Watch Face Editor (`Customize > Layout / Style`), and all 4 styles cleanly display all **6 configurable complication tiles** with zero overlap and full circular bezel clearance:

1. **Studio Hybrid (`id="1"`, default)** — Flagship signature layout: 60-tick orbital bezel with glowing seconds dot, Top Crown status capsule (Slot 1), date header, central recessed analog chamber with faceted two-tone lance hands + crisp digital time inset (`10:09` / `24`), Left & Right vertical wing tiles (Slots 2–3), and a curved 3-tile lower mosaic deck (Slots 4–6).
2. **Grid Digital (`id="2"`)** — High-clarity modular digital dashboard: date eyebrow, Top Crown capsule (Slot 1), oversized two-tone digital clock (`10:09`) with optional seconds badge, breathing accent horizon rule, and a 3+2 precision mosaic grid (Slots 2–6).
3. **Chrono Analog (`id="3"`)** — Full-diameter architectural analog timepiece: brushed obsidian chapter ring with 60 engraved ticks and 12 luminous hour batons, recessed date window, 6 symmetrical orbital squircle subdial modules (Slots 1–6), and full-diameter faceted hands with contrast outlines.
4. **Minimal Editorial (`id="4"`)** — Calm editorial digital focus: clean perimeter track with a smooth gliding luminous seconds arc, giant uncluttered digital clock, breathing accent underline, and 6 slim perimeter tiles (2 top, 2 side wings, 2 bottom).

### On-Watch Customization (Native fēnix 8 Watch Face Editor — API 5.1.0)
- **Styles:** 4 distinct layouts (`Studio Hybrid`, `Grid Digital`, `Chrono Analog`, `Minimal Editorial`).
- **6 Complication Tiles (`id="1"`–`6"`):** Slot 1 (Top Crown) uses `allowAny="true"` (defaults to Battery and accepts any native Garmin or third-party Connect IQ complication); Slots 2–6 provide distinct out-of-the-box defaults (Steps, Heart Rate, Current Temperature, Body Battery, Calories) with 26 selectable native Garmin complications each so switching styles in the editor never resets your panels. Tap any tile inside the native Watch Face Editor (`WatchFaceDelegate.onTap` → `setSelectedComplication`) to select and customize it.
- **Highlight Animation:** `WatchFaceDelegate.getComplicationDrawable()` returns a `ComplicationDrawableRef` backed by `TileHighlightDrawable` using the exact active style geometry while `FaceView.onUpdate()` hides the underlying tile cleanly.
- **Accent Colors (10):** Luminous Teal *(default)*, Glacier Blue, Solar Gold, Emerald Mint, Coral Pulse, Violet Iris, Ember Orange, Volt Lime, Rose Quartz, Pure White.
- **Data Colors (6):** Frost White *(default)*, Pure White, Cool Silver, Warm Ivory, Ice Cyan, Soft Mint.
- **Multi-Configuration Support:** Reads `state[:configId]` in `AppBase.onStart()` and `WatchFaceConfig.getSettings()` so users can save up to 4 independent Mosaic configurations on their fēnix 8.

### Clickable Navigation (Hold to Launch — Official Garmin Complications API)
- **Normal Mode:** Press and hold any of the 6 complication tiles on the watch (`WatchFaceDelegate.onPress` → geometric hit-test for the active style → `Complications.exitTo(complicationId)`) to jump straight to that complication's native Garmin widget or Connect IQ publisher app.
- **Edit Mode:** Tap any of the 6 tiles in the watch face editor to configure its complication.
- **Fault Tolerance:** `ComplicationNotFoundException`, `AppNotInstalledException`, `PreviousOperationNotCompleteException`, `UnexpectedAppTypeException`, and `InvalidValueException` are all caught cleanly; unassigned or unavailable complications show `--` without crashing.

### Companion Settings (Garmin Connect / Connect IQ Mobile App)
Additional global preferences live in `Settings` (generated deterministically by `tools/gen_face_settings.py`):
- **Time format:** Watch setting / 12 hour / 24 hour
- **Show seconds:** On / Off
- **Show date** & **Date format:** `SUN 22 NOV` / `22 NOV` / `22.11`
- **Show tile frames & bars:** On / Off
- **AMOLED ambient glow:** On / Off
- **Daily calorie goal** (`1000`–`8000`) & **Max heart rate** (`120`–`220`) for progress bar scaling
- **Always-on content:** Style match + battery / Minimal time only
- **Shift always-on screen:** On / Off (minute-stepped AMOLED burn-in shift)

### Motion & Always-On Display (AOD)
- **High Power:** Drift-free ~15 fps (`67 ms` `Timer.Timer` + monotonic `System.getTimer()`, zero per-frame allocations) driving sweeping seconds hands, orbital bezel comet, horizon pulse, and cubic ease-out tile bars. Automatically paused in edit mode so the native editor's highlight animation runs smoothly.
- **Always-On Display:** Timer stopped strictly in `onHide()`, `onEnterSleep()`, low-power `onUpdate()`, and `onStop()`. Pure `#000000` OLED canvas with dimmed analog hands (Studio / Chrono) or dimmed digital time (Grid / Minimal), optional date & battery, minute-stepped burn-in shift, and **exact 0 px diff** after settle.
