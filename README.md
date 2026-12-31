# Vesper (Garmin Connect IQ watchface)

Customizable ring-style watchface for the Garmin Fenix 8 51mm AMOLED (454x454).

- 6 gauge arcs (top, right, 3 left, bottom) with rounded ends, a dim track and a bright fill
- Optional neon glow under every arc, widget ring and the seconds marker
- 3 round widgets with a progress ring (steps, battery, calories, ...), a small icon, value and label
- Battery on the top arc by default, with a bolt badge at 12 o'clock while charging
- Slashed-phone badge at 12 o'clock when the phone is out of range
- Battery metrics turn red at 20% or less
- 4 color themes (Neon, Sunset, Arctic, Mono) plus Custom, which keeps the per-element colors
- Distance follows the watch's kilometre/mile setting
- Seconds marker on the tick ring (line or pulse dot), burn-in shifted always-on face
  (dimmed time, date and battery)

## Settings
All options are in the Garmin Connect app / Connect IQ settings. Defaults give the standard look.

| Setting | Options |
| --- | --- |
| Dial style | **Analog** (v2 default, skeletonized glowing hands + sweeping seconds) or **Digital** (classic ring clock) |
| Arc / widget data fields | Battery, heart rate, steps, calories, active minutes, body battery, floors, distance, stress, temperature, notifications |
| Colors (every element) | White, Mint, Red, Amber, Blue, Pink, Purple, Orange, Yellow, Grey, Custom color 1, Custom color 2 |
| Color theme | Custom (element colors), Neon, Sunset, Arctic, Mono — a preset overrides the per-element colors |
| Custom color 1 / 2 | Hex text, e.g. `33CCFF` or `#33CCFF` (invalid text falls back to cyan / magenta) |
| Top arc style | Arc + value, Value only, Arc only |
| Top value size | Small, Medium, Large |
| Label text size | Small, Medium, Large (arc labels, date, widgets) |
| Show units | On / Off |
| Arc thickness | Thin, Normal, Thick |
| Neon glow | On / Off (wide dim underlay that fakes an AMOLED glow) |
| Tick marks | All minutes, Hours only, None (+ tick color, seconds marker on/off and color) |
| Seconds marker style | Line, Dot (the dot gets a glow halo) |
| Time size / format | Normal, Large / Watch setting, 12 hour, 24 hour |
| Date format | SUN 1 NOV, 1 NOV, 01/11 (+ show date, date color) |
| Widget rings | On / Off |
| Background | Black, Charcoal, Navy, Plum, Forest |
| Always-on content | Time, date + battery; Time + battery; Time only |
| Shift always-on screen | On / Off (moves the dimmed block each minute against AMOLED burn-in) |
| Phone connection alert | On / Off (badge at 12 o'clock while disconnected) |
| Low battery warning | On / Off (battery metrics turn red at 20%) |
| Goals | Calorie goal, distance goal (km or mi, following the watch), max heart rate |

The settings XML is generated: edit `tools/gen_settings.py` and run `python3 tools/gen_settings.py`.

## Watchface collection (23 faces)
This repository ships **23 distinct, standalone Connect IQ watchfaces** for the Garmin fenix 8 AMOLED (`fenix847mm`, 454x454): the 4 original faces (**Vesper**, **Solstice**, **Meridian**, **Atlas**), **9 Vesper Collection** faces (**Aurora**, **Pulse**, **Tempo**, **Chrono**, **Duo**, **Vantage**, **Tide**, **Luna**, **Ember**), the modular flagship **Mosaic**, **4 Premium Collection flagships** (**Onyx**, **Prisma**, **Terranova**, **Velocita**), plus **5 Premium Top faces** (**Focal**, **Kintsugi**, **Deck**, **Trace**, **Folio**) built with the full native fēnix 8 on-watch editor (`WatchFaceConfig`, API 5.1.0), Full AMOLED Black (`#000000`) styles, and Hold-to-Launch complications (`Complications.exitTo`). **Lumen**, **Helio**, and **Eclipse** have been removed.

**Premium Collection Flagships (v1 — Onyx, Prisma, Terranova, Velocita):** Four boutique API 5.1.0 watch faces, each offering 5 distinct on-watch styles including a verified Full AMOLED Black (`#000000`) edition, 5–6 tap-to-configure and Hold-to-Launch complication slots (with an `allowAny` crown slot for third-party complications), 16 curated accent palettes, 10 data colors, bespoke 15 fps High-Power animations (open-heart tourbillon, prismatic dispersion waves, topographic elevation contours, live RPM shift-light LEDs), and burn-in-safe 0-px-diff Always-On displays.

**Premium Top Faces (v1 — Focal, Kintsugi, Deck, Trace, Folio):** Five boutique API 5.1.0 watch faces, each offering 5 distinct on-watch styles including a verified Full AMOLED Black (`#000000`) edition, 5–6 tap-to-configure and Hold-to-Launch complication slots (with an `allowAny` prime slot), 16 curated accent palettes, 10 data colors, and bespoke motion (living octagonal iris, golden seam spark, spring VU needles, PCB current loop, one-shot page settle), plus burn-in-safe 0-px-diff Always-On displays. Upload package: `upload/Premium-Top-Upload.zip`.

**Flagship Mosaic (v1):** Seven distinct on-watch styles—four rich architectural designs (**Studio Hybrid**, **Grid Digital**, **Chrono Analog**, **Minimal Editorial**) with radial guilloché, beveled glass-ceramic tiles, and micro-icons, plus three dedicated **Full AMOLED Black (`#000000`)** editions (**AMOLED Black Studio**, **AMOLED Black Grid**, **AMOLED Black Chrono**)—six tap-to-configure complication tiles, 18 harmonic on-watch accent palettes, 12 on-watch data colors, companion palette presets, and Hold-to-Launch on every tile. Press and hold a panel to open its app on the watch; tap a panel in the watch face editor to configure it. See [docs/MOSAIC.md](docs/MOSAIC.md).

**Version 2 (Analog & Digital Choice on All 13 Faces):** All **13 standalone v2 watch faces** offer an explicit **Analog** / **Digital** choice (`Settings - Dial style`). The 11 previously digital faces ship bespoke Analog defaults while keeping Digital; **Solstice** and **Chrono** keep their Analog defaults and add dedicated Digital modes. **Mosaic**, **Onyx**, **Prisma**, **Terranova**, and **Velocita** ship native analog and digital styles directly on the watch.

**AMOLED Readability Pass (All 23 Faces):** Every face was tuned specifically for real 454×454 fēnix 8 wrist legibility: secondary labels/units were enlarged to ~13.5–16 px (mostly bold/medium), data values up to ~20–26+ px where space allows, dim label/tick greys were brightened across dark, pure `#000000` AMOLED, and light themes, micro-icons were enlarged (~1.25×), cryptic abbreviations/brackets were cleaned up (e.g. `STEPS`/`BODY`/`KCAL`/`NOTIF`, bracket-free Vantage labels, simplified Ember bezel), and padding/margins were rebalanced without altering any face's identity, animations, AOD, or interactive hit-tests.

See [docs/COLLECTION.md](docs/COLLECTION.md) for the complete 23-face table, design DNA, and Connect IQ demand rationale.

| Face | Version | Style | App ID | Path | Preview |
| --- | --- | --- | --- | --- | --- |
| **Vesper** | v2 | Ring-style: 6 gauge arcs + 3 widgets, analog default + digital | `4063ba0e-07e1-4037-a2e1-56b8397c8a29` | `.` (root) | [docs/preview.html](docs/preview.html) |
| **Solstice** | v2 | Minimalist solar daylight arc: tapered analog default + bold digital mode | `3c7fdaea-5e0d-4162-a90b-3b846d3e9500` | `faces/solstice/` | [faces/solstice/preview.html](faces/solstice/preview.html) |
| **Meridian** | v2 | Typographic 12/3/6/9 analog + vertical bars (digital kept) | `34c945a5-8a60-44fc-8d7e-96f6945b3ca3` | `faces/meridian/` | [faces/meridian/preview.html](faces/meridian/preview.html) |
| **Atlas** | v2 | Square tactical analog inside 2x2 flat-bar grid (digital kept) | `9d5379bb-b059-45fd-b12c-f2eb97d0aed4` | `faces/atlas/` | [faces/atlas/preview.html](faces/atlas/preview.html) |
| **Aurora** | v2 | Flowing borealis curtains + Nordic spear analog (digital kept) | `ed2af5d5-3456-4807-8eef-fb8d03e7e93e` | `faces/aurora/` | [faces/aurora/preview.html](faces/aurora/preview.html) |
| **Pulse** | v2 | Clinical syringe analog + live ECG & bar meters (digital kept) | `e4ecfb20-5be9-4220-bb42-ee0b4f92c02d` | `faces/pulse/` | [faces/pulse/preview.html](faces/pulse/preview.html) |
| **Tempo** | v2 | Motorsport tachometer analog + F1 RPM bar (digital kept) | `425a353b-86da-4ab5-b7a6-c00ec8a3ebb7` | `faces/tempo/` | [faces/tempo/preview.html](faces/tempo/preview.html) |
| **Chrono** | v2 | Heritage enamel / silver panda chronograph: 3-subdial analog default + chronoscope digital | `b187fed2-6967-4373-94ae-eaf9bac4f5fe` | `faces/chrono/` | [faces/chrono/preview.html](faces/chrono/preview.html) |
| **Duo** | v2 | Bi-color 24h day/night GMT analog + Solari plaque (digital kept) | `481ee766-770c-4d4a-80b2-6380e9679e16` | `faces/duo/` | [faces/duo/preview.html](faces/duo/preview.html) |
| **Vantage** | v2 | Broad-arrow tactical analog + HUD compass tape (digital kept) | `7c21bca9-0b29-490a-a0f3-660f093022ca` | `faces/vantage/` | [faces/vantage/preview.html](faces/vantage/preview.html) |
| **Tide** | v2 | Coastal swells + nautical leaf analog hands (digital kept) | `ad58bdb7-645b-4f9d-85db-ea0929519f74` | `faces/tide/` | [faces/tide/preview.html](faces/tide/preview.html) |
| **Luna** | v2 | Celestial moon orrery + Breguet-ring analog (digital kept) | `eec914a9-bcbb-49a7-99fe-0a1a59263081` | `faces/luna/` | [faces/luna/preview.html](faces/luna/preview.html) |
| **Ember** | v2 | Retro quartz ana-digi + 7-seg LCD sub-window (digital kept) | `ea929444-3225-4132-9f9a-d86c25d3d6b1` | `faces/ember/` | [faces/ember/preview.html](faces/ember/preview.html) |
| **Mosaic** | v1 | Flagship: 7 on-watch styles (incl. 3 Full AMOLED Black `#000000`), 18+12 colors, 6 Hold-to-Launch tiles | `04bf365b-cee7-487f-933f-e675686cb517` | `faces/mosaic/` | [faces/mosaic/preview.html](faces/mosaic/preview.html) |
| **Onyx** | v1 | Premium flagship: haute horlogerie obsidian/ceramic, open-heart tourbillon, 5 styles (incl. `#000000`), 5 Hold-to-Launch registers | `83017ab8-fb7c-4682-b463-765a16dcf4dd` | `faces/onyx/` | [faces/onyx/preview.html](faces/onyx/preview.html) |
| **Prisma** | v1 | Premium flagship: kinetic glass & prismatic refraction waves, 5 styles (incl. `#000000`), 6 Hold-to-Launch crystal tiles | `68b5d8cb-838d-4d33-a841-2d524af6e67b` | `faces/prisma/` | [faces/prisma/preview.html](faces/prisma/preview.html) |
| **Terranova** | v1 | Premium flagship: luxury alpine expedition, topo contours & 360° compass, 5 styles (incl. `#000000`), 5 Hold-to-Launch bays | `2b0e2182-e551-4f79-84a9-6f9c539821ee` | `faces/terranova/` | [faces/terranova/preview.html](faces/terranova/preview.html) |
| **Velocita** | v1 | Premium flagship: motorsport/avionics cockpit, 270° tachometer & RPM LEDs, 5 styles (incl. `#000000`), 6 Hold-to-Launch pods | `003182f6-3075-4783-b01d-6cf8892865e8` | `faces/velocita/` | [faces/velocita/preview.html](faces/velocita/preview.html) |
| **Focal** | v1 | Premium Top: optics & aperture lens, living iris, 5 styles (incl. `#000000`), 5 sector pods | `eb83756b-b302-4b59-a3cb-188375ac29f2` | `faces/focal/` | [faces/focal/preview.html](faces/focal/preview.html) |
| **Kintsugi** | v1 | Premium Top: urushi lacquer & golden seams, seal + 4 shards, 5 styles (incl. `#000000`) | `009e2b69-2dc3-4b2f-8c4e-8fb5a145c875` | `faces/kintsugi/` | [faces/kintsugi/preview.html](faces/kintsugi/preview.html) |
| **Deck** | v1 | Premium Top: hi-fi rack, VU meters & counter band, 5 styles (incl. `#000000`), 6 slots | `9d174b57-1b6b-462c-a0b1-9c4d44f8132c` | `faces/deck/` | [faces/deck/preview.html](faces/deck/preview.html) |
| **Trace** | v1 | Premium Top: PCB routing, chip + current loop, 5 styles (incl. `#000000`), 6 pads | `b25afda6-95aa-470e-a4f1-65eae5ee76cd` | `faces/trace/` | [faces/trace/preview.html](faces/trace/preview.html) |
| **Folio** | v1 | Premium Top: letterpress almanac on bone paper, dual palettes, 5 styles (incl. `#000000`), 5 slots | `438fbe84-6bd2-4656-a643-b33d21e4646b` | `faces/folio/` | [faces/folio/preview.html](faces/folio/preview.html) |

Build all 23 (checks + strict `-l 3` compile + signed `.iq`/`.prg` in `bin/`):

    ./tools/build-all.sh

## Build (single face)
Install the Connect IQ SDK, the `fenix847mm` device files (recommended: via the official SDK
Manager with your Garmin account; headless alternative without login: extract only `./fenix847mm`
from the community CI bundle at `https://github.com/DuckSoft/setup-connectiq-actions`), and a Java
runtime (11+, recommended 17/21), then:

    ./tools/build.sh   # runs checks + builds signed bin/Vesper.iq and bin/Vesper.prg

Or manually:

    monkeyc -e -r -f monkey.jungle -o bin/Vesper.iq -y ~/.garmin-keys/developer_key.der -w
    monkeyc -r -d fenix847mm -f monkey.jungle -o bin/Vesper.prg -y ~/.garmin-keys/developer_key.der -w
    connectiq   # start the simulator, then:
    monkeydo bin/Vesper.prg fenix847mm

`tools/build.sh` respects `GARMIN_KEY`, `DEVICE`, `OUT_DIR`, `MONKEYC`, `SKIP_CHECKS=1`, and `DEBUG=1`.
`fenix847mm` is Garmin's device id for the fenix 8 47mm *and* 51mm AMOLED (454x454);
there is no separate 51mm id. Keep the developer key outside the repo.

## Install on the watch
Connect the watch by USB and copy `bin/Vesper.prg` into `GARMIN/APPS/` on the watch
(on macOS use Garmin Express or OpenMTP / Android File Transfer, since the fenix 8 uses MTP).
Unplug, then pick Vesper under Watch Face on the watch.

Add more devices in manifest.xml `<iq:products>`.

## Checks

No SDK or network is needed for these, and CI runs both on every push and pull request:

    python3 tools/check_resources.py   # every @Strings/@Drawables/@Properties reference resolves
    python3 tools/gen_settings.py      # regenerate settings, then commit the diff

The settings XML in `resources/` is generated from `tools/gen_settings.py`; editing it by hand
makes the second check fail. Building and signing still need the Connect IQ SDK (see above), so
CI does not compile the face.

## License

Vesper is released under the [MIT license](LICENSE). The Garmin Connect IQ SDK, its APIs and the
device names are Garmin's; this watchface is an independent project and is not affiliated with Garmin.

## Security

See [SECURITY.md](SECURITY.md) for how to report a vulnerability and which secrets this project stores.

## Documentation

[Preview](docs/preview.html) · [Collection](docs/COLLECTION.md) · [Mosaic Flagship](docs/MOSAIC.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md) · [Publishing](docs/PUBLISHING.md)
