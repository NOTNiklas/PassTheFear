#!/usr/bin/env bash
# Installs the headless toolchain into ./.tools (git-ignored):
#   - Godot 4.7.1 (Linux x86_64) for import/validation/tests
#   - Blender 5.3 as Python module (bpy) in a venv for asset generation
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$ROOT/.tools"; mkdir -p "$T"
if [ ! -x "$T/godot" ]; then
  curl -sSfL -o "$T/godot.zip" https://github.com/godotengine/godot/releases/download/4.7.1-stable/Godot_v4.7.1-stable_linux.x86_64.zip
  (cd "$T" && unzip -o -q godot.zip && mv Godot_v4.7.1-stable_linux.x86_64 godot && rm godot.zip)
fi
if [ ! -x "$T/bvenv/bin/python" ]; then
  python3 -m venv "$T/bvenv"   # bpy 5.3 needs Python 3.13
  "$T/bvenv/bin/pip" install -q bpy==5.3.1
fi
"$T/godot" --version
"$T/bvenv/bin/python" -c "import bpy; print('bpy', bpy.app.version_string)"
