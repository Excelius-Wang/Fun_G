#!/bin/bash
# Usage: desktop/tools/macos.sh [test|proof|build|bench|all]
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/tools/display.sh"
out="$root/build/people"
project="$root/godot"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
if [ ! -x "$godot" ]; then
    godot="$(command -v godot || true)"
fi
if [ ! -x "$godot" ]; then
    printf '%s\n' '请将 GODOT 设为 Godot 4.8 可执行文件的绝对路径。' >&2
    exit 1
fi
mkdir -p "$out"
cd "$project"
mode="${1:-all}"
case "$mode" in test|proof|build|bench|all) ;; *) exit 2 ;; esac
check_log() {
    if grep -E 'SCRIPT ERROR|^ERROR:|SHADER ERROR' "$1"; then exit 1; fi
}
if [ "$mode" = test ] && [ "${FUN_G_OFFLINE_IMPORT:-0}" = 1 ]; then
    # Linux workers without loopback sockets. Recovery mode avoids starting
    # the debugger. Godot 4.8 still starts its language server after import.
    "$godot" --headless --recovery-mode --import >"$out/import.log" 2>&1
    if grep -qE 'SCRIPT ERROR|^ERROR:|SHADER ERROR' "$out/import.log"; then
        # Only the isolated four-line listener diagnostic after a completed
        # scan is environmental. Keep the full log and report it to the caller.
        if ! awk '
            /DONE.*first_scan_filesystem/ { scanned = 1 }
            /DONE.*loading_editor_layout/ { ready = scanned }
            /SCRIPT ERROR|SHADER ERROR/ { exit 1 }
            /^ERROR:/ {
                if (!ready || seen++ || $0 != "ERROR: Condition \"_sock == -1\" is true. Returning: FAILED") exit 1
                if (getline <= 0 || $0 !~ /at: _inet_open \(drivers\/unix\/net_socket_unix.cpp:[0-9]+\)$/) exit 1
                if (getline <= 0 || $0 != "ERROR: Condition \"err != OK\" is true. Returning: ERR_CANT_CREATE") exit 1
                if (getline <= 0 || $0 !~ /at: listen \(core\/io\/tcp_server.cpp:[0-9]+\)$/) exit 1
            }
        ' "$out/import.log"; then
            check_log "$out/import.log"
        fi
        printf '%s\n' 'Offline import completed with the editor listener unavailable. See import.log.' >&2
    fi
    "$godot" --headless --quit-after 6 >"$out/startup.log" 2>&1
    check_log "$out/startup.log"
else
    "$godot" --headless --import >"$out/import.log" 2>&1
    check_log "$out/import.log"
fi
"$godot" --headless --quit-after 6 --script "$root/tools/verify.gd" 2>&1 | tee "$out/test.log"
grep -q 'failures: 0' "$out/test.log"
check_log "$out/test.log"
"$godot" --headless --quit-after 6 --script "$root/tools/junctions.gd" 2>&1 | tee "$out/junctions.log"
grep -q 'failures: 0' "$out/junctions.log"
check_log "$out/junctions.log"
"$godot" --headless --quit-after 6 --script "$root/tools/story_checks.gd" 2>&1 | tee "$out/story.log"
grep -q 'failures: 0' "$out/story.log"
check_log "$out/story.log"
"$godot" --headless --quit-after 6 --script "$root/tools/v07_checks.gd" 2>&1 | tee "$out/v07.log"
grep -q 'failures: 0' "$out/v07.log"
check_log "$out/v07.log"
"$godot" --headless --quit-after 6 --script "$root/tools/scene_checks.gd" 2>&1 | tee "$out/scene.log"
grep -q 'failures: 0' "$out/scene.log"
check_log "$out/scene.log"
"$godot" --headless --quit-after 6 --script "$root/tools/yard_checks.gd" 2>&1 | tee "$out/yard.log"
grep -q 'failures: 0' "$out/yard.log"
check_log "$out/yard.log"
"$godot" --headless --script "$root/tools/ui_checks.gd" 2>&1 | tee "$out/ui.log"
grep -q 'failures: 0' "$out/ui.log"
check_log "$out/ui.log"
"$godot" --headless --script "$root/tools/fight_checks.gd" 2>&1 | tee "$out/fight.log"
grep -q 'failures: 0' "$out/fight.log"
check_log "$out/fight.log"
for way in good bad; do      # side by side, each takes the better part of a minute
    "$godot" --headless --script "$root/tools/opening_checks.gd" -- "--way=$way" >"$out/opening_$way.log" 2>&1 &
done
wait
for way in good bad; do
    tail -3 "$out/opening_$way.log"
    grep -q 'failures: 0' "$out/opening_$way.log"
    check_log "$out/opening_$way.log"
done
"$godot" --headless --fixed-fps 60 --quit-after 6000 -- "--town-check=$(mktemp -d "$out/walk.XXXXXX")" 2>&1 | tee "$out/walk.log"
grep -q 'Town walk ok=true' "$out/walk.log"
check_log "$out/walk.log"
if [ "$mode" = test ]; then exit 0; fi

proof() {
    local log="$out/$1.log" name="$1"
    shift
    run_visual "$@" --resolution 1280x720 --quit-after 1450 -- "--proof=$out/$name" 2>&1 | tee "$log"
    grep -q 'checked proof ok=true' "$log"
    check_log "$log"
}
town_walk() {
    local dir phase
    dir="$(mktemp -d "$out/$1.XXXXXX")"
    shift
    for phase in check reload; do
        run_visual "$@" --resolution 1280x720 --fixed-fps 60 --disable-vsync --quit-after 6000 -- "--town-$phase=$dir" 2>&1 | tee "$dir/$phase.log"
        grep -q 'Town walk ok=true' "$dir/$phase.log"
        check_log "$dir/$phase.log"
    done
}

if [ "$mode" = proof ] || [ "$mode" = all ]; then
    if [ "$mode" = proof ]; then town_walk town "$godot" --path "$project"; fi
    proof proof "$godot" --path "$project"
    run_visual "$godot" --fixed-fps 60 --quit-after 790 --script "$root/tools/corner_review.gd" -- v0.6 "$out/corners" 2>&1 | tee "$out/corners.log"
    grep -q 'Corner reel reached=4/4 safe=true' "$out/corners.log"
    check_log "$out/corners.log"
    run_visual "$godot" --fixed-fps 60 --quit-after 1260 --script "$root/tools/skyline_review.gd" -- "$out/sky" 2>&1 | tee "$out/sky.log"
    grep -q 'Skyline check ok=true' "$out/sky.log"
    check_log "$out/sky.log"
    run_visual "$godot" --fixed-fps 60 --quit-after 260 --script "$root/tools/sight_review.gd" -- "$out/sight" 2>&1 | tee "$out/sight.log"
    grep -q 'Roof and wall checks ok=true' "$out/sight.log"
    check_log "$out/sight.log"
fi
if [ "$mode" = proof ]; then exit 0; fi
app="$out/Oldshore.app"
if [ "$mode" != bench ]; then
    "$godot" --headless --path "$project" --export-release macOS "$app" >"$out/export.log" 2>&1 || { tail -40 "$out/export.log"; exit 1; }
    check_log "$out/export.log"
    codesign --verify --deep --strict "$app"
    "$godot" --headless --script "$root/tools/licenses.gd" -- "$out/Godot-Notices.txt"
    ditto -c -k --keepParent "$app" "$out/Oldshore-macOS.zip"
    /usr/bin/zip -qj "$out/Oldshore-macOS.zip" "$out/Godot-Notices.txt"
fi
bin="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")"
player="$app/Contents/MacOS/$bin"
if [ "$mode" != bench ]; then
    proof packaged "$player"
    town_walk town "$player"
fi
if [ "$mode" = bench ] || [ "$mode" = all ]; then
    for run in bench bench-fine; do
        MEASURE_GAME=1 run_visual "$player" --resolution "${OUTPUT_SIZE:-1920x1080}" --quit-after 1450 -- "--$run" 2>&1 | tee "$out/$run.log"
        grep -q "checked $run ok=true" "$out/$run.log"
        check_log "$out/$run.log"
    done
fi
