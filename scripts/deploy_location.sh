#!/usr/bin/env bash
set -euo pipefail

loc="${LOCATION:?LOCATION is required}"
ver="${VERSION:?VERSION is required}"

env_file="configs/${loc}.env"
current_file="configs/state/${loc}.current"
previous_file="configs/state/${loc}.previous"

current_ver="$(grep '^VERSION=' "$env_file" | cut -d= -f2)"
printf "%s\n" "$current_ver" > "$previous_file"

python3 - "$env_file" "$ver" <<'PY'
import sys
from pathlib import Path

env_file = Path(sys.argv[1])
new_version = sys.argv[2]

lines = env_file.read_text().splitlines()
out = []
updated = False

for line in lines:
    if line.startswith("VERSION="):
        out.append(f"VERSION={new_version}")
        updated = True
    else:
        out.append(line)

if not updated:
    out.append(f"VERSION={new_version}")

env_file.write_text("\n".join(out) + "\n")
PY

printf "%s\n" "$ver" > "$current_file"

docker compose up -d --build "inference-${loc}" prometheus grafana