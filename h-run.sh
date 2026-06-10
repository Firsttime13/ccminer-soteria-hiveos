#!/usr/bin/env bash
# h-run.sh — Launches ccminer-soteria inside its Docker container
# HiveOS calls this script to start the miner process.

. /hive/miners/custom/$CUSTOM_MINER/h-manifest.conf
. /hive-config/wallet.conf

MINER_BINARY="/hive/miners/custom/$CUSTOM_MINER/ccminer"
IMAGE_TAR="/hive/miners/custom/$CUSTOM_MINER/miner.tar"
DOCKER_IMAGE="ccminer-soteria:latest"

# ── Prefer native binary if present ─────────────────────────────────────────
if [[ -x "$MINER_BINARY" ]]; then
    echo "[h-run] Using native ccminer binary."
    ARGS=$(cat "$MINER_DIR/$CUSTOM_MINER/$CUSTOM_MINER.conf" | tr '\n' ' ')
    exec "$MINER_BINARY" $ARGS

# ── Fall back to Docker image ────────────────────────────────────────────────
elif command -v docker >/dev/null 2>&1; then
    echo "[h-run] Native binary not found. Falling back to Docker image."

    # Load image if not already present
    if ! docker image inspect "$DOCKER_IMAGE" >/dev/null 2>&1; then
        if [[ -f "$IMAGE_TAR" ]]; then
            echo "[h-run] Loading Docker image from $IMAGE_TAR …"
            docker load -i "$IMAGE_TAR"
        else
            echo "[h-run] ERROR: Neither native binary nor Docker image found."
            exit 1
        fi
    fi

    ARGS=$(cat "$MINER_DIR/$CUSTOM_MINER/$CUSTOM_MINER.conf" | tr '\n' ' ')

    exec docker run --rm \
        --gpus all \
        -e NVIDIA_VISIBLE_DEVICES=all \
        -e NVIDIA_DRIVER_CAPABILITIES=compute,utility \
        "$DOCKER_IMAGE" $ARGS
else
    echo "[h-run] ERROR: No usable miner binary or Docker runtime found."
    exit 1
fi
