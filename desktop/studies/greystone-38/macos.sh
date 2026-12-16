#!/bin/bash
# Usage: macos.sh [test|stills|film|play|build|cast] [people]
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../../.."
source "$PWD/desktop/tools/display.sh"
export FUN_G_BUILTIN_ONLY="${FUN_G_BUILTIN_ONLY:-1}"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
if [ ! -x "$godot" ]; then godot="$(command -v godot)"; fi
mode="${1:-test}"
variant="${2:-street}"
case "$mode" in test|stills|film|play|build) ;; cast) variant=people ;; *) exit 2 ;; esac
case "$variant" in people|street) ;; *) exit 2 ;; esac
if [ "$mode" = film ] || [ "$mode" = cast ]; then
    encoder="${FFMPEG:-$(command -v ffmpeg || true)}"
    [ -x "$encoder" ] || { echo '请将 FFMPEG 设为 ffmpeg 的可执行路径。' >&2; exit 1; }
fi
base=d186e4f3fe405ca9e1ac20f544de5cddc4af27b5
git cat-file -e "$base:desktop/godot"
mkdir -p desktop/build
dest="$(mktemp -d desktop/build/greystone-38.XXXXXXXX)"
out="$PWD/$dest"
echo "$out"

# Both copies have the same movement, camera, collision and quest code.
mkdir -p "$out"/{a,b,shots-a,shots-b}
git archive "$base:desktop/godot" | tar -xf - -C "$out/a"
cp -R "$out/a/." "$out/b/"
art="$here/../v06/old-shore"
git apply --directory="$dest/b" --exclude='*project.godot' "$art/changes.patch"
cp -R "$art/source/world/." "$out/b/world/"
git apply --directory="$dest/b" "$here/changes.patch"
cp "$here/shaders/low_sun.gdshader" "$out/b/shaders/"
# Even a direct launch of the generated project must not use the player's slot.
for version in a b; do
    sed -i '' "s@custom_user_dir_name=\"Fun_G\"@custom_user_dir_name=\"Fun_G_Greystone38_$version\"@" "$out/$version/project.godot"
    grep -q "custom_user_dir_name=\"Fun_G_Greystone38_$version\"" "$out/$version/project.godot"
done
sed -i '' 's/org.fung.greystone.people/org.fung.greystone.study38/' "$out/b/export_presets.cfg"

if [ "$variant" = people ]; then
    # A is now the previous 38-degree visual study. Keep it and B in separate slots.
    cp -R "$out/b/." "$out/a/"
    sed -i '' 's/Fun_G_Greystone38_b/Fun_G_Greystone38_a/' "$out/a/project.godot"
    cp "$here"/people/actors/*.gd "$out/b/actors/"
    cp "$here"/people/art/*.png "$here"/people/art/*.png.import "$out/b/art/"
    git apply --directory="$dest/b" "$here/people/people.patch"
fi

checked() {
    local log="$out/$1.log"
    shift
    "$@" > "$log" 2>&1 || { tail -25 "$log" >&2; exit 1; }
    if grep -E 'SCRIPT ERROR|^ERROR:|SHADER ERROR' "$log" >&2; then exit 1; fi
}
for version in a b; do
    checked "import-$version" "$godot" --headless --path "$out/$version" --import
    if [ "$variant" = people ]; then
        checked "sprites-$version" "$godot" --headless --path "$out/$version" --quit-after 8 \
            --script "$here/people/lineup.gd" -- "$out/shots-$version"
        grep 'verified 660 frames' "$out/sprites-$version.log"
    fi
    if [ "$mode" = play ] || [ "$mode" = build ] || [ "$mode" = cast ]; then continue; fi
    if [ "$mode" = test ]; then
        cmd=("$godot" --headless)
    else
        cmd=(run_visual "$godot" --resolution 960x540 --fixed-fps 60 --disable-vsync)
    fi
    checked "route-$version" "${cmd[@]}" --path "$out/$version" --quit-after 2300 \
        --script "$here/route.gd" -- "$out/shots-$version" "$mode"
    grep '38 degree route ok=true' "$out/route-$version.log"
done
if [ "$mode" = play ]; then
    run_visual "$godot" --path "$out/b" --resolution 1920x1080
elif [ "$mode" = cast ]; then
    dir="$out/dialogue"
    mkdir "$dir"
    checked cast run_visual "$godot" --path "$out/b" --resolution 1280x720 --fixed-fps 60 \
        --disable-vsync --quit-after 4000 -- "--town-check=$dir" --linger --cast-reel
    grep 'Town walk ok=true' "$out/cast.log"
    grep 'Captured town frames' "$out/cast.log"
    "$encoder" -loglevel error -f rawvideo -pix_fmt rgb24 -s 1280x720 -framerate 60 \
        -i "$dir/talk.rgb" -c:v libx264 -preset veryfast -pix_fmt yuv420p -crf 14 \
        -movflags +faststart "$out/people.mp4"
    rm "$dir/talk.rgb"
elif [ "$mode" = build ]; then
    app="$out/Greystone38.app"
    checked export "$godot" --headless --path "$out/b" --export-release macOS "$app"
    codesign --verify --deep --strict "$app"
    checked notices "$godot" --headless --script "$PWD/desktop/tools/licenses.gd" -- "$out/Godot-Notices.txt"
    bin="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Contents/Info.plist")"
    checked release run_visual "$app/Contents/MacOS/$bin" --resolution 1280x720 --quit-after 1450 -- "--proof=$out/release"
    grep 'checked proof ok=true' "$out/release.log"
    if [ "$variant" = people ]; then
        for part in check reload; do
            checked "$part" run_visual "$app/Contents/MacOS/$bin" --resolution 1280x720 \
                --fixed-fps 60 --disable-vsync --quit-after 3600 -- "--town-$part=$out/dialogue"
            grep 'Town walk ok=true' "$out/$part.log"
        done
    fi
else
    cmp "$out/shots-a/path.txt" "$out/shots-b/path.txt"
    echo "Matched camera and movement on all 960 frames."
fi
if [ "$mode" = film ]; then
    raw=(-f rawvideo -pix_fmt rgb24 -s 960x540 -framerate 60)
    encode=(-c:v libx264 -preset veryfast -pix_fmt yuv420p -crf 14 -movflags +faststart)
    for version in a b; do
        file="$out/shots-$version/frames.rgb"
        [ "$(stat -f %z "$file")" = "$((960*540*3*960))" ]
        "$encoder" -loglevel error "${raw[@]}" -i "$file" "${encode[@]}" "$out/$version.mp4"
    done
    "$encoder" -loglevel error "${raw[@]}" -i "$out/shots-a/frames.rgb" \
        "${raw[@]}" -i "$out/shots-b/frames.rgb" -filter_complex vstack "${encode[@]}" "$out/compare.mp4"
    rm "$out/shots-a/frames.rgb" "$out/shots-b/frames.rgb"
fi
