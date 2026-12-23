#!/bin/bash
# Usage: run.sh <scene folder> play | check | shots <dir> [options] | steps <dir> | film <file.mp4> [route] [seconds] | live <file.mp4> [view] [seconds] | compare <out.png> <benchmark.png> [--here x,y] [--ref x,y]
# On the Mac set FUN_G_BUILTIN_ONLY=1 so the window opens on the laptop screen only.
set -euo pipefail
kit="$(cd "$(dirname "$0")" && pwd)"; desk="$(cd "$kit/../.." && pwd)"
scene="$(cd "$1" && pwd)"; shift
source "$desk/tools/display.sh"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
[ -x "$godot" ] || godot="$(command -v godot)"
go() { local size="$1"; shift; run_visual "$godot" --path "$desk/godot" --rendering-method mobile --resolution "$size" --script "$scene/stage.gd" -- "$@"; }
# Pictures first, then the same walk once more for what the engine plays meanwhile
movie() {
    local out="$1" tmp fps=60; tmp="$(mktemp -d)"; shift
    set -- "--fps=$fps" --at=0.6 "$@"
    for p in 0 1 2 3; do go 1408x792 "--frames=$tmp" "--part=$p" "$@"; done
    run_visual "$godot" --path "$desk/godot" --rendering-method mobile --resolution 320x180 --fixed-fps "$fps" --write-movie "$tmp/sound.avi" --script "$scene/stage.gd" -- "--frames=$tmp/sound" --sound "$@"
    ffmpeg -loglevel error -y -framerate "$fps" -i "$tmp/%04d.png" -i "$tmp/sound.avi" -map 0:v -map 1:a -c:v libx264 -crf 16 -pix_fmt yuv420p -c:a aac -b:a 192k -shortest "$out"
}
case "${1:-play}" in
    play)   # Pictures changed by a pull show only after an import
        "$godot" --headless --path "$desk/godot" --import >/dev/null 2>&1 || echo '素材导入没有成功，看到的可能是旧图。' >&2
        FUN_G_SOUND=1 go 1920x1080 ;;
    check)
        "$godot" --headless --path "$desk/godot" --script "$scene/stage.gd" -- --walk
        [ ! -f "$scene/check.gd" ] || "$godot" --headless --path "$desk/godot" --script "$scene/check.gd" ;;
    shots) go 1920x1080 "--shots=$2" "${@:3}" ;;
    steps) for n in 0 1 2 3; do go 1408x792 "--shots=$2/$n" --only=front "--stage=$n"; done ;;
    film) movie "$2" "--route=${3:-film}" "--secs=${4:-14}" ;;
    live) movie "$2" "--hold=${3:-front}" "--secs=${4:-14}" ;;   # the camera stands still, everything else goes on
    compare)
        tmp="$(mktemp -d)"; go 1920x1080 "--shots=$tmp" --only=front
        python3 "$kit/compare.py" "$tmp/front.png" "${@:2}" ;;
    *) exit 2 ;;
esac
