#!/usr/bin/env bash
# install.sh — Installs ccminer-soteria as a HiveOS custom miner
# Run from inside the cloned/extracted wrapper directory.
#
#   chmod +x install.sh && ./install.sh

set -euo pipefail

REPO="Soteria-Network/ccminer-soterg"
MINER_DIR="/hive/miners/custom/ccminer-soteria"
ASSET_PATTERN="ccminer-soteria-cuda13.zip"
API_URL="https://api.github.com/repos/$REPO/releases/latest"

echo "=================================================="
echo "  ccminer-soteria HiveOS Installer"
echo "=================================================="
echo

# ── Check running on HiveOS ─────────────────────────────────────────────────
if [[ ! -d "/hive" ]]; then
    echo "[WARN] /hive directory not found. Are you running this on HiveOS?"
    read -rp "Continue anyway? [y/N] " cont
    [[ "${cont,,}" != "y" ]] && exit 1
fi

mkdir -p "$MINER_DIR"

# ── Copy wrapper scripts ─────────────────────────────────────────────────────
echo "Copying HiveOS wrapper scripts …"
cp h-manifest.conf h-config.sh h-run.sh h-stats.sh h-update.sh "$MINER_DIR/"
chmod +x "$MINER_DIR/h-config.sh" \
         "$MINER_DIR/h-run.sh"    \
         "$MINER_DIR/h-stats.sh"  \
         "$MINER_DIR/h-update.sh"

# ── Download latest binary from GitHub ──────────────────────────────────────
echo "Fetching latest release from GitHub …"
RELEASE_JSON=$(curl -fsSL "$API_URL")
LATEST_VERSION=$(echo "$RELEASE_JSON" | grep '"tag_name"' | head -1 | grep -Eo 'v?[0-9]+\.[0-9]+\.[0-9]+')
LATEST_VERSION="${LATEST_VERSION#v}"

DOWNLOAD_URL=$(echo "$RELEASE_JSON" \
    | grep '"browser_download_url"' \
    | grep "$ASSET_PATTERN" \
    | head -1 \
    | grep -Eo 'https://[^"]+')

if [[ -z "$DOWNLOAD_URL" ]]; then
    DOWNLOAD_URL=$(echo "$RELEASE_JSON" \
        | grep '"browser_download_url"' \
        | grep -i 'linux\|cuda' \
        | grep '\.zip' \
        | head -1 \
        | grep -Eo 'https://[^"]+')
fi

if [[ -z "$DOWNLOAD_URL" ]]; then
    echo "[ERROR] Could not find Linux release asset. Install manually:"
    echo "  https://github.com/$REPO/releases"
    exit 1
fi

echo "Downloading $DOWNLOAD_URL …"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

ZIP_FILE="$TMP_DIR/miner.zip"
curl -fSL "$DOWNLOAD_URL" -o "$ZIP_FILE"
unzip -q "$ZIP_FILE" -d "$TMP_DIR/extracted"

NEW_BINARY=$(find "$TMP_DIR/extracted" -type f -name "ccminer" | head -1)
if [[ -n "$NEW_BINARY" ]]; then
    cp -f "$NEW_BINARY" "$MINER_DIR/ccminer"
    chmod +x "$MINER_DIR/ccminer"
    echo "Native binary installed."
fi

NEW_TAR=$(find "$TMP_DIR/extracted" -type f -name "miner.tar" | head -1)
if [[ -n "$NEW_TAR" ]]; then
    cp -f "$NEW_TAR" "$MINER_DIR/miner.tar"
    echo "Docker image tar installed."
fi

# ── Patch version into manifest ──────────────────────────────────────────────
sed -i "s/^CUSTOM_VERSION=.*/CUSTOM_VERSION=\"$LATEST_VERSION\"/" "$MINER_DIR/h-manifest.conf"

echo
echo "=================================================="
echo "  Installation complete!  Version: $LATEST_VERSION"
echo "=================================================="
echo
echo "Next steps:"
echo "  1. In HiveOS dashboard → Flight Sheets → Add Flight Sheet"
echo "  2. Miner = 'Custom', enter wallet & pool details."
echo "  3. In the 'Custom miner' section paste:"
echo "     Installation URL: (your raw GitHub release URL for this wrapper)"
echo "     Miner name: ccminer-soteria"
echo "     Algo: soterg"
echo "  4. Save and apply. The miner will start automatically."
echo
echo "To update later, run from the rig shell:"
echo "  /hive/miners/custom/ccminer-soteria/h-update.sh"
