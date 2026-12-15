#!/usr/bin/env bash
# Infrastructure monitoring for the one-VM deployment. The Datadog agent stays on the host (the app's
# dd-trace talks to it), but its only destination is InEvent's Datadog-format intake
# (https://signoz-dd-intake.inevent.dev), which turns everything into OpenTelemetry for Grafana:
# traces in ClickStack's ClickHouse, metrics in Prometheus. Nothing is sent to Datadog.
#
#   INTAKE_KEY=… ./deploy/monitoring-setup.sh
#
# INTAKE_KEY is SIGNOZ_DD_API_KEY from aks-export/secrets/observability/signoz.env. The intake only
# admits allow-listed addresses (the box's Elastic IP 18.206.22.191 is on the list). Optional:
# INTAKE (host name), DD_HOSTNAME (default evnelo), LOGS=true to also ship container logs (app logs
# already go to PostHog Logs). Idempotent; the previous datadog.yaml is kept as datadog.yaml.bak.
set -euo pipefail

: "${INTAKE_KEY:?INTAKE_KEY is required (SIGNOZ_DD_API_KEY in aks-export/secrets/observability/signoz.env)}"
INTAKE="${INTAKE:-signoz-dd-intake.inevent.dev}"
DD_HOSTNAME="${DD_HOSTNAME:-evnelo}"
LOGS="${LOGS:-false}"
YAML=/etc/datadog-agent/datadog.yaml

echo "== intake"
code=$(curl -s -o /dev/null -m 10 -w '%{http_code}' -H "DD-API-KEY: ${INTAKE_KEY}" "https://${INTAKE}/info" || true)
[ "$code" = 200 ] || { echo "https://${INTAKE} answered HTTP ${code}: wrong key, or this address is not allow-listed; nothing changed"; exit 1; }

echo "== agent"
if ! command -v datadog-agent >/dev/null 2>&1 && [ ! -x /opt/datadog-agent/bin/agent/agent ]; then
  # The install script only installs the package and writes the key; datadog.yaml is replaced below.
  DD_API_KEY="$INTAKE_KEY" DD_HOSTNAME="$DD_HOSTNAME" DD_ENV=production DD_INSTALL_ONLY=true \
    bash -c "$(curl -L https://install.datadoghq.com/scripts/install_script_agent7.sh)"
fi
[ -f "$YAML" ] && sudo cp -p "$YAML" "$YAML.bak"
logs_enabled=false; [ "$LOGS" = "true" ] && logs_enabled=true
# Every endpoint the agent knows points at the intake; features it would fetch from Datadog are off.
# disable-convert-traces: classic trace payloads, the format the intake's Datadog receiver reads.
sudo tee "$YAML" >/dev/null <<YAML
api_key: "${INTAKE_KEY}"
dd_url: "https://${INTAKE}"
hostname: ${DD_HOSTNAME}
env: production
tags: ['service:evnelo']
remote_configuration:
  enabled: false
apm_config:
  enabled: true
  apm_non_local_traffic: true
  apm_dd_url: "https://${INTAKE}"
  profiling_dd_url: "https://${INTAKE}/api/v2/profile"
  telemetry:
    enabled: false
  features: ["disable-convert-traces"]
process_config:
  process_dd_url: "https://${INTAKE}"
orchestrator_explorer:
  enabled: false
logs_enabled: ${logs_enabled}
logs_config:
  use_http: true
  logs_dd_url: "${INTAKE}:443"
  container_collect_all: ${logs_enabled}
YAML
sudo chown dd-agent:dd-agent "$YAML"; sudo chmod 640 "$YAML"
# Docker metrics need the socket
sudo usermod -aG docker dd-agent
sudo tee /etc/datadog-agent/conf.d/docker.d/conf.yaml >/dev/null <<YAML
init_config:
instances:
  - url: "unix://var/run/docker.sock"
    collect_container_size: true
YAML
sudo systemctl restart datadog-agent
sudo systemctl is-active datadog-agent

echo "== check (30s)"
sleep 30
sudo datadog-agent status 2>/dev/null | grep -viE 'diagnostics|connectivity' | grep -iE "$INTAKE|datadoghq|Transaction Errors|HTTP Errors" | head -10 || true
grep -q '^DD_AGENT_HOST=' .env 2>/dev/null || echo "APM: add DD_AGENT_HOST=host.docker.internal to .env and run docker compose --env-file .env -f deploy/docker-compose.prod.yml up -d app"
echo "== done: traces as service evnelo-web, host metrics as host ${DD_HOSTNAME}, in Grafana"
