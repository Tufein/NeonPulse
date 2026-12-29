# Mosaic — Flagship Modular Watch Face (Design & Research Notes)

**Mosaic** (`faces/mosaic/`, App ID `04bf365b-cee7-487f-933f-e675686cb517`, `minApiLevel="5.1.0"`) is the 14th watch face and flagship centerpiece of the **Vesper Collection**, engineered specifically for the Garmin fēnix 8 47mm / 51mm AMOLED (`fenix847mm`, 454×454).

---

## 1. Connect IQ Market Research (Lumeo, Rondo & 2025–2026 AMOLED Bestsellers)

Before designing and refining Mosaic, we studied top-rated and best-selling watch faces in the Garmin Connect IQ Store—focusing on **Lumeo**, **Rondo** (and **Rondo Analog**), and 2025–2026 AMOLED leaders (**Astra Arsenale / Heliox / Sitrep**, **Portal PRO / Data Dash**, **Segment34**, **Glance**, **Data Lover**, and **Falcon X**).

### Research Sources
- **Lumeo (Pixel Pathos)** — Garmin Connect IQ Store listings (`apps.garmin.com/apps/1330c898-8d68-4744-8886-41c13ae55151`, `apps.garmin.com/apps/22bb01ba-ace2-4662-8690-f4e56d0bdeb9`), developer site (`pixelpathos.co.uk`), and community discussions (`r/Garmin`).
- **Rondo & Rondo Analog (Nimble_Wings)** — Garmin Connect IQ Store listings (`apps.garmin.com/apps/e55067c1-0bc4-4ca8-96bc-bed2c83f5498`, `apps.garmin.com/apps/9bcb1530-d2df-464c-8d65-3edd4686d860`), editorial reviews (*Tom's Guide*, *the5krunner*).
- **Astra Series (astra-dev) & 2025–2026 fēnix 8 AMOLED Bestsellers** — Astra developer showcase (`astra-watch-face.com`), Garmin Connect IQ Store rankings (*Portal PRO / Data Dash* by GreenBlack, *Segment34*, *Glance*, *Data Lover*), and community coverage (*the5krunner*, *Tom's Guide*, *r/Garmin*).

### Four Concrete Visual Insights Applied in the Mosaic Redesign
| Source / Trend | Visual Craft Insight | How Mosaic Realizes It (100% Original Implementation) |
| --- | --- | --- |
| **Astra (Arsenale / Sitrep)** | Physical horological depth prevents AMOLED faces from looking flat or generic: layered dial chambers, chamfered rings, sunburst/guilloché engraving, and top-edge specular highlights. | **Rich Architectural Styles (1–4):** 5-step silky radial tonal depth, 24-ray radial guilloché inside the Studio Hybrid dial, 12-spoke concentric guilloché in Chrono Analog, double-rimmed sculpted glass-ceramic tiles with top specular glass edges, lumed twin-facet Dauphine hands, and counterweight sweep second hand. |
| **Rondo / Rondo Analog** | Rich, expressive on-watch color personalization—paired accents, contrasting data tones, dynamic micro-icons, and structured high-density layouts—gives personality without clutter. | **Harmonic Dual-Tone Color Engine:** 18 curated AMOLED accent colors in the native on-watch editor—each automatically paired with a complementary/analogous secondary highlight (e.g., Luminous Teal + Glacier Azure, Royal Violet + Orchid Glow, Solar Gold + Champagne Lume)—plus 12 independent on-watch data colors (**216 on-watch color combinations**), crisp custom vector micro-icons per complication, and two-tone luminous progress meters with a bright leading spark. |
| **Lumeo** | Multiple genuinely distinct layouts inside one watch face, glowing AMOLED focal hierarchy, bold contrast between hours and minutes, smooth ambient accents, and hold-to-launch shortcuts. | **7 Native On-Watch Styles** across Hybrid, Digital, Analog, and Minimal archetypes, monumental two-tone digital clocks with animated twin-diamond colon pips, live 60-second capsule bars, gliding bezel sheen/comet tails, Hold-to-Launch on all 6 tiles, and pure-black burn-in-safe AOD. |
| **AMOLED Bestsellers & Power-User Feedback** (*Glance*, *Segment34*, *Portal*, *r/Garmin*) | Many AMOLED owners specifically want a **true `#000000` pitch-black edition** where pixels are completely off—zero navy/carbon tint, floating high-contrast accents, and maximum battery efficiency. | **3 Dedicated Full AMOLED Black (`#000000`) On-Watch Styles** (`AMOLED Black Studio`, `AMOLED Black Grid`, `AMOLED Black Chrono`) plus a companion `Pure AMOLED Black` preset (which also applies exact `#000000` to `Minimal Editorial`). Every open canvas pixel, dial interior, and tile interior is verified exact `RGB(0, 0, 0)`. |

### Originality Statement
**Nothing from Lumeo, Rondo, Astra, or any third-party watch face is copied.** Mosaic uses its own original name, architectural glass-ceramic & hairline tile visual language, original Monkey C codebase, original vector micro-icons and hand geometry, original launcher emblem, and original store artwork.

---

## 2. Mosaic Architecture & Features

### Seven On-Watch Styles (`resources/configs/watchface.xml`)
All **7 styles** are switchable directly in the fēnix 8 native Watch Face Editor (`Customize > Style`), and every style cleanly displays all **6 configurable complication tiles** with zero overlap, full circular bezel clearance (`r <= 212 px`), and identical hit-testing for tap-to-edit and Hold-to-Launch:

#### Rich Architectural Styles (Layered Depth, Guilloché & Glass-Ceramic Bevels)
1. **Studio Hybrid (`id="1"`, default)** — Flagship signature hybrid: 5-step radial tonal depth, double-track 60-tick orbital bezel with sweeping luminous comet tail, date eyebrow with accent flanks, sculpted central analog dial with 24-ray radial guilloché + top rim sheen + twin-baton 12 o'clock crown index + lumed Dauphine hands + counterweight sweep seconds + beveled sapphire digital inset (`10:09` / `38`), Top Crown capsule (Slot 1), tall Left & Right wing tiles with top micro-icons (Slots 2–3), and a curved 3-tile lower mosaic deck (Slots 4–6).
2. **Grid Digital (`id="2"`)** — High-impact modular digital dashboard: date eyebrow, Top Crown capsule (Slot 1), oversized two-tone digital clock (`10:09`) with animated twin-diamond colon pips, beveled seconds capsule with live 60-second micro-bar, architectural horizon bridge with gliding shimmer jewel, and a 3+2 beveled glass-ceramic mosaic grid (Slots 2–6).
3. **Chrono Analog (`id="3"`)** — Full-diameter horological timepiece: stepped brushed chapter ring with 60 engraved railway ticks and 12 faceted luminous hour batons (twin-baton at 12), 12-spoke concentric guilloché inner dial, framed calendar aperture, 6 symmetrical double-rimmed orbital subdials (Slots 1–6), and full-diameter lumed hands with dark contrast silhouettes and counterweight sweep seconds.
4. **Minimal Editorial (`id="4"`)** — Calm luxury editorial digital focus: precision double perimeter track with 12 jewel hour pips and a tapered 36° luminous comet seconds arc, giant uncluttered digital clock with diamond colon pips, breathing dual-tone horizon rule with center diamond jewel, and 6 sleek chamfered glass perimeter pills (2 top, 2 side wings, 2 bottom).

#### Dedicated Full AMOLED Black Styles (Exact `#000000` Canvas, Dial & Tile Interiors)
5. **AMOLED Black Studio (`id="5"`, Full `#000000`)** — Pure pitch-black hybrid edition. Exact `RGB(0, 0, 0)` across the entire canvas, central dial interior, and all 6 tile interiors (zero navy/slate fills, zero background glow). Crisp floating double luminous hairline dial rings, lumed Dauphine hands, and razor-sharp luminous hairline tile frames with top specular accent glints.
6. **AMOLED Black Grid (`id="6"`, Full `#000000`)** — Pure pitch-black modular digital edition. Exact `RGB(0, 0, 0)` across the entire canvas, seconds capsule, and all 6 tile interiors—high-contrast two-tone hero digits and glowing progress meters floating directly on infinite OLED black.
7. **AMOLED Black Chrono (`id="7"`, Full `#000000`)** — Pure pitch-black analog edition. Exact `RGB(0, 0, 0)` across the entire canvas, chapter ring band, dial field, date aperture, and all 6 orbital subdial interiors—crisp floating double hairline chapter rings, luminous hour batons, and high-contrast lumed chronograph hands.

> **Pixel Verification:** Both rendered preview/store assets (`87.5%–90.4%` exact `#000000` inside the circular screen) and live headless `fenix847mm` simulator framebuffers (`91.8%–92.8%` exact `#000000` inside the circular screen) verify exact `RGB(0, 0, 0)` across all background, dial interior, and tile interior probe coordinates for Styles 5, 6, and 7.

### On-Watch Color System (`watchface.xml` + Harmonic Dual-Tone Engine)
- **18 Labeled On-Watch Accent Colors (each paired with a curated harmonic secondary highlight):**
  1. `Luminous Teal` (`0x00E5D4` + `0x38B6FF`, *default*)
  2. `Electric Aqua` (`0x00F0FF` + `0x4D7CFF`)
  3. `Sky Azure` (`0x38B6FF` + `0x00E5D4`)
  4. `Cobalt Blue` (`0x4D7CFF` + `0x8A63FF`)
  5. `Royal Violet` (`0x9B6BFF` + `0xE066FF`)
  6. `Amethyst` (`0xC75CFF` + `0xFF5CA8`)
  7. `Neon Magenta` (`0xFF3FA4` + `0xFF8C42`)
  8. `Rose Quartz` (`0xFF6B9D` + `0xFFB86C`)
  9. `Crimson Coral` (`0xFF5757` + `0xFFA033`)
  10. `Ember Orange` (`0xFF7A2F` + `0xFFD147`)
  11. `Warm Amber` (`0xFFAA2B` + `0xFF5E5B`)
  12. `Solar Gold` (`0xF5C842` + `0xFFE48F`)
  13. `Volt Lime` (`0xC8F53B` + `0x22E58A`)
  14. `Emerald Mint` (`0x22E58A` + `0x00D8EB`)
  15. `Jade Mist` (`0x63F5B8` + `0x7CE8FF`)
  16. `Arctic Ice` (`0x7CE8FF` + `0x4D9BFF`)
  17. `Brushed Bronze` (`0xD4AF7A` + `0xF5DCA8`)
  18. `Titanium Mono` (`0xF0F4FA` + `0x9AB0C9`)
- **12 Labeled On-Watch Data Colors:** `Frost White` (*default*), `Pure White`, `Glacier Mint`, `Ice Blue`, `Warm Sand`, `Soft Amber`, `Blush Coral`, `Soft Lilac`, `Brushed Silver`, `Slate Grey`, `Pale Volt`, `Titanium Mono`.
- **Total On-Watch Combinations:** **7 styles × 18 harmonic accent palettes × 12 data colors** directly inside the native fēnix 8 Watch Face Editor, plus up to **4 saved configurations** via `:configId`.

### 6 Complication Tiles, Tap-to-Edit & Hold-to-Launch
- **6 Complication Slots (`id="1"`–`6"`):** Slot 1 (Top Crown) uses `allowAny="true"` (defaults to Battery and accepts any native Garmin or third-party Connect IQ complication); Slots 2–6 provide distinct out-of-the-box defaults (Steps, Heart Rate, Current Temperature, Body Battery, Calories) with 26 selectable native Garmin complications each. Every tile displays a crisp custom vector micro-icon matched to its complication category.
- **Edit Mode (`WatchFaceDelegate.onTap` & `getComplicationDrawable`):** Tap any tile inside the native Watch Face Editor to select and customize it. `TileHighlightDrawable` renders with the active style's exact geometry, harmonic palette, and pure-black/architectural fill while `FaceView.onUpdate()` hides the underlying tile cleanly.
- **Hold to Launch (`WatchFaceDelegate.onPress` → `Complications.exitTo`):** Press and hold any of the 6 tiles in normal mode across all 7 styles to launch its native Garmin widget or Connect IQ publisher app. All exception types are caught cleanly; missing or unavailable complications render `--` safely.

### Companion Settings (Garmin Connect / Connect IQ Mobile App)
Additional global preferences live in `Settings` (generated deterministically by `tools/gen_face_settings.py`):
- **Color palette preset:** `On-watch colors` (*default*, full control in native editor), `Aurora Teal`, `Solar Gold`, `Royal Violet`, `Arctic Ice`, `Ember Coral`, `Emerald Volt`, `Titanium Mono`, `Pure AMOLED Black` (applies exact `#000000` canvas/tile mode to any style, including Minimal Editorial, while keeping your on-watch colors)
- **Dial finish detail:** `Architectural` (*default*, sunburst/concentric guilloché) / `Clean`
- **Time format:** Watch setting / 12 hour / 24 hour
- **Show seconds**, **Show date**, **Date format** (`SUN 22 NOV` / `22 NOV` / `22.11`)
- **Show tile frames & bars**, **AMOLED ambient glow**
- **Daily calorie goal** (`1000`–`8000`) & **Max heart rate** (`120`–`220`)
- **Always-on content:** Style match + battery / Minimal time only
- **Shift always-on screen:** On / Off (minute-stepped AMOLED burn-in shift)

### Motion & Always-On Display (AOD)
- **High Power:** Drift-free ~15 fps (`67 ms` `Timer.Timer` + monotonic `System.getTimer()`, zero per-frame heap allocations) driving sweeping counterweight seconds, orbital comet arc, dial rim sheen, horizon shimmer jewel, diamond colon pulse, and cubic ease-out dual-tone progress bars. Automatically paused in edit mode and sleep.
- **Always-On Display:** Timer stopped strictly in `onHide()`, `onEnterSleep()`, low-power `onUpdate()`, and `onStop()`. Pure `#000000` OLED canvas matching analog styles (`Studio`, `Chrono`, `AMOLED Black Studio`, `AMOLED Black Chrono`) or digital styles (`Grid`, `Minimal`, `AMOLED Black Grid`), with minute-stepped burn-in shift and **exact 0 px diff** after settle.
