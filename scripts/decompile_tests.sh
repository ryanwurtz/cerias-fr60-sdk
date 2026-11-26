#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: $0 [TEST] [--elf]"
    echo "Decompile all builds or select one by folder name, e.g. multiply-O2."
    echo "Default: raw binaries. Use --elf to analyze ELF files with symbols."
}

selected=
format=bin
for arg in "$@"; do
    case "$arg" in
        --elf) format=elf ;;
        -h|--help) usage; exit 0 ;;
        *)
            if [[ -n $selected || -z $arg || $arg == -* || $arg == */* || $arg == . || $arg == .. ]]; then
                usage >&2
                exit 2
            fi
            selected=$arg
            ;;
    esac
done

proj_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
ghidra_dir=${GHIDRA_INSTALL_DIR:-$proj_dir/.tools/ghidra}
cross_prefix=${CROSS_PREFIX:-$proj_dir/.tools/cross/bin/fr30-elf-}
output_root="$proj_dir/tests/output"
source "$proj_dir/scripts/test_output.sh"

decompile() {
    local dir=$1 folder=${1##*/} program
    program=$(test_output_stem "$dir")
    local program_elf_path="$dir/${program}.elf"
    local program_bin_path="$dir/${program}.bin"
    local analyze="$ghidra_dir/support/analyzeHeadless"
    local output_dir="$dir/bin"
    local -a import_args=(-import "$program_bin_path" -overwrite
        -loader BinaryLoader -loader-baseAddr 0x40000)
    local -a startup_args=()
    if [[ $format == elf ]]; then
        output_dir="$dir/elf"
        import_args=(-import "$program_elf_path" -overwrite -loader ElfLoader)
    fi

    if [[ ! -s "$program_elf_path" || ( $format == bin && ! -s "$program_bin_path" ) ]]; then
        echo "Missing compiled artifacts for $program. Run scripts/compile_tests.sh first." >&2
        return 1
    fi
    mkdir -p "$proj_dir/ghidra_proj" "$output_dir"

    # ELF imports carry their entry point. Raw images need it from the paired ELF.
    if [[ $format == bin ]]; then
        local entry_address
        entry_address=$("${cross_prefix}objdump" -f "$program_elf_path" | awk '/start address/ {print $3}')
        if [[ ! "$entry_address" =~ ^0x[[:xdigit:]]+$ ]]; then
            printf 'Cannot determine ELF entry point: %s\n' "$program_elf_path" >&2
            return 1
        fi
        startup_args=(-preScript SeedBootEntry.java "$entry_address")
    fi

    local project=fr60-test
    if [[ $folder != "$program" ]]; then project+="/$folder"; fi
    echo "Decompiling $folder ($format)"
    "$analyze" "$proj_dir/ghidra_proj" "$project" \
        "${import_args[@]}" \
        -processor FR:BE:32:60 \
        -cspec gcc \
        -scriptPath "$proj_dir/fr60/ghidra_scripts" \
        -preScript ConfigureAnalysis.java \
        -preScript ImportMmio.java \
        "$proj_dir/fr60/ghidra_scripts/boards/mb91f467ba.xml" \
        "${startup_args[@]}" \
        -postScript ExportDecompiled.java \
        "$output_dir/decomp.c" \
        "$output_dir/disassembly.S" \
        "$output_dir/p-code.txt"
}

if [[ -n $selected ]]; then
    dir=$(resolve_test_output "$output_root" "$selected")
    decompile "$dir"
else
    shopt -s nullglob
    programs=()
    for dir in "$output_root"/*; do
        program=$(test_output_stem "$dir")
        if [[ -s "$dir/$program.elf" && -s "$dir/$program.$format" ]]; then
            programs+=("$dir")
        fi
    done
    if (( ${#programs[@]} == 0 )); then
        echo "No compiled tests available for $format analysis in $output_root." >&2
        exit 1
    fi
    for dir in "${programs[@]}"; do
        decompile "$dir"
    done
fi
