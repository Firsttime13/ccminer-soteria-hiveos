#!/usr/bin/env bash
# h-update.sh — Auto-updater for ccminer-soteria HiveOS wrapper
# Checks the Soteria-Network GitHub releases API for a newer version
# and self-updates the native binary when one is found.
#
# Usage:
#   ./h-update.sh              # Check & update if newer release found
#   ./h-update.sh --force      # Re-download even if version matches
#   ./h-update.sh --check-only # Print latest version and exit

set -euo pipefail

MINER_DIR="/hive/miners/custom/ccminer-soteria"
MANIFEST="$MINER_DIR/h-manifest.conf"
REPO="Soteria-Network/ccminer-soterg"
API_URL="https://api.github.com/repos/$REPO/releases/latest"
BINARY_NAME="ccminer"
# Asset name pattern to download (Linux CUDA 13 zip)
ASSET_PATTERN="ccminer-soteria-cuda13.zip"

FORCE=false
CHECK_ONLY=false

for arg in "$@"; do
    case "$arg" in
        --force)      FORCE=true ;;
        --check-only) CHECK_ONLY=true ;;
    esac
done

# ── Read current installed version ──────────────────────────────────────────
CURRENT_VERSION="0.0.0"
if [[ -f "$MANIFEST" ]]; then
    CURRENT_VERSION=$(grep '^CUSTOM_VERSION=' "$MANIFEST" | cut -d'"' -f2)
fi

echo "=================================================="
echo "  ccminer-soteria HiveOS Auto-Updater"
echo "=================================================="
echo "  Installed version : $CURRENT_VERSION"

# ── Query GitHub releases API ────────────────────────────────────────────────
echo "  Checking GitHub for latest release …"
RELEASE_JSON=$(curl -fsSL "$API_URL" 2>/dev/null) || {
    echo "  [ERROR] Could not reach GitHub API. Skipping update."
    exit 0
}

LATEST_VERSION=$(echo "$RELEASE_JSON" | grep '"tag_name"' | head -1 | grep -Eo 'v?[0-9]+\.[0-9]+\.[0-9]+')
LATEST_VERSION="${LATEST_VERSION#v}"   # strip leading v

echo "  Latest release    : $LATEST_VERSION"

$CHECK_ONLY && exit 0

# ── Compare versions ────────────────────────────────────────────────────────
if [[ "$LATEST_VERSION" == "$CURRENT_VERSION" ]] && ! $FORCE; then
    echo "  Already up to date. Nothing to do."
    exit 0
fi

echo "  New version available: $CURRENT_VERSION → $LATEST_VERSION"
echo "  Starting update …"

# ── Find the correct download URL ───────────────────────────────────────────
DOWNLOAD_URL=$(echo "$RELEASE_JSON" \
    | grep '"browser_download_url"' \
    | grep "$ASSET_PATTERN" \
    | head -1 \
    | grep -Eo 'https://[^"]+')

if [[ -z "$DOWNLOAD_URL" ]]; then
    echo "  [WARN] Asset '$ASSET_PATTERN' not found in release."
    echo "  Attempting fallback: any Linux zip …"
    DOWNLOAD_URL=$(echo "$RELEASE_JSON" \
        | grep '"browser_download_url"' \
        | grep -i 'linux\|cuda' \
        | grep '\.zip' \
        | head -1 \
        | grep -Eo 'https://[^"]+')
fi

[[ -z "$DOWNLOAD_URL" ]] && echo "  [ERROR] No suitable download found. Aborting." && exit 1

echo "  Downloading: $DOWNLOAD_URL"

TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

ZIP_FILE="$TMP_DIR/miner.zip"
curl -fSL "$DOWNLOAD_URL" -o "$ZIP_FILE"

# ── Extract binary ───────────────────────────────────────────────────────────
unzip -q "$ZIP_FILE" -d "$TMP_DIR/extracted"

NEW_BINARY=$(find "$TMP_DIR/extracted" -type f -name "ccminer" | head -1)
[[ -z "$NEW_BINARY" ]] && echo "  [ERROR] ccminer binary not found in archive." && exit 1

# ── Stop miner before replacing binary ──────────────────────────────────────
echo "  Stopping miner (if running) …"
miner stop 2>/dev/null || true
sleep 3

# ── Replace binary ───────────────────────────────────────────────────────────
cp -f "$NEW_BINARY" "$MINER_DIR/$BINARY_NAME"
chmod +x "$MINER_DIR/$BINARY_NAME"

# ── Also update miner.tar if included in the release ─────────────────────────
NEW_TAR=$(find "$TMP_DIR/extracted" -type f -name "miner.tar" | head -1)
if [[ -n "$NEW_TAR" ]]; then
    echo "  Updating Docker image tar …"
    cp -f "$NEW_TAR" "$MINER_DIR/miner.tar"
    docker load -i "$MINER_DIR/miner.tar" 2>/dev/null || true
fi

# ── Patch manifest version ───────────────────────────────────────────────────
sed -i "s/^CUSTOM_VERSION=.*/CUSTOM_VERSION=\"$LATEST_VERSION\"/" "$MANIFEST"

echo ""
echo "  ✅ Update complete: $CURRENT_VERSION → $LATEST_VERSION"
echo "  Restart your miner from the HiveOS dashboard."
