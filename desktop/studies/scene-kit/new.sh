#!/bin/bash
# Starts a scene that already runs. Usage: new.sh <folder name>, for example new.sh greystone-noodles
set -euo pipefail
kit="$(cd "$(dirname "$0")" && pwd)"; name="${1:?folder name, for example greystone-noodles}"
[[ "$name" =~ ^[a-z0-9-]+$ ]] || { echo "Use small letters, digits and dashes" >&2; exit 2; }
to="$kit/../$name"
[ ! -e "$to" ] || { echo "$name is already there" >&2; exit 1; }
cp -r "$kit/template" "$to"
sed -i.bak "s/NAME/$name/" "$to/stage.gd" "$to/set/building.gd" && rm "$to/stage.gd.bak" "$to/set/building.gd.bak"
printf '#!/bin/bash\nhere="$(cd "$(dirname "$0")" && pwd)"\nexec "$here/../scene-kit/run.sh" "$here" "$@"\n' > "$to/run.sh"
chmod +x "$to/run.sh"
echo "Made desktop/studies/$name. Try: desktop/studies/$name/run.sh check"
