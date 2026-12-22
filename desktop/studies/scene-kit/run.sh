#!/bin/bash
# Usage: run.sh <scene folder> play | check | shots <dir> [options] | steps <dir> | film <file.mp4> | live <file.mp4> [view] [seconds] | compare <out.png> <benchmark.png> [--here x,y] [--ref x,y]
# On the Mac set FUN_G_BUILTIN_ONLY=1 so the window opens on the laptop screen only.
set -euo pipefail
kit="$(cd "$(dirname "$0")" && pwd)"; desk="$(cd "$kit/../.." && pwd)"
scene="$(cd "$1" && pwd)"; shift
source "$desk/tools/display.sh"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
[ -x "$godot" ] || godot="$(command -v godot)"
go() { local size="$1"; shift; run_visual "$godot" --path "$desk/godot" --rendering-method mobile --resolution "$size" --script "$scene/stage.gd" -- "$@"; }
case "${1:-play}" in
    play) go 1920x1080 ;;
    check)
        "$godot" --headless --path "$desk/godot" --script "$scene/stage.gd" -- --walk
        [ ! -f "$scene/check.gd" ] || "$godot" --headless --path "$desk/godot" --script "$scene/check.gd" ;;
    shots) go 1920x1080 "--shots=$2" "${@:3}" ;;
    steps) for n in 0 1 2 3; do go 1408x792 "--shots=$2/$n" --only=front "--stage=$n"; done ;;
    film)
        tmp="$(mktemp -d)"
        for p in 0 1 2 3; do go 1408x792 "--frames=$tmp" "--part=$p"; done
        ffmpeg -loglevel error -y -framerate 20 -i "$tmp/%04d.png" -c:v libx264 -crf 16 -pix_fmt yuv420p "$2" ;;
    live)   # the camera stands still, everything else goes on
        tmp="$(mktemp -d)"
        for p in 0 1 2 3; do go 1408x792 "--frames=$tmp" "--part=$p" "--hold=${3:-front}" "--secs=${4:-16}" --at=0.6; done
        ffmpeg -loglevel error -y -framerate 20 -i "$tmp/%04d.png" -c:v libx264 -crf 16 -pix_fmt yuv420p "$2" ;;
    compare)
        tmp="$(mktemp -d)"; go 1920x1080 "--shots=$tmp" --only=front
        python3 "$kit/compare.py" "$tmp/front.png" "${@:2}" ;;
    *) exit 2 ;;
esac
