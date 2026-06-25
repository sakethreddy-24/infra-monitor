#!/bin/bash
# stop.sh — Stop the monitor daemon

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PID_FILE="$SCRIPT_DIR/monitor.pid"

if [[ ! -f "$PID_FILE" ]]; then
    echo "Monitor is not running (no PID file found)"
    exit 1
fi

PID=$(cat "$PID_FILE")
if kill -0 "$PID" 2>/dev/null; then
    kill "$PID"
    rm -f "$PID_FILE"
    echo "Monitor stopped (PID: $PID)"
else
    echo "Monitor process not found — cleaning up PID file"
    rm -f "$PID_FILE"
fi
