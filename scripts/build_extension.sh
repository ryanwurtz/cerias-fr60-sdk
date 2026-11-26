#!/usr/bin/env bash
set -euo pipefail

if (( $# )); then
    echo "Usage: $0" >&2
    exit 2
fi

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
module="$root/fr60"
ghidra=$(cd -- "${GHIDRA_INSTALL_DIR:-$root/.tools/ghidra}" && pwd)
properties="$ghidra/Ghidra/application.properties"
version=$(awk -F= '$1 == "application.version" {print $2}' "$properties")
release=$(awk -F= '$1 == "application.release.name" {print $2}' "$properties")
if [[ -z "$version" || -z "$release" ]]; then
    echo "Missing Ghidra version or release in $properties" >&2
    exit 1
fi
install_dir="${XDG_CONFIG_HOME:-$HOME/.config}/ghidra/ghidra_${version}_${release}/Extensions"

# Serialize clean builds of this module, including replacement of its installed copy.
exec 9<"$module"
flock 9
rm -rf -- "$module/.gradle" "$module/bin" "$module/build" "$module/dist"
(
    cd -- "$module/data"
    "$ghidra/support/sleigh" -i sleighArgs.txt -a languages
)
GHIDRA_INSTALL_DIR="$ghidra" "$ghidra/support/gradle/gradlew" -p "$module" buildExtension

shopt -s nullglob
archives=("$module"/dist/*.zip)
if (( ${#archives[@]} != 1 )); then
    echo "Expected one freshly built extension archive in $module/dist" >&2
    exit 1
fi

# Extract first so packaging failures leave the installed extension usable.
mkdir -p -- "$install_dir"
stage=$(mktemp -d "$install_dir/../.fr60-install.XXXXXXXX")
trap 'if [[ ! -e "$stage/previous" ]]; then rm -rf -- "$stage"; fi' EXIT
unzip -q "${archives[0]}" -d "$stage"
if [[ ! -s "$stage/fr60/data/languages/fr.sla" || ! -s "$stage/fr60/lib/fr60.jar" ]]; then
    echo "Incomplete FR60 module in ${archives[0]}" >&2
    exit 1
fi
if [[ -e "$install_dir/fr60" || -L "$install_dir/fr60" ]]; then
    mv -T -- "$install_dir/fr60" "$stage/previous"
fi
if ! mv -T -- "$stage/fr60" "$install_dir/fr60"; then
    if [[ -e "$stage/previous" || -L "$stage/previous" ]]; then
        mv -T -- "$stage/previous" "$install_dir/fr60"
    fi
    exit 1
fi
rm -rf -- "$stage/previous"
printf 'Installed %s in %s/fr60\n' "${archives[0]}" "$install_dir"
