#!/usr/bin/env bash
# h-stats.sh — Parses ccminer log output and reports stats back to HiveOS.
# HiveOS expects two variables to be set after sourcing this script:
#   $khs   — total hashrate in kH/s  (numeric)
#   $stats — JSON string with per-GPU data

. /hive/miners/custom/$CUSTOM_MINER/h-manifest.conf

LOG_FILE="$CUSTOM_LOG_BASENAME.log"

# ── Defaults ────────────────────────────────────────────────────────────────
khs=0
stats=""

[[ ! -f "$LOG_FILE" ]] && echo "[h-stats] Log file not found: $LOG_FILE" && return 0

# ── Parse the most recent summary line ──────────────────────────────────────
# ccminer emits lines like:
#   [timestamp] GPU #0: Accepted share 1/1 ms | 1234.56 kH/s
#   [timestamp] Total: 2469.12 kH/s
LAST_TOTAL=$(grep -Eo 'Total:?\s+[0-9]+\.?[0-9]*\s*[kKmMgG]?[Hh]/s' "$LOG_FILE" | tail -1)

if [[ -n "$LAST_TOTAL" ]]; then
    RATE=$(echo "$LAST_TOTAL" | grep -Eo '[0-9]+\.?[0-9]*')
    UNIT=$(echo "$LAST_TOTAL" | grep -Eo '[kKmMgG]?[Hh]/s' | head -1)
    case "${UNIT,,}" in
        mh/s) khs=$(echo "$RATE * 1000"   | bc) ;;
        gh/s) khs=$(echo "$RATE * 1000000" | bc) ;;
        *)    khs="$RATE" ;; # assume kH/s
    esac
fi

# ── Parse per-GPU hashrates ──────────────────────────────────────────────────
# Lines like: GPU #0: 1234.56 kH/s | temp: 65C fan: 72%
HS_ARR=()
TEMP_ARR=()
FAN_ARR=()

while IFS= read -r line; do
    HS=$(echo "$line"  | grep -Eo '[0-9]+\.?[0-9]*\s*[kK][Hh]/s' | grep -Eo '[0-9]+\.?[0-9]*' | head -1)
    TEMP=$(echo "$line" | grep -Eo 'temp:?\s*[0-9]+' | grep -Eo '[0-9]+' | head -1)
    FAN=$(echo "$line"  | grep -Eo 'fan:?\s*[0-9]+' | grep -Eo '[0-9]+'  | head -1)
    [[ -n "$HS" ]]   && HS_ARR+=("$HS")
    [[ -n "$TEMP" ]] && TEMP_ARR+=("$TEMP")
    [[ -n "$FAN" ]]  && FAN_ARR+=("$FAN")
done < <(grep -i "GPU #" "$LOG_FILE" | tail -20)

# ── Helper: bash array → JSON array ─────────────────────────────────────────
arr_to_json() {
    local arr=("$@")
    local json="["
    for i in "${!arr[@]}"; do
        [[ $i -gt 0 ]] && json+=","
        json+="${arr[$i]}"
    done
    json+="]"
    echo "$json"
}

HS_JSON=$(arr_to_json "${HS_ARR[@]}")
TEMP_JSON=$(arr_to_json "${TEMP_ARR[@]}")
FAN_JSON=$(arr_to_json "${FAN_ARR[@]}")

# ── Parse uptime from process start time ────────────────────────────────────
UPTIME=$(ps -o etimes= -p $(pgrep -f ccminer | head -1) 2>/dev/null | tr -d ' ')
[[ -z "$UPTIME" ]] && UPTIME=0

# ── Parse accepted/rejected from log ────────────────────────────────────────
ACCEPTED=$(grep -ic "accepted" "$LOG_FILE" 2>/dev/null || echo 0)
REJECTED=$(grep -ic "rejected" "$LOG_FILE" 2>/dev/null || echo 0)

# ── Parse version from manifest ─────────────────────────────────────────────
VER="$CUSTOM_VERSION"

# ── Build stats JSON ────────────────────────────────────────────────────────
stats=$(cat <<JSON
{
  "hs": $HS_JSON,
  "hs_units": "khs",
  "temp": $TEMP_JSON,
  "fan": $FAN_JSON,
  "uptime": $UPTIME,
  "ver": "$VER",
  "ar": [$ACCEPTED, $REJECTED],
  "algo": "soterg"
}
JSON
)

echo "[h-stats] khs=$khs"
echo "[h-stats] stats=$stats"
