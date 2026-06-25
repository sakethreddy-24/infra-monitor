#!/bin/bash
# status.sh — Show monitor status and recent events

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PID_FILE="$SCRIPT_DIR/monitor.pid"
LOG_FILE="$SCRIPT_DIR/logs/monitor-$(date +%Y-%m-%d).log"

echo ""
echo "═══════════════════════════════════════"
echo "       INFRA MONITOR STATUS"
echo "═══════════════════════════════════════"

if [[ -f "$PID_FILE" ]] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
    echo "  Status:  RUNNING"
    echo "  PID:     $(cat "$PID_FILE")"
else
    echo "  Status:  STOPPED"
fi

echo ""
echo "── Running Containers ──────────────────"
docker ps --format "  {{.Names}}\t{{.Status}}" 2>/dev/null || echo "  Docker not available"

echo ""
echo "── Recent Events (last 20 lines) ───────"
if [[ -f "$LOG_FILE" ]]; then
    tail -20 "$LOG_FILE"
else
    echo "  No logs found for today"
fi

echo ""
echo "── Restart History ─────────────────────"
RESTART_FILE="$SCRIPT_DIR/logs/restart-counts.log"
if [[ -f "$RESTART_FILE" ]] && [[ -s "$RESTART_FILE" ]]; then
    cat "$RESTART_FILE"
else
    echo "  No restarts recorded"
fi
echo "═══════════════════════════════════════"
