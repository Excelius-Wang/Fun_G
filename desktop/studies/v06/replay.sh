#!/bin/bash
# Render into fresh, disposable projects. Never save over the original captures.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
source "$here/../../tools/display.sh"
godot="${GODOT:-$HOME/Applications/FunG-tools/Godot-4.8.app/Contents/MacOS/Godot}"
if [ ! -x "$godot" ]; then godot="$(command -v godot)"; fi
out="$("$here/restore.sh")"
echo "$out"

checked() {
    local log="$out/$1.log"
    shift
    "$@" > "$log" 2>&1 || { tail -30 "$log"; exit 1; }
    if grep -E 'SCRIPT ERROR|^ERROR:|SHADER ERROR' "$log"; then exit 1; fi
}
for name in shore-light old-shore world-style court-study home-study; do
    checked "$name/import" "$godot" --headless --path "$out/$name/source" --import
done

render() {
    local project="$out/$1/source" script="$here/$2.gd" dest="$out/$3" last="$4" log="$3"
    shift 4
    mkdir -p "$dest"
    checked "$log" run_visual "$godot" --path "$project" --resolution 960x540 \
        --fixed-fps 60 --disable-vsync --quit-after 950 --script "$script" -- "$dest" "$@"
    test -s "$dest/$last.png"
}
render shore-light shore-light/study shore-light/stills end
render old-shore old-shore/study old-shore/stills next
render old-shore world-style/straight/angles world-style/straight high
render world-style world-style/source/worldstudy world-style/views coast-cruise forest frost flats coast views
render old-shore court-study/shots court-study/a town
render court-study court-study/shots court-study/b town
render home-study home-study/tour home-study/shots drawer

cp "$out/shore-light/stills/balance.png" "$out/old-shore/stills/previous.png"
cp "$out/old-shore/stills/noon.png" "$out/world-style/views/grey.png"
for name in world-style court-study; do
    dest="$out/$name"
    if [ "$name" = world-style ]; then dest="$dest/views"; fi
    checked "$name/sheet" "$godot" --headless --path "$out/$name/source" --script "$here/$name/sheet.gd" -- "$dest"
done
cp "$here/old-shore/card.html" "$out/old-shore/"
(cd "$out/old-shore" && python3 "$here/old-shore/pack.py")
(cd "$out/world-style" && python3 "$here/world-style/pack.py")
echo "样片输出完成 $out"
