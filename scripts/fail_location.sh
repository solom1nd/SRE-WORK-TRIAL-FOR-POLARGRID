#!/usr/bin/env bash
set -euo pipefail

loc="${LOCATION:?LOCATION is required}"
env_file="configs/${loc}.env"

python3 - "$env_file" <<'PY'
import sys
from pathlib import Path

env_file = Path(sys.argv[1])

updates = {
    "DEGRADED_MODE": "true",
    "TAIL_PROBABILITY": "0.40",
    "TAIL_LATENCY_MS": "1800",
    "ERROR_RATE": "0.15",
    "GPU_UTILIZATION": "97",
    "GPU_MEMORY_USED_MB": "15600",
    "READINESS_FAIL": "true",
}

lines = env_file.read_text().splitlines()
out = []

for line in lines:
    if "=" not in line:
        out.append(line)
        continue
    key, value = line.split("=", 1)
    if key in updates:
        out.append(f"{key}={updates[key]}")
    else:
        out.append(line)

env_file.write_text("\n".join(out) + "\n")
PY

docker compose up -d --build "inference-${loc}"