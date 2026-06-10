#!/usr/bin/env bash
# h-config.sh — Generates the miner launch arguments from HiveOS Flight Sheet variables
# Variables injected by HiveOS: CUSTOM_TEMPLATE, CUSTOM_URL, CUSTOM_PASS,
#   CUSTOM_ALGO, CUSTOM_COIN, CUSTOM_POOL, WALLET, WORKER_NAME

[[ -z "$CUSTOM_TEMPLATE" ]] && CUSTOM_TEMPLATE="$WALLET.$WORKER_NAME"

# Build the argument string passed to ccminer
cat > "$MINER_DIR/$CUSTOM_MINER/$CUSTOM_MINER.conf" <<EOF
-a ${CUSTOM_ALGO:-soterg}
-o ${CUSTOM_URL}
-u ${CUSTOM_TEMPLATE}
-p ${CUSTOM_PASS:-x}
EOF

echo "Config written:"
cat "$MINER_DIR/$CUSTOM_MINER/$CUSTOM_MINER.conf"
