#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ! "${1:-}" =~ ^[A-Za-z0-9_][A-Za-z0-9_-]*$ ]]; then
    echo "Expected a compiled build folder" >&2
    exit 2
fi

folder=$1
shift
runner_args=(--uart-terminal)
max_instructions=18446744073709551615
while (($#)); do
    case "$1" in
        --trace)
            runner_args+=(--trace)
            shift
            ;;
        --max-instructions)
            if (($# < 2)); then
                printf 'Missing value for --max-instructions\n' >&2
                exit 2
            fi
            max_instructions=$2
            shift 2
            ;;
        *)
            printf 'Unknown argument: %s\n' "$1" >&2
            exit 2
            ;;
    esac
done

out="$PWD/tests/output/$folder"
program=${folder%-O*}
elf="$out/$program.elf"
bin="$out/$program.bin"
if [[ ! -f "$bin" ]]; then
    printf 'Missing artifact: %s. Build it with scripts/compile_tests.sh.\n' "$bin" >&2
    exit 1
fi

entry=$(.tools/cross/bin/fr30-elf-objdump -f "$elf" | awk '/start address/ {print $3}')
stop=$(.tools/cross/bin/fr30-elf-nm --defined-only "$elf" | awk '$3 == "__emulator_exit" {print "0x" $1}')
if [[ ! "$entry" =~ ^0x[[:xdigit:]]+$ || ! "$stop" =~ ^0x[[:xdigit:]]+$ ]]; then
    echo 'Could not resolve ELF entry or __emulator_exit. Rebuild with startup enabled (the compile_tests.sh default).' >&2
    exit 1
fi

cd styx-emulator
exec cargo run --quiet --locked -p fr60-runner -- --bin "$bin" --base 0x40000 \
    --entry "$entry" --sp 0x30000 --stop "$stop" --max-instructions "$max_instructions" \
    "${runner_args[@]}"
