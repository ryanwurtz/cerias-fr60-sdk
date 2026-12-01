#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

selected=
format=bin
for arg in "$@"; do
    case "$arg" in
        --elf) format=elf ;;
        *)
            if [[ -n $selected || -z $arg || $arg == -* || $arg == */* || $arg == . || $arg == .. ]]; then
                printf 'Unexpected argument: %s\n' "$arg" >&2
                exit 2
            fi
            selected=$arg
            ;;
    esac
done

dirs=(tests/output/*)
if [[ -n $selected ]]; then dirs=("tests/output/$selected"); fi
count=0
for dir in "${dirs[@]}"; do
    folder=${dir##*/}
    program=${folder%-O*}
    elf="$PWD/$dir/$program.elf"
    image="$PWD/$dir/$program.$format"
    if [[ ! -s $elf || ! -s $image ]]; then
        if [[ -z $selected ]]; then continue; fi
        echo "Missing compiled artifacts in $dir" >&2
        exit 1
    fi

    out="$PWD/$dir/$format"
    mkdir -p ghidra_proj "$out"
    loader=(-loader ElfLoader)
    seed=()
    if [[ $format == bin ]]; then
        loader=(-loader BinaryLoader -loader-baseAddr 0x40000)
        entry=$(.tools/cross/bin/fr30-elf-objdump -f "$elf" | awk '/start address/ {print $3}')
        if [[ ! $entry =~ ^0x[[:xdigit:]]+$ ]]; then
            echo "Cannot determine ELF entry point: $elf" >&2
            exit 1
        fi
        seed=(-preScript SeedBootEntry.java "$entry")
    fi

    echo "Decompiling $folder ($format)"
    .tools/ghidra/support/analyzeHeadless "$PWD/ghidra_proj" "fr60-test/$folder" \
        -import "$image" -overwrite "${loader[@]}" -processor FR:BE:32:60 -cspec gcc \
        -scriptPath "$PWD/fr60/ghidra_scripts" -preScript ConfigureAnalysis.java "$format" \
        -preScript ImportMmio.java "$PWD/fr60/ghidra_scripts/boards/mb91f467ba.xml" \
        "${seed[@]}" -postScript ExportDecompiled.java \
        "$out/decomp.c" "$out/disassembly.S" "$out/p-code.txt"
    (( count += 1 ))
done
if (( count == 0 )); then
    echo "No compiled tests available for $format analysis in tests/output" >&2
    exit 1
fi
