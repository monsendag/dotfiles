#!/bin/bash

STATE_FILE="/tmp/swiftbar-network-stats"

# Auto-detect primary interface
INTERFACE=$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')

if [ -z "$INTERFACE" ]; then
    echo "⚠️ No network"
    exit 0
fi

# Bytes in/out
read RX TX < <(
  netstat -bI "$INTERFACE" |
  awk 'NR==2 {print $7, $10}'
)

NOW=$(date +%s)

if [ -f "$STATE_FILE" ]; then
    read LAST_TIME LAST_RX LAST_TX < "$STATE_FILE"

    ELAPSED=$((NOW - LAST_TIME))

    if [ "$ELAPSED" -gt 0 ]; then
        RX_RATE=$(( (RX - LAST_RX) / ELAPSED ))
        TX_RATE=$(( (TX - LAST_TX) / ELAPSED ))
    else
        RX_RATE=0
        TX_RATE=0
    fi
else
    RX_RATE=0
    TX_RATE=0
fi

echo "$NOW $RX $TX" > "$STATE_FILE"

human() {
    local b=$1

    if [ "$b" -ge 1073741824 ]; then
        awk "BEGIN {printf \"%.1fG\", $b/1073741824}"
    elif [ "$b" -ge 1048576 ]; then
        awk "BEGIN {printf \"%.1fM\", $b/1048576}"
    elif [ "$b" -ge 1024 ]; then
        awk "BEGIN {printf \"%.0fK\", $b/1024}"
    else
        echo "${b}B"
    fi
}

echo "↓ $(human "$RX_RATE") ↑ $(human "$TX_RATE") | $(human "$RX") / $(human "$TX")"

echo "---"
echo "Interface: $INTERFACE"
echo "Download/s: $(human "$RX_RATE")"
echo "Upload/s: $(human "$TX_RATE")"
echo "Total RX: $(human "$RX")"
echo "Total TX: $(human "$TX")"

echo "---"
echo "Top 5 processes (1s sample, all interfaces)"

# The first sample contains lifetime totals; the second contains one-second deltas.
if PROCESS_STATS=$(nettop -P -L 2 -d -n -x -J bytes_in,bytes_out -s 1 2>&1); then
    TOP_PROCESSES=$(
        printf '%s\n' "$PROCESS_STATS" |
        awk -F, '
            /^,/ { sample++; next }
            sample == 2 && $2 + $3 > 0 {
                gsub(/\|/, "/", $1)
                printf "%.0f\t%.0f\t%.0f\t%s\n", $2 + $3, $2, $3, $1
            }
        ' |
        sort -rn |
        head -n 5
    )

    if [ -n "$TOP_PROCESSES" ]; then
        while IFS=$'\t' read -r TOTAL PROCESS_RX PROCESS_TX PROCESS; do
            echo "$PROCESS: ↓ $(human "$PROCESS_RX")/s ↑ $(human "$PROCESS_TX")/s"
        done <<< "$TOP_PROCESSES"
    else
        echo "No network activity"
    fi
else
    echo "Unable to read process network usage | color=red"
    printf '%s\n' "$PROCESS_STATS" >&2
fi
