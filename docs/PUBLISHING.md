# Vesper publiceren (privé beta)

## 0. Eenmalige voorbereiding
1. **Java-runtime (11+, aanbevolen 17 of 21) en Connect IQ SDK** installeren (buiten de repo, bijv. in `~/.garmin-sdk/` met wrappers in `~/.local/bin/`).
   - SDK-overzicht: <https://developer.garmin.com/connect-iq/sdk/>
   - SDK-manifest (directe Linux-zips): <https://developer.garmin.com/downloads/connect-iq/sdks/sdks.json>
2. **Device-bestanden voor `fenix847mm` installeren** (in `~/.Garmin/ConnectIQ/Devices/fenix847mm`; op macOS: `~/Library/Application Support/Garmin/ConnectIQ/Devices/fenix847mm`; `fenix847mm` dekt zowel 47mm als 51mm AMOLED):
   - *Officiële bron (aanbevolen, met Garmin-login)*: open de officiële **Connect IQ SDK Manager**, log in en installeer **fēnix 8 - 47mm / 51mm AMOLED**.
   - *Headless CLI (met eigen Garmin-login)*: gebruik `connect-iq-sdk-manager-cli` (<https://github.com/lindell/connect-iq-sdk-manager-cli>):
     ```bash
     connect-iq-sdk-manager agreement view
     connect-iq-sdk-manager agreement accept
     connect-iq-sdk-manager login
     connect-iq-sdk-manager device download --manifest=manifest.xml
     ```
   - *Headless CI-bundle (zonder Garmin-login, community-bron)*: pak alléén `./fenix847mm` uit `devices.tar.gz` van <https://github.com/DuckSoft/setup-connectiq-actions> (door de maintainer uit SDK Manager geëxporteerd) uit naar `~/.Garmin/ConnectIQ/Devices/fenix847mm`. Let op: dit is een onofficiële community-export; de officiële SDK Manager blijft de aanbevolen bron voor toekomstige updates.
   - *Alternatief*: kopieer `~/.Garmin/ConnectIQ/Devices/fenix847mm` vanaf een andere machine waarop de SDK Manager dit device al heeft gedownload.
3. **Developer key aanmaken** (eenmalig, lokaal — geen Garmin-account of e-mailadres nodig):
   ```bash
   mkdir -p ~/.garmin-keys && chmod 700 ~/.garmin-keys
   openssl genrsa -out /tmp/developer_key.pem 4096
   openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/developer_key.pem -out ~/.garmin-keys/developer_key.der -nocrypt
   chmod 600 ~/.garmin-keys/developer_key.der && rm -f /tmp/developer_key.pem
   ```
   Maak direct een veilige **back-up** van `~/.garmin-keys/developer_key.der` (buiten git!).

## 1. Bouwen en tekenen (alle 23 faces)
Deze repo bevat een collectie van **23 zelfstandige wijzerplaten**, elk met een eigen unieke app-ID maar getekend met **dezelfde** developer key (`~/.garmin-keys/developer_key.der`). **Lumen**, **Helio** en **Eclipse** zijn verwijderd. Zie [COLLECTION.md](COLLECTION.md) en [MOSAIC.md](MOSAIC.md) voor het volledige overzicht en ontwerp-DNA.

> **Verse app-ID's (31 december 2026):** de bestaande 18 faces hebben nieuwe app-ID's gekregen; alle builds zijn opnieuw gesigneerd met de huidige lokale developer key (`~/.garmin-keys/developer_key.der`). De 5 Premium Top faces behouden hun app-ID's en builds uit de vorige ronde. Upload de vernieuwde faces als nieuwe apps (Version 1, Beta App niet aangevinkt); zie [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md) per face.
>
> **Nieuwe Premium Collection flagships (v1 — Onyx, Prisma, Terranova, Velocita):** Vier verkoopwaardige flagship-wijzerplaten (`minApiLevel="5.1.0"`) met de volledige interactieve stack: native fēnix 8 on-watch wijzerplaat-editor (`resources/configs/watchface.xml`), elk 5 duidelijk onderscheidende stijlen incl. een geverifieerde Full AMOLED Black `#000000`-stijl, 5–6 aanpasbare complicatie-vlakken (waaronder een `allowAny` kroonvlak voor third-party complicaties), 16 gelabelde accentkleuren, 10 datakleuren, officiële **Hold-to-Launch** (`WatchFaceDelegate.onPress` + `Complications.exitTo`), vloeiende 15 fps High-Power animaties en een burn-in-veilige 0-px-diff Always-On modus. Uploadpakket: `upload/Premium-Collection-Upload.zip`.
>
> **Flagship Vesper (v1):** Vesper is herbouwd als flagship met native on-watch editor (API 5.1.0): 5 stijlen incl. geverifieerde Full AMOLED Black `#000000`, 6 complicatietegels (slot 1 `allowAny`), 16 accentkleuren, 10 datakleuren, Hold-to-Launch en vloeiende 15 fps beweging. Upload als nieuwe app (Version 1, Beta App niet aangevinkt) met de verse app-ID hierboven; de vorige v2-build is daarmee vervangen.
>
> **Flagship Mosaic (v1):** **Mosaic** (`minApiLevel="5.1.0"`) biedt 7 on-watch stijlen (4 architecturale stijlen + 3 Full AMOLED Black `#000000` varianten), 6 complicatie-vlakken, 18 accentkleuren, 12 datakleuren en Hold-to-Launch.
>
> **Tweede versie (v2 — Analoog & Digitaal op alle 13 faces):** Alle **13 losse v2-faces** bieden een expliciete keuze tussen **Analog** en **Digital** (`Settings - Dial style`). De 11 eerder digitale faces hebben een eigen analoge standaard en behouden Digitaal; **Solstice** en **Chrono** behouden hun analoge standaard en voegen een volwaardige digitale modus toe. **Mosaic**, **Onyx**, **Prisma**, **Terranova** en **Velocita** hebben native analoge en digitale stijlen direct op het horloge.
>
> **Premium Top Faces (v1 — Focal, Kintsugi, Deck, Trace, Folio):** Vijf nieuwe boutique API 5.1.0 watchfaces met elk 5 stijlen incl. geverifieerde Full AMOLED Black `#000000`, 5-6 complicatieslots (slot 1 `allowAny`), 16 accentkleuren, 10 datakleuren, Hold-to-Launch en eigen animatiekarakter (levende iris, gouden naden, VU-naalden, stroomlus, pagina-zet). Uploadpakket: `upload/Premium-Top-Upload.zip`.
>
> **Leesbaarheidsronde 454×454 AMOLED (alle 23 faces):** Alle secundaire labels/eenheden, datawaarden, iconen, contrasten (ook op `#000000` AMOLED en lichte thema's) en marges zijn vergroot en verduidelijkt voor optimale afleesbaarheid op het echte fēnix 8-scherm, met behoud van eigen stijl, animaties, AOD en interactiviteit.

| Face | Versie | Stijl | App-ID | Bronmap | Artefacten |
| --- | --- | --- | --- | --- | --- |
| **Vesper** | v1 | Flagship (API 5.1.0): 5 stijlen (Hybrid analoog standaard, Digital Hero, Analog Dress, Minimal, AMOLED Black Hybrid `#000000`), 6 Hold-to-Launch tegels, 16+10 kleuren | `4f5861d4-5c77-42f6-8928-e4de12089b5e` | `.` (root) | `bin/Vesper.iq` / `.prg` |
| **Solstice** | v2 | Minimalistisch + zonboog: analoog standaard + digitale modus | `6e0b827d-4714-4380-befa-3f6d5571aee9` | `faces/solstice/` | `bin/Solstice.iq` / `.prg` |
| **Meridian** | v2 | Typografisch 12/3/6/9 analoog + balken (digitaal behouden) | `ad360097-7650-4fff-85fa-e77e3ac58596` | `faces/meridian/` | `bin/Meridian.iq` / `.prg` |
| **Atlas** | v2 | Vierkant tactisch analoog in 2×2-raster (digitaal behouden) | `beffbd18-1e50-44cb-9a08-222e553aa8b8` | `faces/atlas/` | `bin/Atlas.iq` / `.prg` |
| **Aurora** | v2 | Noorderlicht + Arctische fjord + speerwijzers (digitaal behouden) | `8a162d2d-fa3c-4f17-9582-5bf5ebf17057` | `faces/aurora/` | `bin/Aurora.iq` / `.prg` |
| **Pulse** | v2 | Klinische spuitwijzers + ECG + 3 balkkolommen (digitaal behouden) | `828a9cb2-9dfc-47a1-ba28-01f68fcace96` | `faces/pulse/` | `bin/Pulse.iq` / `.prg` |
| **Tempo** | v2 | Motorsport toerenteller analoog + F1 RPM-balk (digitaal behouden) | `a5039f72-c0e8-40eb-aa28-77aeb6881234` | `faces/tempo/` | `bin/Tempo.iq` / `.prg` |
| **Chrono** | v2 | Klassieke emaille / panda chronograaf: analoog standaard + digitale chronoscoop | `dfce4c60-49d8-44c1-84ae-ea2d05b40501` | `faces/chrono/` | `bin/Chrono.iq` / `.prg` |
| **Duo** | v2 | Tweekleurige 24u dag/nacht GMT analoog + Solari (digitaal behouden) | `25cd2380-f0a1-4a2c-9bf4-2c73261eb2ca` | `faces/duo/` | `bin/Duo.iq` / `.prg` |
| **Vantage** | v2 | Broad-arrow tactisch analoog + HUD-kompasband (digitaal behouden) | `c8ff60f6-3672-42b1-9c3b-746e04256324` | `faces/vantage/` | `bin/Vantage.iq` / `.prg` |
| **Tide** | v2 | Kustgolven + nautische bladwijzers (digitaal behouden) | `b6d91827-ce32-4606-9201-747b6e3f1ff9` | `faces/tide/` | `bin/Tide.iq` / `.prg` |
| **Luna** | v2 | Hemelkaart met kratermaan + Breguet-wijzers (digitaal behouden) | `c7b99beb-c459-4c48-8dac-38583137f66d` | `faces/luna/` | `bin/Luna.iq` / `.prg` |
| **Ember** | v2 | Retro ana-digi LCD / VFD + 7-seg seconden (digitaal behouden) | `47cb72ca-7d36-4832-9e77-73a87a86d276` | `faces/ember/` | `bin/Ember.iq` / `.prg` |
| **Mosaic** | v1 | Flagship: 7 on-watch stijlen (incl. 3 Full AMOLED Black), 18+12 kleuren, 6 Hold-to-Launch vlakken | `d962e800-b12b-47e7-ab97-ff3058558c5a` | `faces/mosaic/` | `bin/Mosaic.iq` / `.prg` |
| **Onyx** | v1 | Premium flagship: haute horlogerie obsidiaan/keramiek, open-heart tourbillon, 5 stijlen (incl. `#000000`), 16+10 kleuren, 5 Hold-to-Launch registers | `ba5e2401-528e-4c94-a297-25d5cf10ed53` | `faces/onyx/` | `bin/Onyx.iq` / `.prg` |
| **Prisma** | v1 | Premium flagship: kinetisch glas & prismalichtgolven, 5 stijlen (incl. `#000000`), 16+10 kleuren, 6 Hold-to-Launch kristalvlakken | `b7651515-ff72-4485-8b79-2931a900a417` | `faces/prisma/` | `bin/Prisma.iq` / `.prg` |
| **Terranova** | v1 | Premium flagship: luxe expeditie, topografie & 360° kompas, 5 stijlen (incl. `#000000`), 16+10 kleuren, 5 Hold-to-Launch vakken | `fd7f25aa-0d0c-4d2d-a9d4-00f4a2c95816` | `faces/terranova/` | `bin/Terranova.iq` / `.prg` |
| **Velocita** | v1 | Premium flagship: motorsport/luchtvaart cockpit, toerenteller & RPM shift-LED's, 5 stijlen (incl. `#000000`), 16+10 kleuren, 6 Hold-to-Launch pods | `caab9662-45ee-4eb1-bbd3-53f6cd30942a` | `faces/velocita/` | `bin/Velocita.iq` / `.prg` |
| **Focal** | v1 | Premium Top: optica & diafragma-lens, levende iris, 5 stijlen (incl. `#000000`), 16+10 kleuren, 5 sector-pods | `eb83756b-b302-4b59-a3cb-188375ac29f2` | `faces/focal/` | `bin/Focal.iq` / `.prg` |
| **Kintsugi** | v1 | Premium Top: urushi-lak & gouden naden, zegel + 4 scherven, 5 stijlen (incl. `#000000`), 16+10 kleuren | `009e2b69-2dc3-4b2f-8c4e-8fb5a145c875` | `faces/kintsugi/` | `bin/Kintsugi.iq` / `.prg` |
| **Deck** | v1 | Premium Top: hi-fi rack, VU-naalden & tellerband, 5 stijlen (incl. `#000000`), 16+10 kleuren, 6 slots | `9d174b57-1b6b-462c-a0b1-9c4d44f8132c` | `faces/deck/` | `bin/Deck.iq` / `.prg` |
| **Trace** | v1 | Premium Top: printplaat-routing, chip & stroomlus, 5 stijlen (incl. `#000000`), 16+10 kleuren, 6 pads | `b25afda6-95aa-470e-a4f1-65eae5ee76cd` | `faces/trace/` | `bin/Trace.iq` / `.prg` |
| **Folio** | v1 | Premium Top: letterpress-almanak op beenwit papier, dubbele paletten, 5 stijlen (incl. `#000000`), 16+10 kleuren, 5 slots | `438fbe84-6bd2-4656-a643-b33d21e4646b` | `faces/folio/` | `bin/Folio.iq` / `.prg` |

Alle 18 controleren (resources + settings-drift) en strikt (`-l 3`) bouwen in één commando:
```bash
./tools/build-all.sh
```
Of alleen Vesper:
```bash
./tools/build.sh
```
Je kunt ook een enkele face meegeven: `./tools/build-all.sh onyx` (elk van de 18 slugs).
Settings voor de 22 faces onder `faces/` worden gegenereerd met `python3 tools/gen_face_settings.py` (met JSON-specs voor Onyx, Prisma, Terranova, Velocita, Focal, Kintsugi, Deck, Trace en Folio in `tools/face_specs/<slug>.json`) en gecontroleerd met `python3 tools/check_face_resources.py faces/<naam>` (inclusief structurele controle van `resources/configs/watchface.xml`).

Je kunt desgewenst env-vars meegeven: `GARMIN_KEY=/pad/naar/key.der`, `DEVICE=fenix847mm`, `OUT_DIR=bin`, `MONKEYC=/pad/naar/monkeyc`, `DEBUG=1` (houd debug-symbolen in `.prg`).

Handmatige commando's:
```bash
monkeyc -e -r -f monkey.jungle -o bin/Vesper.iq -y ~/.garmin-keys/developer_key.der -w
monkeyc -r -d fenix847mm -f monkey.jungle -o bin/Vesper.prg -y ~/.garmin-keys/developer_key.der -w
```

> **Let op (headless Linux):**
> - De Connect IQ SDK-zip is publiek te downloaden. Voor het `fenix847mm`-deviceprofiel is een Garmin-login **niet strikt noodzakelijk** als je het community CI-bundle van `DuckSoft/setup-connectiq-actions` gebruikt; de officiële SDK Manager (met login) blijft wel de aanbevolen bron. Zonder enig `fenix847mm`-profiel stopt `monkeyc` met `ERROR: Invalid device id specified: 'fenix847mm'.`
> - De Connect IQ `simulator` heeft desktopbibliotheken nodig (o.a. `libgtk-3`, `libX11`, `libfreetype`, `libsecret-1`, `libwebkit2gtk-4.1`). Zonder root kun je die draaien via een userspace-sysroot + `Xvfb` (zie hieronder).

### Headless simulator op Linux (zonder root)
Op Debian 13 (trixie) zonder root werkt de Connect IQ 9.3.1 `simulator` volledig headless met alle benodigde bestanden **buiten de repo**:

1. **Userspace-sysroot (`~/.garmin-sdk/sysroot/`):** download de ontbrekende `.deb`-pakketten (GTK3, X11, WebKit2GTK 4.1, `libsecret-1-0`, `libusb-1.0-0`, `libjpeg62-turbo`, `xvfb`, `xauth`, `xdotool`, `x11-utils`, `x11-apps`, `x11-xkb-utils`, `fonts-dejavu-core`, `fonts-roboto-unhinted`, `gsettings-desktop-schemas`, `dbus`, enz.) via een eigen `APT_CONFIG` (state/cache/lists in `/tmp/opencode/apt`, met `cp /var/lib/dpkg/status`) en `apt-get download` / `apt-get -d install --no-install-recommends`, en pak ze uit met `dpkg-deb -x <deb> ~/.garmin-sdk/sysroot`.
2. **Drie SDK 9.3.1 / Debian 13 fixes (binnen `~/.garmin-sdk/sysroot/` en `~/.Garmin/ConnectIQ/Fonts/`):**
   - `libjpeg.so.8`: symlink naar `libjpeg.so.62.3.0` (Debian trixie levert `libjpeg62-turbo`; `simulator` heeft `DT_NEEDED: libjpeg.so.8`).
   - **Symboolbotsing (`DF_SYMBOLIC`):** de Linux `simulator`-binary exporteert per ongeluk eigen statisch gelinkte FreeType-, libpng- en libjpeg-symbolen (73/246/113 overlap), wat segfaults veroorzaakt in `TT_New_Context()`. Zet daarom `DT_FLAGS |= 0x2` (`DF_SYMBOLIC`) op `~/.garmin-sdk/sysroot/usr/lib/x86_64-linux-gnu/{libfreetype.so.6,libpng16.so.16,libjpeg.so.62}` (het originele `simulator`-bestand blijft ongewijzigd).
   - **Systeemfonts (`~/.Garmin/ConnectIQ/Fonts/`):** zonder officiële SDK Manager is deze map leeg en segfaultet de VM bij `getVectorFont()`. Kopieer `RobotoCondensed-{Regular,Bold}.ttf` en `Roboto-{Regular,Medium,Italic,Bold}.ttf` uit Debian's `fonts-roboto-unhinted` daarheen (plus symlinks voor `Roboto-Medium-Outdoor.ttf`, `Bionic_Bold.ttf` en `Bionic_Medium.ttf`).
   - **Caches & `Xvfb`:** compileer GSettings-schemas (`glib-compile-schemas`), genereer `etc/gdk-pixbuf-2.0/loaders.cache` (`gdk-pixbuf-query-loaders`), configureer `etc/fonts/local.conf` + `fc-cache`, en relocate in een kopie `Xvfb-local` de hardcoded `/usr/bin` → `/tmp/xk` (symlink naar `sysroot/usr/bin/xkbcomp`) en `/var/lib/xkb/` → `/tmp/xk/km/`.
3. **Wrappers buiten de repo:** `~/.garmin-sdk/sysroot-env.sh` exporteert `LD_LIBRARY_PATH`, `XDG_DATA_DIRS`, `GSETTINGS_SCHEMA_DIR`, `GDK_PIXBUF_MODULE*`, `GIO_MODULE_DIR`, `FONTCONFIG_*`, `XKB_CONFIG_ROOT`, `XDG_RUNTIME_DIR`, `LIBGL_ALWAYS_SOFTWARE=1`, `GIO_USE_PROXY_RESOLVER=dummy`, `GDK_BACKEND=x11`, `NO_AT_BRIDGE=1`, `WEBKIT_DISABLE_COMPOSITING_MODE=1` en `DISPLAY=:99`. `~/.local/bin/start-ciq-sim` is een idempotente starter voor `Xvfb-local` (maakt `/tmp/opencode/xvfb-fb`, `/tmp/opencode/xdg-runtime` en `/tmp/xk/km` aan, herstelt de `xkbcomp`-symlink zo nodig, geeft alle XKB/fbdir-vlaggen mee en wacht tot `:99` reageert). `~/.local/bin/connectiq` en `~/.local/bin/monkeydo` sourcen `sysroot-env.sh`; `connectiq` roept `start-ciq-sim` automatisch aan op `:99` (uit te zetten met `CIQ_AUTO_START_XVFB=0`).
4. **Starten en testen:**
   ```bash
   . "$HOME/.garmin-sdk/sysroot-env.sh"
   start-ciq-sim
   "$HOME/.local/bin/connectiq" &
   sleep 3
   "$HOME/.local/bin/monkeydo" bin/Solstice.prg fenix847mm   # idem voor Meridian.prg, Atlas.prg
   ```
   Handmatig zonder `start-ciq-sim` (let op `-nolisten tcp`, `-xkbdir` en `-fbdir` + `mkdir -p` — zonder `-xkbdir` faalt XKB):
   ```bash
   . "$HOME/.garmin-sdk/sysroot-env.sh"
   mkdir -p /tmp/opencode/xvfb-fb /tmp/opencode/xdg-runtime /tmp/xk/km
   "$CIQ_SYSROOT/usr/bin/Xvfb-local" :99 -screen 0 1280x1024x24 -nolisten tcp -noreset -extension GLX -ac -xkbdir "$CIQ_SYSROOT/usr/share/X11/xkb" -fbdir /tmp/opencode/xvfb-fb &
   "$HOME/.local/bin/connectiq" &
   sleep 3
   "$HOME/.local/bin/monkeydo" bin/Solstice.prg fenix847mm
   ```
   Frames kun je headless vastleggen met `xwd -id <WID> -silent` (of `-root`) en Always-On omschakelen via **Settings → Display Mode → Always-On** in het simulator-venster.

## 2. Vandaag uploaden — checklist (privé beta)
Voor alle kant-en-klare invulvelden van Step 2 (titel, beschrijving, categorie, ja/nee-keuzes) en de bijbehorende afbeeldingen: zie [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md) en `docs/assets/`.

- [ ] `bin/Vesper.iq` gebouwd en getekend met `~/.garmin-keys/developer_key.der` (niet leeg).
- [ ] Hero, cover en screenshots klaar in `docs/assets/` (`vesper-hero-1440x720.png`, `vesper-cover-500x500.png`, `vesper-screen-01.png` t/m `03.png`). **Let op:** dit zijn canvas-renders uit `docs/preview.html`; vervang bij voorkeur voor een publieke release door echte captures uit de Connect IQ simulator (**File > Save Screen Capture**).
- [ ] Inloggen op <https://apps-developer.garmin.com> (of direct <https://apps-developer.garmin.com/en-US/developer/dashboard>) met je Garmin-account en de developer-voorwaarden accepteren.
- [ ] Klik **Upload an App** en selecteer `bin/Vesper.iq`.
- [ ] Kies als type **Watch Face**.
- [ ] Vink **Beta App** aan (privé, alleen bereikbaar via de beta-link, wordt niet gereviewd).
- [ ] Vul alle velden uit [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md) in (titel `Vesper`, versienummer `1`, beschrijving, categorie `Utility`, afbeeldingen).
- [ ] Sla op en dien in; kopieer de beta-link.

## 3. Installeren op het horloge
1. Open de beta-link op je telefoon.
2. Installeer de watchface via de **Connect IQ Store**-app.
3. Synchroniseer het horloge.

> **Let op:** installeren gaat via de **Connect IQ Store**-app. Werkt de beta-link niet? Sluit de fenix 8 via USB aan en kopieer `bin/Vesper.prg` naar `GARMIN/APPS/` op het horloge (op macOS via Garmin Express, OpenMTP of Android File Transfer, omdat de fenix 8 MTP gebruikt). Koppel los en kies **Vesper** bij de wijzerplaten op het horloge.

## 4. Instellingen
Je wijzigt de kleuren, maten en velden in de **Garmin Connect**-app onder Apparaat > Wijzerplaten > Vesper > Instellingen (of in de Connect IQ-app).

## Updates (v2-updateflow)
- Teken elke update met **dezelfde** developer key (`~/.garmin-keys/developer_key.der`) en behoud exact **dezelfde app-ID** uit `manifest.xml`. Met een andere key wordt het een nieuwe app.
- Open in het Garmin Connect IQ Developer Portal de bestaande app, klik **Upload New Version**, selecteer de nieuwe `<Naam>.iq` uit `upload/` (of `upload/Vesper-Collection-v2-Upload.zip`), zet **App Version** op **`2`** (voor alle 13 v2-faces inclusief **Solstice** en **Chrono**), houd **Beta App** aangevinkt, en plak de v2-velden (*Description*, *What's New*, afbeeldingen) uit [UPLOAD_FIELDS.md](UPLOAD_FIELDS.md). Let op: het Garmin-portaal weigert `<` en `>` in Description en What's New; gebruik daarom `Settings - Dial style`.
- **Van Beta App naar publiek:** Garmin geeft bij **Beta App** aan dat je voor een latere publieke publicatie opnieuw moet uploaden met wéér een andere app-ID in `manifest.xml`; de developer key (`~/.garmin-keys/developer_key.der`) blijft daarbij wél hetzelfde.

## Nooit committen
De developer key (`*.der`, `developer_key*`) en de gebouwde `.iq`/`.prg`-bestanden horen niet in git. `.gitignore` sluit ze al uit. Maak een veilige back-up van de key buiten deze repository.
