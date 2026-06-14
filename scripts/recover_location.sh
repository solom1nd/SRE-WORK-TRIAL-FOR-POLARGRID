#!/usr/bin/env bash
set -euo pipefail

loc="${LOCATION:?LOCATION is required}"
env_file="configs/${loc}.env"

python3 - "$env_file" "$loc" <<'PY'
import sys
from pathlib import Path

env_file = Path(sys.argv[1])
loc = sys.argv[2]

defaults = {
    "vancouver": {
        "BASE_LATENCY_MS": "90",
        "TAIL_LATENCY_MS": "650",
        "TAIL_PROBABILITY": "0.03",
        "ERROR_RATE": "0.01",
        "GPU_UTILIZATION": "41",
        "GPU_MEMORY_USED_MB": "2800",
    },
    "toronto": {
        "BASE_LATENCY_MS": "75",
        "TAIL_LATENCY_MS": "500",
        "TAIL_PROBABILITY": "0.02",
        "ERROR_RATE": "0.01",
        "GPU_UTILIZATION": "38",
        "GPU_MEMORY_USED_MB": "2600",
    },
    "london": {
        "BASE_LATENCY_MS": "110",
        "TAIL_LATENCY_MS": "700",
        "TAIL_PROBABILITY": "0.03",
        "ERROR_RATE": "0.02",
        "GPU_UTILIZATION": "47",
        "GPU_MEMORY_USED_MB": "3100",
    },
    "frankfurt": {
        "BASE_LATENCY_MS": "120",
        "TAIL_LATENCY_MS": "800",
        "TAIL_PROBABILITY": "0.03",
        "ERROR_RATE": "0.02",
        "GPU_UTILIZATION": "43",
        "GPU_MEMORY_USED_MB": "3000",
    },
    "singapore": {
        "BASE_LATENCY_MS": "180",
        "TAIL_LATENCY_MS": "1100",
        "TAIL_PROBABILITY": "0.05",
        "ERROR_RATE": "0.03",
        "GPU_UTILIZATION": "58",
        "GPU_MEMORY_USED_MB": "4200",
    },
}

base = defaults[loc]
extra = {
    "DEGRADED_MODE": "false",
    "READINESS_FAIL": "false",
}

updates = {**base, **extra}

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