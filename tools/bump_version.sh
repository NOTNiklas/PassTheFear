#!/usr/bin/env bash
# Bumps application/config/version by 0.000001 (one step per pushed batch) and prints it.
set -euo pipefail
cd "$(dirname "$0")/.."
cur=$(grep -oP '^config/version="\K[0-9.]+' project.godot)
next=$(python3 -c "import sys; a,b=sys.argv[1].split('.'); print(f'{a}.{int(b)+1:0{len(b)}d}')" "$cur")
sed -i "s|^config/version=\"$cur\"|config/version=\"$next\"|" project.godot
sed -i "s|const FALLBACK := \"$cur\"|const FALLBACK := \"$next\"|" scripts/core/game_version.gd
echo "$next"
