#!/bin/bash
# Shared by the Mac replays and the study renderer. Recheck before each window.
run_visual() {
    local screen player="$1"
    shift
    if [ "${FUN_G_BUILTIN_ONLY:-0}" = 1 ]; then
        screen="$(/usr/bin/swift - <<'SWIFT'
import AppKit
import CoreGraphics

// Godot on macOS numbers screens in NSScreen.screens order.
let targets = NSScreen.screens.enumerated().compactMap { index, screen -> Int? in
    guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
    let id = number.uint32Value
    guard CGDisplayIsBuiltin(id) != 0, CGDisplayIsActive(id) != 0,
          CGDisplayIsMain(id) == 0, CGDisplayIsInMirrorSet(id) == 0 else { return nil }
    return index
}
guard targets.count == 1 else { exit(1) }
print(targets[0])
SWIFT
        )" || { echo '找不到独立且非主屏的内建屏幕，已取消开窗。' >&2; return 1; }
        [[ "$screen" =~ ^[0-9]+$ ]] || return 1
        echo "Godot · 内建屏幕 $screen" >&2
        set -- --screen "$screen" --windowed --single-window "$@"
        [ "${FUN_G_SOUND:-0}" = 1 ] || set -- --audio-driver Dummy "$@"   # silent unless someone is there to listen
    fi
    if [ "${MEASURE_GAME:-0}" = 1 ]; then
        /usr/bin/time -l "$player" "$@"
    else
        "$player" "$@"
    fi
}
