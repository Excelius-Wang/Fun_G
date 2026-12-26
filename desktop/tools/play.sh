#!/bin/bash
# Launch Oldshore for manual interactive play (no automated replay).
# Usage: desktop/tools/play.sh [fight|opening]    straight to the first fight, or to the opening. Neither touches your game
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/tools/display.sh"
project="$root/godot"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
if [ ! -x "$godot" ]; then
    godot="$(command -v godot || true)"
fi
if [ ! -x "$godot" ]; then
    printf '%s\n' '请将 GODOT 设为 Godot 4.8 可执行文件的绝对路径。' >&2
    exit 1
fi
"$godot" --headless --path "$project" --import >/dev/null 2>&1 || true
run_visual "$godot" --path "$project" --resolution 1280x720 -- ${1:+--$1}
