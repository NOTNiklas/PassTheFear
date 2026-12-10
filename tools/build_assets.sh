#!/usr/bin/env bash
# Regenerates every GLB in assets/ from the Blender scripts in blender/.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PY="${BPY_PYTHON:-$ROOT/.tools/bvenv/bin/python}"
cd "$ROOT"
"$PY" blender/characters/build_classes.py "$@"
[ -f blender/enemies/build_enemies.py ] && "$PY" blender/enemies/build_enemies.py
[ -f blender/environment/build_environment.py ] && "$PY" blender/environment/build_environment.py
echo "assets built"
