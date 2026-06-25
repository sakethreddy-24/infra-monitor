# Infra Monitor — Self-healing Infrastructure Monitor

![ShellCheck](https://github.com/sakethreddy-24/infra-monitor/actions/workflows/shellcheck.yml/badge.svg)

A production-inspired self-healing monitoring daemon that watches Docker containers,
automatically restarts failed ones, and sends webhook alerts on failures and recoveries.

## How it works
Monitor Daemon → Inspect all containers every N seconds

       ↓

Container unhealthy/stopped?

       ↓

Restart automatically (up to MAX_RESTART_ATTEMPTS)

       ↓

Send webhook alert (Slack/Discord)

       ↓

Log all events with timestamps
## Quick start

```bash
git clone https://github.com/sakethreddy-24/infra-monitor.git
cd infra-monitor

# Start monitoring
bash scripts/start.sh

# Check status and recent events
bash scripts/status.sh

# Stop monitoring
bash scripts/stop.sh
```

## Configuration

Edit `config/monitor.conf`:

| Setting | Default | Description |
|---------|---------|-------------|
| CHECK_INTERVAL | 10 | Seconds between health checks |
| MAX_RESTART_ATTEMPTS | 3 | Max restarts before giving up |
| RESTART_COOLDOWN | 5 | Seconds to wait after restart |
| ALERTS_ENABLED | false | Enable webhook alerts |
| WEBHOOK_URL | "" | Slack/Discord webhook URL |

## Demo — Self-healing in action

```bash
# Start a container
docker run -d --name my-app nginx:alpine

# Start monitor
bash scripts/start.sh

# Simulate failure
docker stop my-app

# Monitor detects failure and restarts automatically
bash scripts/status.sh
```

## Skills demonstrated
- Bash daemon with PID management (start/stop/status)
- Docker container inspection and lifecycle management
- Self-healing automation with configurable retry logic
- Structured event logging with timestamps
- Webhook alerting system
- ShellCheck CI pipeline
