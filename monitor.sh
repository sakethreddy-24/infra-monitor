#!/bin/bash
# monitor.sh — Self-healing container monitoring daemon

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"
# shellcheck source=config/monitor.conf
source "$SCRIPT_DIR/config/monitor.conf"
# shellcheck source=alerts/webhook.sh
source "$SCRIPT_DIR/alerts/webhook.sh"

PID_FILE="$SCRIPT_DIR/monitor.pid"
RESTART_COUNT_FILE="$SCRIPT_DIR/logs/restart-counts.log"

# ── Utility functions ─────────────────────────────────────

is_excluded() {
    local container="$1"
    for excluded in $EXCLUDE_CONTAINERS; do
        [[ "$container" == "$excluded" ]] && return 0
    done
    return 1
}

get_container_status() {
    local container="$1"
    docker inspect --format='{{.State.Status}}' "$container" 2>/dev/null || echo "missing"
}

get_health_status() {
    local container="$1"
    docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' \
        "$container" 2>/dev/null || echo "none"
}

get_restart_count() {
    local container="$1"
    local count

    count=$(grep -c "^$container" "$RESTART_COUNT_FILE" 2>/dev/null || true)
    echo "${count:-0}"
}

record_restart() {
    local container="$1"
    echo "$container $(date '+%Y-%m-%d %H:%M:%S')" >> "$RESTART_COUNT_FILE"
}

# ── Container recovery ────────────────────────────────────

restart_container() {
    local container="$1"
    local reason="$2"
    local restart_count

    restart_count=$(get_restart_count "$container")

    if [[ $restart_count -ge $MAX_RESTART_ATTEMPTS ]]; then
        log_error "Container $container has been restarted $restart_count times — giving up"
        send_alert "FAILURE" "$container" \
            "Container $container failed $restart_count times and will not be restarted. Manual intervention required. Reason: $reason"
        return 1
    fi

    log_warn "Restarting container: $container (attempt $((restart_count + 1))/$MAX_RESTART_ATTEMPTS) — Reason: $reason"
    send_alert "RESTART" "$container" \
        "Attempting restart #$((restart_count + 1)) for container $container. Reason: $reason"

    if docker restart "$container" > /dev/null 2>&1; then
        record_restart "$container"
        sleep "$RESTART_COOLDOWN"

        local new_status
        new_status=$(get_container_status "$container")
        if [[ "$new_status" == "running" ]]; then
            log_info "Container $container successfully restarted"
            if [[ "$ALERT_ON_RECOVERY" == "true" ]]; then
                send_alert "RECOVERY" "$container" \
                    "Container $container recovered successfully after restart"
            fi
            return 0
        else
            log_error "Container $container failed to recover after restart"
            return 1
        fi
    else
        log_error "Failed to restart container: $container"
        return 1
    fi
}

# ── Health check logic ────────────────────────────────────

check_container() {
    local container="$1"

    is_excluded "$container" && return 0

    local status health
    status=$(get_container_status "$container")
    health=$(get_health_status "$container")

    case "$status" in
        running)
            if [[ "$health" == "unhealthy" ]]; then
                log_warn "Container $container is running but UNHEALTHY"
                restart_container "$container" "health check failing"
            elif [[ "$health" == "healthy" || "$health" == "none" ]]; then
                log_info "Container $container — OK (status: $status, health: $health)"
            fi
            ;;
        exited|dead)
            log_error "Container $container is $status — attempting recovery"
            restart_container "$container" "container $status"
            ;;
        paused)
            log_warn "Container $container is paused — unpausing"
            docker unpause "$container" > /dev/null 2>&1 || true
            ;;
        missing)
            log_warn "Container $container not found — may have been removed"
            ;;
        *)
            log_warn "Container $container has unexpected status: $status"
            ;;
    esac
}

# ── Main monitoring loop ──────────────────────────────────

get_all_containers() {
    docker ps -a --format '{{.Names}}' 2>/dev/null
}

monitor_loop() {
    log_section "Infra Monitor Started"
    log_info "PID: $$"
    log_info "Check interval: ${CHECK_INTERVAL}s"
    log_info "Max restart attempts: $MAX_RESTART_ATTEMPTS"
    log_info "Alerts enabled: $ALERTS_ENABLED"

    echo $$ > "$PID_FILE"

    while true; do
        log_section "Health Check — $(date '+%Y-%m-%d %H:%M:%S')"

        local containers
        containers=$(get_all_containers)

        if [[ -z "$containers" ]]; then
            log_warn "No containers found to monitor"
        else
            while IFS= read -r container; do
                check_container "$container"
            done <<< "$containers"
        fi

        log_info "Next check in ${CHECK_INTERVAL}s..."
        sleep "$CHECK_INTERVAL"
    done
}

# ── Entry point ───────────────────────────────────────────

main() {
    mkdir -p "$SCRIPT_DIR/logs"
    touch "$RESTART_COUNT_FILE"
    monitor_loop
}

main "$@"
