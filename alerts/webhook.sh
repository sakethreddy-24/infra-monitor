#!/bin/bash
#webhook.sh - Send alerts via webhook


SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
#shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
#shellcheck source=../config/monitor.conf
source "$SCRIPT_DIR/config/monitor.conf"


send_alert() {
local event_type="$1"
local container_name="$2"
local message="$3"
local color

if [[ "$ALERTS_ENABLED" != "true" || -z "$WEBHOOK_URL" ]]; then
log_info "Alerts disabled. Skipping webhook for: $message"
return 0
fi



case "$event_type" in
FAILURE) color="#FF0000";;
RECOVERY) color="#36A4F";;
RESTART) color="#FFA500" ;;
*) color="#808080" ;;
esac


local payload
payload=$(cat << JSONEOF
{
"attachments": [
{
"color": "${color}",
            "title": "Container ${event_type}: ${container_name}",
            "text": "${message}",
            "footer": "infra-monitor",
            "ts": $(date +%s)
        }
    ]
}
JSONEOF
)

    if curl -s -X POST \
        -H 'Content-type: application/json' \
        --data "$payload" \
        "$WEBHOOK_URL" > /dev/null 2>&1; then
        log_info "Alert sent: $event_type — $container_name"
    else
        log_warn "Failed to send alert for: $container_name"
    fi
}
