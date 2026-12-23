#!/bin/bash
# Usage: run.sh play | check | shots <dir> | car <dir> [mount|guns] | steps <dir> | film <file.mp4> [film|cal|peek] [seconds] | live <file.mp4> [view] [seconds] | compare <out.png> <benchmark.png>
here="$(cd "$(dirname "$0")" && pwd)"
[ "${1:-}" != car ] || set -- shots "$2" "--car=${3:-yes}"
exec "$here/../scene-kit/run.sh" "$here" "$@"
