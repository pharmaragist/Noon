#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="/boot/grub2/themes/noon"

if [[ -n "${1:-}" ]]; then
  GFXMODE="$1"
else
  echo "Select GRUB resolution:"
  select res in \
    "1920x1080x32 (1080p)" \
    "2560x1440x32 (1440p)" \
    "2560x1600x32 (16:10 WQXGA)" \
    "3840x2160x32 (4K)" \
    "1366x768x32 (768p)" \
    "auto" \
    "Custom"; do
    case "$REPLY" in
    1)
      GFXMODE="1920x1080x32"
      break
      ;;
    2)
      GFXMODE="2560x1440x32"
      break
      ;;
    3)
      GFXMODE="2560x1600x32"
      break
      ;;
    4)
      GFXMODE="3840x2160x32"
      break
      ;;
    5)
      GFXMODE="1366x768x32"
      break
      ;;
    6)
      GFXMODE="auto"
      break
      ;;
    7)
      read -rp "Enter resolution (e.g. 1920x1200x32): " GFXMODE
      [[ -n "$GFXMODE" ]] && break
      ;;
    *) echo "Invalid choice." ;;
    esac
  done
fi

WIDTH="${GFXMODE%%x*}"
IS_HIDPI=0
if [[ "$WIDTH" =~ ^[0-9]+$ ]] && ((WIDTH >= 2560)); then
  IS_HIDPI=1
fi

sudo mkdir -p "$TARGET"

if ((IS_HIDPI == 1)); then
  sudo cp "${DIR}/theme-hidpi.txt" "${TARGET}/theme.txt"
  sudo cp "${DIR}/logo-hidpi.png" "${TARGET}/logo.png"
else
  sudo cp "${DIR}/theme.txt" "${TARGET}/theme.txt"
  sudo cp "${DIR}/logo.png" "${TARGET}/logo.png"
fi

FONT_SRC=""
for candidate in \
  /usr/share/fonts/google-noto-sans-mono-fonts/NotoSansMono-Regular.ttf \
  /usr/share/fonts/liberation-mono/LiberationMono-Regular.ttf \
  /usr/share/fonts/dejavu-sans-mono-fonts/DejaVuSansMono.ttf; do
  if [[ -f "$candidate" ]]; then
    FONT_SRC="$candidate"
    break
  fi
done

if [[ -n "$FONT_SRC" ]]; then
  if ((IS_HIDPI == 1)); then
    sudo grub2-mkfont -s 28 -n "NoonMono" -o "${TARGET}/noon-28.pf2" "$FONT_SRC"
    sudo grub2-mkfont -s 22 -n "NoonMono" -o "${TARGET}/noon-22.pf2" "$FONT_SRC"
  else
    sudo grub2-mkfont -s 16 -n "NoonMono" -o "${TARGET}/noon-16.pf2" "$FONT_SRC"
    sudo grub2-mkfont -s 14 -n "NoonMono" -o "${TARGET}/noon-14.pf2" "$FONT_SRC"
  fi
else
  sudo sed -i 's/NoonMono Regular [0-9]*/Fixed Regular 14/g' "${TARGET}/theme.txt"
fi

set_grub_var() {
  local key="$1"
  local val="$2"
  if grep -q "^${key}=" /etc/default/grub; then
    sudo sed -i "s|^${key}=.*|${key}=\"${val}\"|" /etc/default/grub
  else
    echo "${key}=\"${val}\"" | sudo tee -a /etc/default/grub >/dev/null
  fi
}

set_grub_var "GRUB_THEME" "${TARGET}/theme.txt"
set_grub_var "GRUB_GFXMODE" "${GFXMODE}"

sudo sed -i 's/^GRUB_TERMINAL_OUTPUT="console"/#GRUB_TERMINAL_OUTPUT="console"/' /etc/default/grub
sudo sed -i 's/^GRUB_TERMINAL_OUTPUT=console/#GRUB_TERMINAL_OUTPUT=console/' /etc/default/grub

sudo grub2-mkconfig -o /boot/grub2/grub.cfg
echo "Installed Noon GRUB theme (${GFXMODE}, HiDPI=${IS_HIDPI})."
