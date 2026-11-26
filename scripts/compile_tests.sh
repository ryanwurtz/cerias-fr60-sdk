#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: $0 [TEST] [--no-startup] [-OLEVEL]"
    echo "Compile tests/src/TEST.c, or all tests if no name is given."
    echo "Startup is included by default. Optimization defaults to -O0."
}

selected=
startup=ON
optimization=0
for arg in "$@"; do
    case "$arg" in
        -h|--help) usage; exit 0 ;;
        --no-startup) startup=OFF ;;
        -O[0123gsz]|-Ofast) optimization=${arg#-O} ;;
        *)
            if [[ -n $selected || -z $arg || $arg == -* || $arg == */* || $arg == . || $arg == .. ]]; then
                usage >&2
                exit 2
            fi
            selected=$arg
            ;;
    esac
done

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cross_prefix=${CROSS_PREFIX:-$root/.tools/cross/bin/fr30-elf-}
export LC_ALL=C
if [[ -n $selected ]]; then
    source="$root/tests/src/$selected.c"
    if [[ ! -f "$source" ]]; then
        echo "Unknown test '$selected': expected $source" >&2
        exit 1
    fi
    sources=("$source")
else
    shopt -s nullglob
    sources=("$root"/tests/src/*.c)
fi
if (( ${#sources[@]} == 0 )); then
    echo "No test sources in $root/tests/src" >&2
    exit 1
fi

# CMake reconfigures the shared build tree for each program.
build_dir="$root/build/tests"
mkdir -p "$build_dir"
exec 9<"$build_dir"
flock 9
for source in "${sources[@]}"; do
    program=${source##*/}
    program=${program%.c}
    out="$root/tests/output/$program-O$optimization"
    cmake -S "$root/sdk" -B "$build_dir" \
        -DCMAKE_TOOLCHAIN_FILE="$root/sdk/fr60-toolchain.cmake" \
        -DCROSS_PREFIX="$cross_prefix" \
        -DFR60_TEST_PROGRAM="$program" \
        -DFR60_OPT_LEVEL="$optimization" \
        -DFR60_INCLUDE_STARTUP="$startup"
    cmake --build "$build_dir" --target "$program"
    "${cross_prefix}objcopy" -O binary "$out/$program.elf" "$out/$program.bin"
    "${cross_prefix}objdump" -d "$out/$program.elf" > "$out/objdump.S"
done
echo "Compiled ${#sources[@]} test(s) in $root/tests/output."
