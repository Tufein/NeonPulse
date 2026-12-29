# Vesper Collection (18 Standalone Watch Faces — v2 Analog Update + Mosaic + 4 Premium Flagships)

The **Vesper Collection** ships **18 standalone Garmin Connect IQ watch faces** built for the `fenix847mm` (fēnix 8 47mm / 51mm AMOLED, 454×454): 13 classic & v2 faces (`minApiLevel="4.2.0"`), the modular flagship **Mosaic**, plus **4 new Premium Collection flagships** — **Onyx**, **Prisma**, **Terranova**, and **Velocita** (`minApiLevel="5.1.0"`, each with full native on-watch editor, dedicated Full AMOLED Black `#000000` style, 16+10 on-watch colors, custom animations, and Hold-to-Launch complications).

- **New Premium Collection Flagships (v1, API 5.1.0):**
  - **Onyx** (*Haute Horlogerie Obsidian & Ceramic*): 5 styles (Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital, Skeleton Noir, AMOLED Black Tourbillon `#000000`), engine-turned guilloché, live rotating 6 o'clock open-heart tourbillon escapement with oscillating balance wheel & ruby jewel, 5 bevelled ceramic registers (slot 1 `allowAny`), 16 precious-metal/enamel accent palettes, 10 data colors, and Hold-to-Launch.
  - **Prisma** (*Kinetic Glass & Prismatic Light*): 5 styles (Prism Editorial, Stained Glass Stack, Spectral Wave, Facet Chrono, AMOLED Black Prism `#000000`), iridescent crystal refraction planes, 3-band undulating dispersion waves, bold editorial typography, 6 cut-crystal tiles (slot 1 `allowAny`), 16 tri-spectral accent palettes, 10 crystal data colors, and Hold-to-Launch.
  - **Terranova** (*Luxury Expedition & Topography*): 5 styles (Alpine Expedition, Topo Digital, Compass Rose Hybrid, Summit Horizon, AMOLED Black Field `#000000`), engraved multi-peak topographic contours, 360° compass bezel, golden-hour daylight arc & parallax mountain range, 5 chamfered titanium bays (slot 1 `allowAny`), 16 earthy outdoor accent palettes, 10 data colors, and Hold-to-Launch.
  - **Velocita** (*Motorsport & Avionics Cockpit*): 5 styles (Apex Tachometer, Pitwall Telemetry, Avionics HUD, Chrono GT, AMOLED Black Pitwall `#000000`), carbon weave dial, 270° tachometer & redline sector, animated 10/12-LED RPM shift-light bar, 5-zone HR strip, 6 chamfered telemetry pods with segmented LED meters (slot 1 `allowAny`), 16 motorsport accent palettes, 10 data colors, and Hold-to-Launch.
- **Flagship Mosaic (v1, API 5.1.0):** Native fēnix 8 on-watch watch face editing (`<watchface-config>`, 7 styles—4 rich architectural + 3 dedicated Full AMOLED Black `#000000` editions—6 complication tiles with micro-icons and per-slot defaults + `allowAny` crown slot, 18 harmonic accent palettes, 12 data colors) and official Garmin Hold-to-Launch navigation (`WatchFaceDelegate.onPress` + `Complications.exitTo`). See [MOSAIC.md](MOSAIC.md) for full design rationale and Connect IQ market research.
- **Version 2 (Analog / Digital Choice on All 13 Faces):** All **13 standalone v2 watch faces** — **Vesper**, **Solstice**, **Meridian**, **Atlas**, **Aurora**, **Pulse**, **Tempo**, **Chrono**, **Duo**, **Vantage**, **Tide**, **Luna**, and **Ember** — offer an explicit **Analog** / **Digital** choice (`Settings - Dial style`). The 11 previously digital faces added bespoke Analog defaults while keeping Digital; **Solstice** and **Chrono** keep their existing Analog defaults and add dedicated Digital modes.
- **Removed (3 faces):** **Lumen**, **Helio**, and **Eclipse** were removed from the repository and build/upload pipelines.

## Design Diversity (All 18 Faces)

No two analog dials share the same hand silhouette, dial layout, or complication structure. Every face retains its signature style pillar and custom High-Power motion:

| # | Face | Version | App ID | Category | Analog v2 Identity & Hands | Digital Style Preserved |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Vesper** | **v2** | `4063ba0e-07e1-4037-a2e1-56b8397c8a29` | Utility | 6 glowing gauge arcs + 3 compact widgets + luminous skeletonized baton hands + sweeping pulse-dot seconds | 6 gauge arcs + centered digital clock + 3 ring widgets |
| 2 | **Solstice** | **v2** | `3c7fdaea-5e0d-4162-a90b-3b846d3e9500` | Stylish | Analog default: slender tapered hands + upper solar daylight arc + digital readout | Digital v2: bold digital clock, sweeping seconds rail, solar arc & 3-stat footer |
| 3 | **Meridian** | **v2** | `34c945a5-8a60-44fc-8d7e-96f6945b3ca3` | Utility | Editorial 12/3/6/9 numerals + crisp rectangular architectural hands + vertical edge bars & 3 chips | Oversized stacked digital hours/minutes + vertical edge bars |
| 4 | **Atlas** | **v2** | `9d5379bb-b059-45fd-b12c-f2eb97d0aed4` | Utility | Square rectilinear tactical dial (zero arcs/circles) + flat military hands inside 2×2 flat-bar grid | Rectilinear 2×2 modular digital grid with flat meter bars |
| 5 | **Aurora** | **v2** | `ed2af5d5-3456-4807-8eef-fb8d03e7e93e` | Nature | Undulating 4-layer borealis curtains + floating star-diamond indices + tapered Nordic spear hands & comet seconds | Asymmetric wide dual-weight digital time over Arctic fjord |
| 6 | **Pulse** | **v2** | `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d` | Utility | Etched oscilloscope crosshair dial + clinical syringe hands + beating phosphor hub + compact live ECG strip & 3 eq meters | Full-width phosphor ECG strip + bold digital header + 3 bar meters |
| 7 | **Tempo** | **v2** | `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7` | Utility | Motorsport redline tachometer dial + 10-block F1 RPM bar + tapered racing needles + diagonal split telemetry bay | Italic speedometer digits + skewed seconds badge + chevron rev-strip |
| 8 | **Chrono** | **v2** | `b187fed2-6967-4373-94ae-eaf9bac4f5fe` | Analog | Analog default: Champagne Enamel / Silver Panda 3-subdial dress chronograph with Dauphine hands | Digital v2: chronoscope aperture, railway track sweep, twin telemetry cards & 24H scale |
| 9 | **Duo** | **v2** | `481ee766-770c-4d4a-80b2-6380e9679e16` | Around the world | Bi-color 24h day/night GMT bezel + hollow-arrow 24h GMT hand + Solari boarding plaque + faceted local hands | Solari split-flap digit tiles + linear 24h daylight timeline |
| 10 | **Vantage** | **v2** | `7c21bca9-0b29-490a-a0f3-660f093022ca` | Utility | Tactical broad-arrow sword hands + HUD sliding compass heading tape + horizon wing ticks + chamfered octagonal bays | Fighter-HUD stencil digital time + oscillating scan bar |
| 11 | **Tide** | **v2** | `ad58bdb7-645b-4f9d-85db-ea0929519f74` | Marine | 3 parallax rolling coastal swells + nautical pearl indices + high-contrast maritime leaf hands + buoy-amber seconds | Serene open-sky digital typography over coastal swells |
| 12 | **Luna** | **v2** | `eec914a9-bcbb-49a7-99fe-0a1a59263081` | Nature | Cratered synodic moon disc + inclined brass orbit + engraved chapter ring + antique Breguet-ring hands | Airy observatory digital time beneath orbiting moon |
| 13 | **Ember** | **v2** | `ea929444-3225-4132-9f9a-d86c25d3d6b1` | Retro | 1980s ana-digi LCD hybrid: blocky beveled quartz analog chamber + 7-segment seconds sub-window + ghost segments | Full 7-segment vector LCD / VFD quartz digital display |
| 14 | **Mosaic** | **v1** | `04bf365b-cee7-487f-933f-e675686cb517` | Utility | Flagship modular face (API 5.1.0): 7 on-watch styles (4 rich architectural + 3 Full AMOLED Black `#000000`), 18+12 on-watch colors, 6 micro-icon tiles, Hold-to-Launch | Full native on-watch Watch Face Editor (`<watchface-config>`) |
| 15 | **Onyx** | **v1** | `5dec93ea-cf13-4038-ba17-80237e09dedc` | Analog | Haute horlogerie obsidian/ceramic (API 5.1.0): 5 styles (Tourbillon Open-Heart, Obsidian Ceramic Hybrid, Grand Complication Digital, Skeleton Noir, AMOLED Black Tourbillon `#000000`), live tourbillon, 5 registers, 16+10 colors, Hold-to-Launch | Native on-watch Editor + Grand Complication Digital style |
| 16 | **Prisma** | **v1** | `5e994fc1-52ff-48c7-b3c9-419a1bf57903` | Stylish | Kinetic glass & prismatic light (API 5.1.0): 5 styles (Prism Editorial, Stained Glass Stack, Spectral Wave, Facet Chrono, AMOLED Black Prism `#000000`), iridescent facets & waves, 6 crystal tiles, 16+10 colors, Hold-to-Launch | Native on-watch Editor + 4 digital + 1 Facet Chrono hybrid style |
| 17 | **Terranova** | **v1** | `2c633c29-a014-4982-81b6-4c35d5710602` | Nature | Luxury expedition & topography (API 5.1.0): 5 styles (Alpine Expedition, Topo Digital, Compass Rose Hybrid, Summit Horizon, AMOLED Black Field `#000000`), contours, 360° compass, alpine horizon, 5 bays, 16+10 colors, Hold-to-Launch | Native on-watch Editor + Topo Digital & Summit Horizon styles |
| 18 | **Velocita** | **v1** | `f4c7777a-18a2-4991-8c8c-25ec91caf3d9` | Utility | Motorsport & avionics cockpit (API 5.1.0): 5 styles (Apex Tachometer, Pitwall Telemetry, Avionics HUD, Chrono GT, AMOLED Black Pitwall `#000000`), 270° tachometer, RPM shift LEDs, 5-zone HR, 6 LED pods, 16+10 colors, Hold-to-Launch | Native on-watch Editor + Pitwall, Avionics & Black Pitwall styles |

## Mosaic Research & Originality Summary
Inspired by Connect IQ user demand observed in top-rated faces **Lumeo** (multi-layout AMOLED glow, on-watch customization, hold-to-launch, dedicated AOD), **Rondo** / **Rondo Analog** (structured high-density fields without clutter, digital + analog versatility, on-watch color tuning), and 2025–2026 AMOLED bestsellers (*Segment34*, *Glance*, *Data Lover*, *Portal*, *Astra*), **Mosaic** and the four new Premium Collection flagships (**Onyx**, **Prisma**, **Terranova**, **Velocita**) deliver **100% original** boutique designs built on Garmin's official `WatchFaceConfig` (API 5.1.0) and `Complications` Hold-to-Launch APIs. Zero names, assets, icons, or code are copied from any third-party face. Full sources and architectural details live in [MOSAIC.md](MOSAIC.md).

## Shared Engineering Standards (All 18 Faces)
- **Strict High-Power animation lifecycle**: `Timer.Timer` + monotonic `System.getTimer()`, ~12.5–15 fps smooth sweeping seconds & bespoke motion strictly while visible & awake; stopped in `onHide()`, `onEnterSleep()`, low-power `onUpdate()`, and `FaceApp.onStop()`.
- **AMOLED burn-in-safe Always-On Display (AOD)**: Pure OLED black (`#000000`) with dimmed analog hands (no second hand) or dimmed digital time, existing `BurnInShift` minute-step shift, and **exact 0 px diff** after settle.
- **Strict & 100% offline**: Strict `-l 3` compilation (0 errors, 0 warnings), `has` guards, zero network calls, zero ANT+, zero `Properties.setValue`/`Storage.setValue` (API 4.2.0 for faces 1–13; API 5.1.0 for Mosaic, Onyx, Prisma, Terranova, and Velocita).
- **No settings drift**: Vesper root XML is generated via `tools/gen_settings.py` (`tools/check_resources.py`); the 17 faces under `faces/` are generated via `tools/gen_face_settings.py` (with Premium Collection specs in `tools/face_specs/<slug>.json`) and validated by `tools/check_face_resources.py` (including structural validation of `resources/configs/watchface.xml`).

## Build & Verify
```bash
# Check resources/settings drift + strict -l 3 signed builds for all 18 faces
./tools/build-all.sh

# Build a single face
./tools/build-all.sh onyx
```

Store listing copy and asset filenames for all 18 faces live in [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md).
