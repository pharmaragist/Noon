#!/usr/bin/env bash
set -euo pipefail

cmd="${1:-}"
shift || true

if [[ ! "$cmd" =~ ^(check|update)$ || $# -eq 0 ]]; then
  echo "Usage: $0 {check|update} pkg1 [pkg2 ...]" >&2
  exit 1
fi

launch_terminal() {
  : "${TERMINAL:?TERMINAL is not set}"
  "$TERMINAL" -e bash -c "$1; echo; read -rp 'Press Enter to close...'" >/dev/null 2>&1 &
}

print_json() {
  local upgradable="$1"
  shift
  local first=true
  printf '{'
  for pkg in "$@"; do
    $first || printf ','
    first=false
    if printf '%s\n' "$upgradable" | grep -Fxq "$pkg"; then
      printf '\n  "%s": true' "$pkg"
    else
      printf '\n  "%s": false' "$pkg"
    fi
  done
  printf '\n}\n'
}

quoted_pkgs=$(printf '%q ' "$@")

if command -v apt >/dev/null 2>&1; then
  if [[ "$cmd" == "check" ]]; then
    sudo apt update -qq >/dev/null
    upgradable=$(apt list --upgradable "$@" 2>/dev/null | awk -F/ '!/^Listing/ && NF { print $1 }')
    print_json "$upgradable" "$@"
  else
    launch_terminal "sudo apt update && sudo apt install --only-upgrade ${quoted_pkgs}"
  fi

elif command -v dnf >/dev/null 2>&1; then
  if [[ "$cmd" == "check" ]]; then
    rc=0
    out=$(dnf check-upgrade -C "$@" 2>/dev/null) || rc=$?
    if [[ $rc -ne 0 && $rc -ne 100 ]]; then
      exit "$rc"
    fi
    upgradable=$(printf '%s\n' "$out" | awk 'NF>=3 { sub(/\.[^.]+$/, "", $1); print $1 }')
    print_json "$upgradable" "$@"
  else
    launch_terminal "sudo dnf upgrade ${quoted_pkgs}"
  fi

elif command -v pacman >/dev/null 2>&1; then
  if [[ "$cmd" == "check" ]]; then
    if command -v checkupdates >/dev/null 2>&1; then
      upgradable=$(checkupdates 2>/dev/null | awk '{ print $1 }' || true)
    else
      upgradable=$(pacman -Qu "$@" 2>/dev/null | awk '{ print $1 }' || true)
    fi
    print_json "$upgradable" "$@"
  else
    launch_terminal "sudo pacman -Syu --needed ${quoted_pkgs}"
  fi

elif command -v zypper >/dev/null 2>&1; then
  if [[ "$cmd" == "check" ]]; then
    sudo zypper refresh -q >/dev/null
    upgradable=$(zypper list-updates 2>/dev/null | awk -F'|' 'NF>=5 { gsub(/^[ \t]+|[ \t]+$/, "", $3); print $3 }')
    print_json "$upgradable" "$@"
  else
    launch_terminal "sudo zypper refresh && sudo zypper update ${quoted_pkgs}"
  fi

elif command -v apk >/dev/null 2>&1; then
  if [[ "$cmd" == "check" ]]; then
    sudo apk update -q >/dev/null
    upgradable=$(apk version -l '<' 2>/dev/null | awk '{ sub(/-[0-9].*$/, "", $1); print $1 }')
    print_json "$upgradable" "$@"
  else
    launch_terminal "sudo apk update && sudo apk upgrade ${quoted_pkgs}"
  fi

else
  echo "No supported package manager found." >&2
  exit 1
fi
