#!/usr/bin/env bash
set -euo pipefail

out_dir="$HOME/.local/bin"

usage() {
    echo "Usage: $(basename "$0") [-o <target-directory>] <source-directory>"
    echo "Symlinks all files in <source-directory> into <target-directory> (default: $HOME/.local/bin)."
    exit "${1:-1}"
}

while getopts ":o:h" opt; do
    case "$opt" in
        o) out_dir="$OPTARG" ;;
        h) usage 0 ;;
        :) echo "Error: -$OPTARG requires an argument." >&2; usage 1 ;;
        \?) echo "Error: invalid option -$OPTARG" >&2; usage 1 ;;
    esac
done
shift $((OPTIND - 1))

if [[ $# -ne 1 ]]; then
    usage 1
fi

src_dir="$(realpath -m "$1")"
out_dir="$(realpath -m "$out_dir")"

if [[ ! -d "$src_dir" ]]; then
    echo "Error: '$src_dir' is not a directory." >&2
    exit 1
fi

mkdir -p "$out_dir"

count=0
for item in "$src_dir"/*; do
    [[ -e "$item" ]] || continue
    [[ -f "$item" ]] || continue

    name="$(basename "$item")"
    dest="$out_dir/$name"

    ln -sfn "$item" "$dest"
    echo "Linked: $dest -> $item"

    if [[ ! -x "$item" ]]; then
        echo "  Warning: '$name' is not executable (run: chmod +x \"$item\")"
    fi

    ((count++))
done

if [[ $count -eq 0 ]]; then
    echo "No regular files found in '$src_dir'."
else
    echo "Done: linked $count file(s) to $out_dir."
fi
