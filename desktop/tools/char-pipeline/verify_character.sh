#!/bin/bash
set -euo pipefail
# Oldshore Character Factory — One-Command Pack, Gate & 2K 60fps Audition Runner
# Usage:
#   desktop/tools/char-pipeline/verify_character.sh <spec.json> [pack|smoke|video|play|all]

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <spec.json> [pack|smoke|video|play|all]" >&2
  exit 2
fi

here="$(cd "$(dirname "$0")" && pwd)"
desktop="$(cd "$here/../.." && pwd)"
root="$(cd "$desktop/.." && pwd)"
export FUN_G_BUILTIN_ONLY="${FUN_G_BUILTIN_ONLY:-1}"

spec="$1"
mode="${2:-smoke}"

read_spec_field() {
  /usr/bin/python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d.get(sys.argv[2], ""))' "$spec" "$1"
}

char_id="$(read_spec_field character_id)"
out_dir="$(read_spec_field out_dir)"
[[ -z "$out_dir" ]] && out_dir="$desktop/build/char-$char_id"
[[ "$out_dir" != /* ]] && out_dir="$root/$out_dir"

i1_dir="$desktop/studies/party-duo"
lookdev_dir="$desktop/studies/hd2d-lookdev"
pack="$desktop/build/reuse-street/Oldshore.app/Contents/Resources/Oldshore.pck"
engine="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
offscreen="${METAL_RUNNER:-$desktop/build/greystone-dusk/godot-4.8-stable/bin/godot.macos.template_debug.arm64}"

ensure_pack() {
  if [[ ! -r "$pack" ]]; then
    (cd "$root" && desktop/studies/reuse-street/macos.sh build)
  fi
}

run_pack() {
  /usr/bin/python3 "$here/pack_character.py" --spec "$spec" --out-dir "$out_dir"
}

run_audition() {
  local amode="$1"
  ensure_pack
  local log="$out_dir/audition_${amode}.log"
  "$offscreen" --headless --rendering-driver metal --rendering-method mobile \
    --fixed-fps 60 --quit-after 900 \
    --main-pack "$pack" --script "$here/audition_actor.gd" -- "$out_dir" "$char_id" "$i1_dir" "$lookdev_dir" "$amode" >"$log" 2>&1 || { tail -30 "$log"; exit 1; }
  tail -6 "$log"
  if grep -E 'SCRIPT ERROR|^ERROR:|SHADER ERROR' "$log"; then exit 1; fi
  grep -q "audition PASS char $char_id" "$log"

  if [[ "$amode" == "video" ]]; then
    local ff="${FFMPEG:-$(command -v ffmpeg || true)}"
    if [[ ! -x "$ff" ]]; then
      ff="$desktop/build/greystone-dusk/env/bin/python"
      ff="$("$ff" -c 'import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())')"
    fi
    "$ff" -v error -y -f rawvideo -pix_fmt rgb24 -video_size 680x510 -framerate 60 \
      -i "$out_dir/${char_id}_audition_close.rgb" \
      -vf "scale=1360:1020:flags=neighbor" \
      -an -c:v libx264 -pix_fmt yuv420p -preset fast -crf 15 -movflags +faststart -r 60 \
      "$out_dir/${char_id}_audition_closeup.mp4"
    "$ff" -v error -xerror -i "$out_dir/${char_id}_audition_closeup.mp4" -f null -
    rm -f "$out_dir/${char_id}_audition_close.rgb"
    ls -lh "$out_dir/${char_id}_audition_closeup.mp4"
  fi
}

case "$mode" in
  pack)
    run_pack
    ;;
  smoke)
    run_pack
    run_audition smoke
    ;;
  video)
    run_pack
    run_audition video
    ;;
  play)
    ensure_pack
    source "$desktop/tools/display.sh"
    run_visual "$engine" --maximized \
      --main-pack "$pack" --script "$here/audition_actor.gd" -- "$out_dir" "$char_id" "$i1_dir" "$lookdev_dir" play
    ;;
  all)
    run_pack
    run_audition video
    ;;
  *)
    echo "Unknown mode: $mode" >&2
    exit 2
    ;;
esac
