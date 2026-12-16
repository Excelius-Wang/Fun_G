#!/bin/bash
# Recreate standalone Godot projects without touching the playable game.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cd "$here/../../.."
base=f9c9bf1cd32749bdcbe688105d4ef3eab9d86324
if ! git cat-file -e "$base:desktop/godot" 2>/dev/null; then
    echo "需要包含 $base 的 Git 历史。浅克隆请先补齐该版本。" >&2
    exit 1
fi
mkdir -p desktop/build
out="$(mktemp -d desktop/build/studies.XXXXXXXX)"
mkdir "$out/base"
git archive "$base:desktop/godot" | tar -xf - -C "$out/base"
for name in shore-light old-shore world-style court-study home-study; do
    case "$name" in
        shore-light|old-shore) parent="$out/base" ;;
        *) parent="$out/old-shore/source" ;;
    esac
    dest="$out/$name/source"
    mkdir -p "$dest"
    cp -R "$parent/." "$dest/"
    git apply --directory="$dest" "$here/$name/changes.patch"
    cp -R "$here/$name/source/." "$dest/"
done
echo "$PWD/$out"
