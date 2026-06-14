#!/usr/bin/env bash
set -euo pipefail

loc="${LOCATION:?LOCATION is required}"

env_file="configs/${loc}.env"
current_file="configs/state/${loc}.current"
previous_file="configs/state/${loc}.previous"

current_ver="$(cat "$current_file")"
previous_ver="$(cat "$previous_file")"

python3 - "$env_file" "$previous_ver" <<'PY'
import sys
from pathlib import Path

env_file = Path(sys.argv[1])
rollback_version = sys.argv[2]

lines = env_file.read_text().splitlines()
out = []

for line in lines:
    if line.startswith("VERSION="):
        out.append(f"VERSION={rollback_version}")
    else:
        out.append(line)

env_file.write_text("\n".join(out) + "\n")
PY

printf "%s\n" "$current_ver" > "$previous_file"
printf "%s\n" "$previous_ver" > "$current_file"

docker compose up -d --build "inference-${loc}" prometheus grafana