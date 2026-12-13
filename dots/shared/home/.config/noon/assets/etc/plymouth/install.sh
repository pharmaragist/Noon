#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="/usr/share/plymouth/themes/noon"

if [[ ! -f "${DIR}/logo.png" ]]; then
    echo "Missing logo.png in ${DIR}" >&2
    exit 1
fi

sudo mkdir -p "$TARGET"
sudo cp "${DIR}/noon.plymouth" "${DIR}/noon.script" "${DIR}/logo.png" "$TARGET/"
sudo plymouth-set-default-theme noon -R
