#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
scripts="$root/scripts"

usage() {
    cat <<'HELP'
Usage: ./run.sh COMMAND [ARGS...]

  setup                                      Install missing environment dependencies
  build_extension                            Clean, rebuild, and install the FR60 module
  compile [TEST] [--no-startup] [-OLEVEL]     Compile all tests or one named test
  decompile [TEST] [--elf]                    Decompile all compiled tests or one named test
  emulate TEST [--trace] [--max-instructions N]
                                             Run a compiled test in the emulator
  unit                                       Compare FR60 fixture cases with Ghidra disassembly
  coverage                                   Report instruction forms in compiled tests
  all [--no-startup] [-OLEVEL] [--elf]        Compile all tests, then decompile
  clean                                      Remove test builds, outputs, and the Ghidra project
  help                                       Show this help

Examples:
  ./run.sh compile multiply -O2
  ./run.sh emulate multiply-O2 --trace --max-instructions 10000
  ./run.sh decompile multiply-O2 --elf
HELP
}

if (( $# == 0 )); then usage; exit 0; fi
action=$1
shift
case "$action" in
    setup)           exec "$scripts/setup_env.sh" "$@" ;;
    build_extension) exec "$scripts/build_extension.sh" "$@" ;;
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
