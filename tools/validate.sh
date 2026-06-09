#!/bin/bash
# Full validation against a real Godot binary: import assets, then run the
# headless smoke test (boots the actual game with autoloads live).
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

echo "== import =="
"$GODOT" --headless --import . 2>&1 | grep -iE "error|fail" \
  | grep -viE "ALSA|pulse|XDG|vulkan|opengl|libudev|dummy" || true

echo "== smoke test =="
"$GODOT" --headless -- --smoke 2>&1 \
  | grep -vE "ALSA|pulse|XDG|Godot Engine|OpenGL|Vulkan|libudev|^$"
