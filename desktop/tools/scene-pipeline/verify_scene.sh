#!/bin/bash
# One-command Scene Factory v1.2 verification runner.
# Usage:
#   desktop/tools/scene-pipeline/verify_scene.sh [--pack <spec.json>] [--visual]
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/../../.." && pwd)"
cd "$repo_root"

pack_spec=""
run_visual=0
while [ $# -gt 0 ]; do
    case "$1" in
        --pack)
            pack_spec="${2:-}"
            shift 2
            ;;
        --visual)
            run_visual=1
            shift
            ;;
        *)
            echo "Usage: $0 [--pack <spec.json>] [--visual]" >&2
            exit 2
            ;;
    esac
done

if [ -n "$pack_spec" ]; then
    echo "==> Packing scene manifest: $pack_spec"
    python3 desktop/tools/pack_prop_card.py --manifest "$pack_spec"
fi

echo "==> Running full headless test & Scene Factory gates (macos.sh test)"
desktop/tools/macos.sh test

if [ "$run_visual" -eq 1 ]; then
    godot_bin="${GODOT:-$(command -v godot || true)}"
    if [ ! -x "$godot_bin" ]; then
        echo "Godot 4.8 binary not found for visual capture." >&2
        exit 1
    fi
    out_dir="$repo_root/desktop/build/v07-tour"
    mkdir -p "$out_dir"
    echo "==> Running Lavapipe Mobile visual tour -> $out_dir"
    VK_ICD_FILENAMES="${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.x86_64.json}" \
      xvfb-run -a -s "-screen 0 1280x720x24" \
      "$godot_bin" --path "$repo_root/desktop/godot" --rendering-driver vulkan --rendering-method mobile \
      --script "$repo_root/desktop/tools/capture_v07_tour.gd" -- "$out_dir"
fi
