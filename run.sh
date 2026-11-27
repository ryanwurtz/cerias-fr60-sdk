#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
scripts="$root/scripts"

usage() {
    cat <<'HELP'
  setup                                              Install missing env deps
  build                                              Rebuild and install the fr60 module
  compile [TEST] [--no-startup] [-OLEVEL]            Compile all tests or one named test
  decompile [PROGRAM] [--elf]                        Decompile all builds or one named test
  emulate [PROGRAM] [--trace] [--max-instructions N] Run a compiled test in the emulator
  unit                                               Run disassembler on all 165 unit tests
  coverage                                           Count used instrs in real C tests
  all [--no-startup] [-OLEVEL] [--elf]               Compile all tests, then decompile
  clean                                              Remove all builds/outputs/ghidra proj
HELP
}

if (( $# == 0 )); then usage; exit 0; fi
action=$1
shift
case "$action" in
    setup)           exec "$scripts/setup_env.sh" "$@" ;;
    build) exec "$scripts/build_extension.sh" "$@" ;;
    compile)         exec "$scripts/compile_tests.sh" "$@" ;;
    decompile)       exec "$scripts/decompile_tests.sh" "$@" ;;
    emulate)         exec "$scripts/emulate.sh" "$@" ;;
    unit)            exec "$scripts/run_unit_tests.py" "$@" ;;
    coverage)        exec "$scripts/coverage.py" "$@" ;;
    all)
        compile_args=()
        decompile_args=()
        for arg in "$@"; do
            case "$arg" in
                --no-startup|-O*) compile_args+=("$arg") ;;
                --elf) decompile_args=(--elf) ;;
                *) echo "Usage: ./run.sh all [--no-startup] [-OLEVEL] [--elf]" >&2; exit 2 ;;
            esac
        done
        "$scripts/compile_tests.sh" "${compile_args[@]}"
        exec "$scripts/decompile_tests.sh" "${decompile_args[@]}"
        ;;
    clean)
        if (( $# )); then echo "Usage: ./run.sh clean" >&2; exit 2; fi
        rm -rf -- "$root/ghidra_proj" "$root/build" "$root/tests/output"
        ;;
    help) usage ;;
    *) echo "Unknown command: $action" >&2; usage >&2; exit 2 ;;
esac
