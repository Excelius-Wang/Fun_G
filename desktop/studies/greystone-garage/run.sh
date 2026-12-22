#!/bin/bash
# Usage: run.sh play | check | shots <dir> | car <dir> [mount|guns] | steps <dir> | film <file.mp4> | compare <file.png> [reference.png]
here="$(cd "$(dirname "$0")" && pwd)"
[ "${1:-}" != car ] || set -- shots "$2" "--car=${3:-yes}"
exec "$here/../scene-kit/run.sh" "$here" "$@"
