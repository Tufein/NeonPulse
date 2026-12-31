#!/usr/bin/env bash
set -euo pipefail

# Build and sign all 23 watchfaces (Vesper, Solstice, Meridian, Atlas + 10 Vesper Collection faces
# + 4 Premium Collection faces: Onyx, Prisma, Terranova, Velocita
# + 5 Premium Top faces: Focal, Kintsugi, Deck, Trace, Folio) with strict -l 3 typechecking.
# Usage:
#   tools/build-all.sh              # checks + strict builds for all 18 faces
#   tools/build-all.sh mosaic       # build a single face
#
# Optional env vars: GARMIN_KEY, DEVICE, OUT_DIR, MONKEYC, SKIP_CHECKS=1

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GARMIN_KEY="${GARMIN_KEY:-$HOME/.garmin-keys/developer_key.der}"
DEVICE="${DEVICE:-fenix847mm}"
OUT_DIR="${OUT_DIR:-bin}"

if [[ -z "${MONKEYC:-}" ]]; then
    if command -v monkeyc >/dev/null 2>&1; then
        MONKEYC="$(command -v monkeyc)"
    elif [[ -x "$HOME/.local/bin/monkeyc" ]]; then
        MONKEYC="$HOME/.local/bin/monkeyc"
    else
        echo "ERROR: monkeyc not found." >&2
        exit 1
    fi
fi

if [[ ! -f "$GARMIN_KEY" ]]; then
    echo "ERROR: Developer key not found at: $GARMIN_KEY" >&2
    exit 1
fi

mkdir -p "$OUT_DIR"

build_one() {
    local slug="$1"
    local name="$2"
    local dir="$3"
    local jungle="$dir/monkey.jungle"

    echo ""
    echo "==================== $name ($dir) ===================="

    if [[ "${SKIP_CHECKS:-0}" != "1" ]]; then
        if [[ "$slug" == "vesper" ]]; then
            python3 tools/check_resources.py
            python3 tools/gen_settings.py
            git diff --exit-code resources/properties resources/settings resources/strings
        else
            python3 tools/gen_face_settings.py "$slug"
            python3 tools/check_face_resources.py "$dir"
            git diff --exit-code "$dir/resources/properties" "$dir/resources/settings" "$dir/resources/strings"
        fi
    fi

    echo "==> Building signed .iq (strict -l 3): $OUT_DIR/$name.iq"
    "$MONKEYC" -l 3 -e -r -f "$jungle" -o "$OUT_DIR/$name.iq" -y "$GARMIN_KEY" -w

    echo "==> Building signed .prg (strict -l 3): $OUT_DIR/$name.prg"
    "$MONKEYC" -l 3 -r -d "$DEVICE" -f "$jungle" -o "$OUT_DIR/$name.prg" -y "$GARMIN_KEY" -w
}

TARGETS=("$@")
if [[ ${#TARGETS[@]} -eq 0 ]]; then
    TARGETS=(vesper solstice meridian atlas aurora pulse tempo chrono duo vantage tide luna ember mosaic onyx prisma terranova velocita focal kintsugi deck trace folio)
fi

for t in "${TARGETS[@]}"; do
    case "$t" in
        vesper)   build_one vesper   Vesper   "." ;;
        solstice) build_one solstice Solstice "faces/solstice" ;;
        meridian) build_one meridian Meridian "faces/meridian" ;;
        atlas)    build_one atlas    Atlas    "faces/atlas" ;;
        aurora)   build_one aurora   Aurora   "faces/aurora" ;;
        pulse)    build_one pulse    Pulse    "faces/pulse" ;;
        tempo)    build_one tempo    Tempo    "faces/tempo" ;;
        chrono)   build_one chrono   Chrono   "faces/chrono" ;;
        duo)      build_one duo      Duo      "faces/duo" ;;
        vantage)  build_one vantage  Vantage  "faces/vantage" ;;
        tide)     build_one tide     Tide     "faces/tide" ;;
        luna)     build_one luna     Luna     "faces/luna" ;;
        ember)    build_one ember    Ember    "faces/ember" ;;
        mosaic)   build_one mosaic   Mosaic   "faces/mosaic" ;;
        onyx)      build_one onyx      Onyx      "faces/onyx" ;;
        prisma)    build_one prisma    Prisma    "faces/prisma" ;;
        terranova) build_one terranova Terranova "faces/terranova" ;;
        velocita)  build_one velocita  Velocita  "faces/velocita" ;;
        focal)     build_one focal     Focal     "faces/focal" ;;
        kintsugi)  build_one kintsugi  Kintsugi  "faces/kintsugi" ;;
        deck)      build_one deck      Deck      "faces/deck" ;;
        trace)     build_one trace     Trace     "faces/trace" ;;
        folio)     build_one folio     Folio     "faces/folio" ;;
        *)
            echo "ERROR: unknown face '$t'" >&2
            exit 1
            ;;
    esac
done

echo ""
echo "==> All requested builds succeeded:"
ls -lh "$OUT_DIR"/*.iq "$OUT_DIR"/*.prg
