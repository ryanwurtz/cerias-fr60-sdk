#!/usr/bin/env bash
set -euo pipefail
if (( $# )); then printf 'Unexpected argument: %s\n' "$1" >&2; exit 2; fi

cd "$(dirname "$0")/../fr60"
export GHIDRA_INSTALL_DIR="$PWD/../.tools/ghidra"
install_dir="$HOME/.config/ghidra/ghidra_12.1.4_PUBLIC/Extensions"

rm -rf -- .gradle bin build dist
(cd data && "$GHIDRA_INSTALL_DIR/support/sleigh" -i sleighArgs.txt -a languages)
"$GHIDRA_INSTALL_DIR/support/gradle/gradlew" buildExtension

cd dist
shopt -s nullglob
archives=(ghidra_*_fr60.zip)
if (( ${#archives[@]} != 1 )); then
    echo "Expected one FR60 extension ZIP in $PWD" >&2
    exit 1
fi
archive=${archives[0]}

unzip -tq "$archive" >/dev/null
mkdir -p -- "$install_dir"
rm -rf -- "$install_dir/fr60"
unzip -q "$archive" -d "$install_dir"
echo "Installed $archive in $install_dir/fr60"
