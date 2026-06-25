#!/bin/bash
# start.sh — Start the monitor daemon in background

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PID_FILE="$SCRIPT_DIR/monitor.pid"

if [[ -f "$PID_FILE" ]] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "Monitor is already running (PID: $(cat "$PID_FILE"))"
    exit 1
fi

echo "Starting infra-monitor daemon..."
nohup bash "$SCRIPT_DIR/monitor.sh" >> "$SCRIPT_DIR/logs/monitor-$(date +%Y-%m-%d).log" 2>&1 &
echo "Monitor started (PID: $!)"
echo "Logs: $SCRIPT_DIR/logs/monitor-$(date +%Y-%m-%d).log"
