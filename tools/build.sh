#!/usr/bin/env bash
set -euo pipefail

# Build and sign Halo Pulse (.iq for Connect IQ Developer Portal, .prg for USB sideload).
# Usage:
#   tools/build.sh
#
# Optional environment variables:
#   GARMIN_KEY   Path to PKCS#8 DER RSA-4096 developer key (default: ~/.garmin-keys/developer_key.der)
#   DEVICE       Target device id for the .prg build (default: fenix847mm)
#   OUT_DIR      Output directory (default: bin)
#   MONKEYC      Path to monkeyc compiler (default: monkeyc on PATH or ~/.local/bin/monkeyc)
#   SKIP_CHECKS  Set to 1 to skip resource/settings checks
#   DEBUG        Set to 1 to omit -r (keep debug symbols in .prg)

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
        echo "ERROR: monkeyc not found. Install the Connect IQ SDK and add its bin/ to PATH (or set MONKEYC)." >&2
        exit 1
    fi
fi

if [[ "${SKIP_CHECKS:-0}" != "1" ]]; then
    echo "==> Checking resources and generated settings..."
    python3 tools/check_resources.py
    python3 tools/gen_settings.py
    git diff --exit-code resources/properties resources/settings resources/strings
fi

if [[ ! -f "$GARMIN_KEY" ]]; then
    echo "ERROR: Developer key not found at: $GARMIN_KEY" >&2
    cat >&2 <<'EOF'
Generate a local 4096-bit PKCS#8 DER key (keep it outside the repo and back it up safely):
  mkdir -p ~/.garmin-keys && chmod 700 ~/.garmin-keys
  openssl genrsa -out /tmp/developer_key.pem 4096
  openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/developer_key.pem -out ~/.garmin-keys/developer_key.der -nocrypt
  chmod 600 ~/.garmin-keys/developer_key.der && rm -f /tmp/developer_key.pem
EOF
    exit 1
fi

# Verify that the Connect IQ device definition folder exists before invoking monkeyc.
DEVICES_DIR_LINUX="$HOME/.Garmin/ConnectIQ/Devices"
DEVICES_DIR_MAC="$HOME/Library/Application Support/Garmin/ConnectIQ/Devices"
if [[ ! -d "$DEVICES_DIR_LINUX/$DEVICE" && ! -d "$DEVICES_DIR_MAC/$DEVICE" ]]; then
    echo "ERROR: Device definition '$DEVICE' is not installed locally." >&2
    cat >&2 <<EOF
Expected one of:
  $DEVICES_DIR_LINUX/$DEVICE
  $DEVICES_DIR_MAC/$DEVICE

Garmin distributes device files officially through SDK Manager (requires Garmin login):
  1. Official SDK Manager (GUI): https://developer.garmin.com/connect-iq/sdk/
     Log in, accept the license, and install device "fenix 8 - 47mm / 51mm AMOLED" ($DEVICE).
  2. Headless CLI (official account): https://github.com/lindell/connect-iq-sdk-manager-cli
     connect-iq-sdk-manager agreement view
     connect-iq-sdk-manager agreement accept
     connect-iq-sdk-manager login
     connect-iq-sdk-manager device download --manifest=manifest.xml
  3. Headless community CI bundle (no login; unofficial export from SDK Manager):
     https://github.com/DuckSoft/setup-connectiq-actions (extract only ./$DEVICE from devices.tar.gz)
  4. Or copy ~/.Garmin/ConnectIQ/Devices/$DEVICE from a machine where SDK Manager already installed it.
EOF
    exit 2
fi

mkdir -p "$OUT_DIR"

echo "==> Using compiler: $MONKEYC"
"$MONKEYC" --version

IQ_OUT="$OUT_DIR/HaloPulse.iq"
PRG_OUT="$OUT_DIR/HaloPulse.prg"

PRG_FLAGS=(-d "$DEVICE" -f monkey.jungle -o "$PRG_OUT" -y "$GARMIN_KEY" -w)
if [[ "${DEBUG:-0}" != "1" ]]; then
    PRG_FLAGS=(-r "${PRG_FLAGS[@]}")
fi

echo "==> Building release package: $IQ_OUT"
"$MONKEYC" -e -r -f monkey.jungle -o "$IQ_OUT" -y "$GARMIN_KEY" -w

echo "==> Building watch sideload file: $PRG_OUT"
"$MONKEYC" "${PRG_FLAGS[@]}"

echo "==> Done:"
ls -lh "$IQ_OUT" "$PRG_OUT"
