#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

test_name=
startup=ON
optimization=0
for arg in "$@"; do
    case "$arg" in
        --no-startup) startup=OFF ;;
        -O[0123gsz]|-Ofast) optimization=${arg#-O} ;;
        *)
            if [[ -n $test_name || -z $arg || $arg == -* || $arg == */* ]]; then
                printf 'Unexpected argument: %s\n' "$arg" >&2
                exit 2
            fi
            test_name=$arg
            ;;
    esac
done

sources=(tests/src/*.c)
if [[ -n $test_name ]]; then sources=("tests/src/$test_name.c"); fi
if [[ ! -f ${sources[0]} ]]; then
    echo "No test source matching ${sources[0]}" >&2
    exit 1
fi

exec 9<sdk
flock 9
prefix="$PWD/.tools/cross/bin/fr30-elf-"
for source in "${sources[@]}"; do
    program=$(basename "$source" .c)
    out="tests/output/$program-O$optimization"
    cmake -S sdk -B build/tests -DCMAKE_TOOLCHAIN_FILE="$PWD/sdk/fr60-toolchain.cmake" \
        -DCROSS_PREFIX="$prefix" -DFR60_TEST_PROGRAM="$program" \
        -DFR60_OPT_LEVEL="$optimization" -DFR60_INCLUDE_STARTUP="$startup"
    cmake --build build/tests --target "$program"
    "${prefix}objcopy" -O binary "$out/$program.elf" "$out/$program.bin"
    "${prefix}objdump" -d "$out/$program.elf" > "$out/objdump.S"
done
echo "Compiled ${#sources[@]} test(s) in tests/output."
