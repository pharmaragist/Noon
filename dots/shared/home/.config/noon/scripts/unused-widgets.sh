#!/usr/bin/env bash
# Report QML widgets in common/widgets that are never referenced elsewhere in the config.
# Usage: unused-widgets.sh [root]   (root defaults to ~/.config/noon)
set -euo pipefail

ROOT="${1:-$HOME/.config/noon}"
WIDGETS="$ROOT/common/widgets"

[ -d "$WIDGETS" ] || { echo "no widgets dir: $WIDGETS" >&2; exit 1; }

count=0
for f in "$WIDGETS"/*.qml; do
  name="$(basename "$f" .qml)"

  # Any mention of the widget name outside its own file (type usage, Foo.qml path, string).
  refs=$(grep -rIl --include='*.qml' --include='*.js' --exclude-dir='.git' \
            -- "$name" "$ROOT" 2>/dev/null | grep -vxF "$f" || true)

  if [ -z "$refs" ]; then
    echo "$name"
    count=$((count + 1))
  fi
done

echo "---" >&2
echo "$count unused widget(s)" >&2
