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

## 1. Bouwen en tekenen (alle 4 faces)
Deze repo bevat een reeks van **4 zelfstandige wijzerplaten**, elk met een eigen unieke app-ID maar getekend met **dezelfde** developer key (`~/.garmin-keys/developer_key.der`):

| Face | Stijl | App-ID | Bronmap | Artefacten |
| --- | --- | --- | --- | --- |
| **Vesper** | Ring-stijl: 6 bogen + 3 ronde widgets | `4063ba0e-07e1-4037-a2e1-56b8397c8a29` | `.` (root) | `bin/Vesper.iq` / `.prg` |
| **Solstice** | Minimalistisch analoog-digitaal + zonboog | `3c7fdaea-5e0d-4162-a90b-3b846d3e9500` | `faces/solstice/` | `bin/Solstice.iq` / `.prg` |
| **Meridian** | Typografisch gestapeld digitaal + balken | `34c945a5-8a60-44fc-8d7e-96f6945b3ca3` | `faces/meridian/` | `bin/Meridian.iq` / `.prg` |
| **Atlas** | Modulair 2×2-raster, geen bogen/cirkels | `9d5379bb-b059-45fd-b12c-f2eb97d0aed4` | `faces/atlas/` | `bin/Atlas.iq` / `.prg` |

Alle vier controleren (resources + settings-drift) en strikt (`-l 3`) bouwen in één commando:
```bash
./tools/build-all.sh
```
Of alleen Vesper:
```bash
./tools/build.sh
```
Je kunt ook een enkele face meegeven: `./tools/build-all.sh solstice` (`vesper`, `solstice`, `meridian`, `atlas`).
Settings voor de 3 nieuwe faces worden gegenereerd met `python3 tools/gen_face_settings.py` en gecontroleerd met `python3 tools/check_face_resources.py faces/<naam>`.

Je kunt desgewenst env-vars meegeven: `GARMIN_KEY=/pad/naar/key.der`, `DEVICE=fenix847mm`, `OUT_DIR=bin`, `MONKEYC=/pad/naar/monkeyc`, `DEBUG=1` (houd debug-symbolen in `.prg`).

Handmatige commando's:
```bash
monkeyc -e -r -f monkey.jungle -o bin/Vesper.iq -y ~/.garmin-keys/developer_key.der -w
monkeyc -r -d fenix847mm -f monkey.jungle -o bin/Vesper.prg -y ~/.garmin-keys/developer_key.der -w
```

> **Let op (headless Linux):**
> - De Connect IQ SDK-zip is publiek te downloaden. Voor het `fenix847mm`-deviceprofiel is een Garmin-login **niet strikt noodzakelijk** als je het community CI-bundle van `DuckSoft/setup-connectiq-actions` gebruikt; de officiële SDK Manager (met login) blijft wel de aanbevolen bron. Zonder enig `fenix847mm`-profiel stopt `monkeyc` met `ERROR: Invalid device id specified: 'fenix847mm'.`
> - De Connect IQ `simulator` heeft desktopbibliotheken nodig (o.a. `libgtk-3`, `libX11`, `libfreetype`, `libsecret-1`). In een minimale server/container zonder GUI draait alleen de compiler (`monkeyc`); een echte simulator-capture maak je op een desktop.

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

## Updates
- Teken elke update met **dezelfde** developer key (`~/.garmin-keys/developer_key.der`). Met een andere key wordt het een nieuwe app.
- Verhoog het versienummer in het developer portal en upload een nieuwe `bin/Vesper.iq` bij dezelfde app.
- **Unieke app-ID (`manifest.xml`):** de app-ID in `<iq:application id="...">` moet uniek zijn per app. Krijg je bij uploaden `"The manifest app ID is already in use by another app"`, genereer dan een nieuwe UUID (bijv. `python3 -c "import uuid; print(uuid.uuid4())"`), vervang het `id`-attribuut in `manifest.xml` en bouw opnieuw.
- **Van Beta App naar publiek:** Garmin geeft bij **Beta App** aan dat je voor een latere publieke publicatie opnieuw moet uploaden met wéér een andere app-ID in `manifest.xml`; de developer key (`~/.garmin-keys/developer_key.der`) blijft daarbij wél hetzelfde.

## Nooit committen
De developer key (`*.der`, `developer_key*`) en de gebouwde `.iq`/`.prg`-bestanden horen niet in git. `.gitignore` sluit ze al uit. Maak een veilige back-up van de key buiten deze repository.
