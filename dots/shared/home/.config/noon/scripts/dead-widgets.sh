#!/usr/bin/env bash
# Aggressive dead-widget scan for ~/.config/noon.
#
# Unlike unused-widgets.sh this one:
#   - resolves the symlinked root and walks common/widgets recursively
#   - strips comments, so a mention in a comment doesn't count as usage
#   - counts real usage only: `Name {` instantiation or `Name.qml` path
#   - builds a reference graph from everything OUTSIDE common/widgets,
#     so widgets used only by other dead widgets are reported too
#   - treats plugin dirs as roots (plugins consume qs.common.widgets)
#   - splits results into DEAD and DYNAMIC (quoted string reference, e.g.
#     Loader source: "Foo" or TweaksData "widget": "Foo" — verify by hand)
#
# Usage: dead-widgets.sh [root] [extra-root...]
set -euo pipefail

ROOT="$(realpath "${1:-$HOME/.config/noon}")"
shift || true
WIDGETS="$ROOT/common/widgets"
[ -d "$WIDGETS" ] || { echo "no widgets dir: $WIDGETS" >&2; exit 1; }

# Extra roots: dirs outside noon that legitimately import its widgets.
EXTRA_ROOTS=()
for d in "$@"; do [ -d "$d" ] && EXTRA_ROOTS+=("$(realpath "$d")"); done
for d in "$HOME/.noon_plugins"; do [ -d "$d" ] && EXTRA_ROOTS+=("$(realpath "$d")"); done

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
STRIPPED="$TMP/src"
mkdir -p "$STRIPPED"

# 1. Copy every qml/js under the roots with comments stripped (flat temp names).
declare -A TEMP2ORIG
copy_tree() {
  local dir="$1"
  while IFS= read -r -d '' f; do
    local flat="${f//\//%2F}"
    perl -0777 -pe 's{/\*.*?\*/}{}gs; s{(?<!:)//[^\n]*}{}g' "$f" > "$STRIPPED/$flat"
    TEMP2ORIG["$flat"]="$f"
  done < <(find -L "$dir" -type f \( -name '*.qml' -o -name '*.js' \) -print0 2>/dev/null)
}
copy_tree "$ROOT"
for d in "${EXTRA_ROOTS[@]}"; do copy_tree "$d"; done

# 2. Widget list (recursive), longest names first so alternation can't under-match.
mapfile -t WIDGET_FILES < <(find "$WIDGETS" -type f -name '*.qml' | sort)
declare -A NAME2FILE
for f in "${WIDGET_FILES[@]}"; do NAME2FILE["$(basename "$f" .qml)"]="$f"; done
mapfile -t NAMES < <(printf '%s\n' "${!NAME2FILE[@]}" | awk '{print length, $0}' | sort -rn | cut -d' ' -f2-)
ALT="$(IFS='|'; echo "${NAMES[*]}")"

# 3. All instantiation / file-path references, one rg pass over the stripped tree.
declare -A REFERRERS   # name -> newline list of original files using it
while IFS=: read -r flat match; do
  orig="${TEMP2ORIG[$flat]}"
  name="${match%%[ {.]*}"
  [ "$orig" = "${NAME2FILE[$name]:-}" ] && continue
  REFERRERS["$name"]+="$orig"$'\n'
done < <(cd "$STRIPPED" && rg -o -N -H --no-heading "\\b($ALT)(\\s*\\{|\\s*\\.qml)" . 2>/dev/null | sed 's|^\./||')

# 4. Reachability: roots are all files outside common/widgets, then fixed point.
declare -A LIVE_FILE LIVE_NAME
while IFS= read -r -d '' f; do
  case "$f" in "$WIDGETS"/*) ;; *) LIVE_FILE["$f"]=1 ;; esac
done < <(find -L "$ROOT" -type f \( -name '*.qml' -o -name '*.js' \) -print0 2>/dev/null)
for d in "${EXTRA_ROOTS[@]}"; do
  while IFS= read -r -d '' f; do LIVE_FILE["$f"]=1; done \
    < <(find -L "$d" -type f \( -name '*.qml' -o -name '*.js' \) -print0 2>/dev/null)
done

changed=1
while [ "$changed" = 1 ]; do
  changed=0
  for name in "${NAMES[@]}"; do
    [ -n "${LIVE_NAME[$name]:-}" ] && continue
    while IFS= read -r ref; do
      [ -z "$ref" ] && continue
      if [ -n "${LIVE_FILE[$ref]:-}" ]; then
        LIVE_NAME["$name"]=1
        LIVE_FILE["${NAME2FILE[$name]}"]=1
        changed=1
        break
      fi
    done <<< "${REFERRERS[$name]:-}"
  done
done

# 5. Classify dead ones: quoted mention in a live file = dynamic string usage.
declare -A LIVE_FLAT
for k in "${!TEMP2ORIG[@]}"; do
  [ -n "${LIVE_FILE[${TEMP2ORIG[$k]}]:-}" ] && LIVE_FLAT["$k"]=1
done

DEAD=() DYNAMIC=()
for name in "${NAMES[@]}"; do
  [ -n "${LIVE_NAME[$name]:-}" ] && continue
  hits=$(cd "$STRIPPED" && rg -n --no-heading -m 3 "[\"']${name}(\\.qml)?[\"']" . 2>/dev/null \
           | sed 's|^\./||' | while IFS=: read -r f line rest; do
               [ -n "${LIVE_FLAT[$f]:-}" ] && printf '%s:%s: %s\n' "${TEMP2ORIG[$f]}" "$line" "$(echo "$rest" | sed 's/^ *//')"
             done | head -3 || true)
  if [ -n "$hits" ]; then DYNAMIC+=("$name"); else DEAD+=("$name"); fi
  eval "HITS_$name=\$hits"
done

echo "root: $ROOT"
echo "extra roots: ${EXTRA_ROOTS[*]:-none}"
echo "scanned ${#WIDGET_FILES[@]} widget files"
echo
echo "DEAD (no instantiation, no string reference) — ${#DEAD[@]}"
for name in "${DEAD[@]}"; do
  echo "  ${NAME2FILE[$name]#"$ROOT"/}"
done
echo
echo "DYNAMIC (only a quoted string references it) — ${#DYNAMIC[@]}"
for name in "${DYNAMIC[@]}"; do
  echo "  ${NAME2FILE[$name]#"$ROOT"/}"
  var="HITS_$name"; echo "${!var}" | sed 's/^/      /'
done
