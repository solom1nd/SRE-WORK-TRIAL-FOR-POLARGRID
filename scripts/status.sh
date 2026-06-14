#!/usr/bin/env bash
set -euo pipefail

port_for() {
  case "$1" in
    vancouver) echo "8001" ;;
    toronto) echo "8002" ;;
    london) echo "8003" ;;
    frankfurt) echo "8004" ;;
    singapore) echo "8005" ;;
    *) echo "unknown" ;;
  esac
}

health_for() {
  local port="$1"
  curl -fsS "http://localhost:${port}/healthz" 2>/dev/null \
    | python3 -c 'import sys, json; print(json.load(sys.stdin).get("status", "down"))' 2>/dev/null \
    || echo "down"
}

readiness_for() {
  local port="$1"
  local code
  code="$(curl -s -o /dev/null -w "%{http_code}" "http://localhost:${port}/readyz" || true)"
  case "$code" in
    200) echo "ready" ;;
    503) echo "not_ready" ;;
    *) echo "down" ;;
  esac
}

printf "%-12s %-12s %-12s %-12s\n" "LOCATION" "VERSION" "HEALTH" "READINESS"

for loc in vancouver toronto london frankfurt singapore; do
  port="$(port_for "$loc")"
  version="$(grep '^VERSION=' "configs/${loc}.env" | cut -d= -f2)"
  health="$(health_for "$port")"
  readiness="$(readiness_for "$port")"
  printf "%-12s %-12s %-12s %-12s\n" "$loc" "$version" "$health" "$readiness"
done