#!/usr/bin/env bash
set -euo pipefail
if (( $# )); then printf 'Unexpected argument: %s\n' "$1" >&2; exit 2; fi
cd "$(dirname "$0")/.."

downloads="$PWD/.tools/downloads"
build_dir=.tools/build
prefix="$PWD/.tools/cross"
jobs=${JOBS:-$(nproc)}
export PATH="$prefix/bin:$PATH"

install_host_packages() {
    local packages=(build-essential curl ca-certificates unzip openjdk-21-jdk xz-utils
        flex bison texinfo libgmp-dev libmpfr-dev libmpc-dev zlib1g-dev git pkg-config
        cmake ninja-build clang libclang-dev protobuf-compiler libprotobuf-dev
        device-tree-compiler python3 python3-pip python3-virtualenv direnv gdb-multiarch valgrind)
    local sudo=()
    if (( EUID != 0 )); then sudo=(sudo); fi
    "${sudo[@]}" apt-get update
    "${sudo[@]}" apt-get install -y --no-upgrade "${packages[@]}"
}

download() {
    local url=$1 destination=$2
    if [[ ! -s "$destination" ]]; then
        mkdir -p "$(dirname -- "$destination")"
        curl -fL --retry 3 "$url" -o "$destination.part"
        mv -- "$destination.part" "$destination"
    fi
}

ghidra_ready() {
    [[ -x "$1/support/analyzeHeadless" && -x "$1/support/sleigh" &&
       -x "$1/support/gradle/gradlew" && -f "$1/Ghidra/application.properties" ]]
}

ensure_ghidra() {
    if ghidra_ready .tools/ghidra; then
        return
    fi
    local release=ghidra_12.1.4_PUBLIC archive=ghidra_12.1.4_PUBLIC_20260921.zip
    if ! ghidra_ready ".tools/$release"; then
        download "https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.1.4_build/$archive" "$downloads/$archive"
        unzip -qo "$downloads/$archive" -d .tools
    fi
    ln -sfnT "$release" .tools/ghidra
}

unpack_source() {
    local package=$1 url=$2 archive="$downloads/${2##*/}"
    if [[ ! -x "$build_dir/$package/configure" ]]; then
        download "$url" "$archive"
        tar -xf "$archive" -C "$build_dir"
    fi
}

binutils_ready() {
    local tool
    for tool in as ld ar ranlib nm objcopy objdump; do
        "$prefix/bin/fr30-elf-$tool" --version >/dev/null 2>&1 || return 1
    done
}

ensure_binutils() (
    binutils_ready && return
    unpack_source binutils-2.43 https://ftp.gnu.org/gnu/binutils/binutils-2.43.tar.xz
    mkdir -p "$build_dir/binutils-build"
    cd "$build_dir/binutils-build"
    if [[ ! -f Makefile ]]; then
        ../binutils-2.43/configure --target=fr30-elf --prefix="$prefix" --disable-nls --disable-werror
    fi
    make -j "$jobs"
    make install
)

ensure_gcc() (
    local gcc="$prefix/bin/fr30-elf-gcc"
    if [[ -x "$gcc" && $("$gcc" -dumpmachine) == fr30-elf && -s $("$gcc" -print-libgcc-file-name) ]]; then
        return
    fi
    unpack_source gcc-14.2.0 https://ftp.gnu.org/gnu/gcc/gcc-14.2.0/gcc-14.2.0.tar.xz
    mkdir -p "$build_dir/gcc-build"
    cd "$build_dir/gcc-build"
    if [[ ! -f Makefile ]]; then
        ../gcc-14.2.0/configure --target=fr30-elf --prefix="$prefix" \
            --enable-languages=c --without-headers --disable-nls --disable-multilib \
            --disable-shared --disable-threads --disable-libssp --disable-libquadmath --disable-libatomic
    fi
    make -j "$jobs" all-gcc
    make install-gcc
    make -j "$jobs" all-target-libgcc
    make install-target-libgcc
)

ensure_newlib() (
    local target="$prefix/fr30-elf" package=newlib-4.6.0.20260123
    if [[ -s "$target/lib/libc.a" && -s "$target/lib/libm.a" && -s "$target/include/stdio.h" ]]; then
        return
    fi
    unpack_source "$package" "https://sourceware.org/pub/newlib/$package.tar.gz"
    # GCC 14.2 miscompiles FR30 stdio at -Os and -O2. Keep O0 objects separate.
    mkdir -p "$build_dir/newlib-build-o0"
    cd "$build_dir/newlib-build-o0"
    if [[ ! -f Makefile ]]; then
        "../$package/configure" --target=fr30-elf --prefix="$prefix" --disable-multilib \
            --disable-libgloss --disable-newlib-supplied-syscalls --disable-target-optspace
    fi
    make -j "$jobs" all-target-newlib CFLAGS_FOR_TARGET="-g -O0"
    make install-target-newlib CFLAGS_FOR_TARGET="-g -O0"
)

ensure_styx() (
    if [[ ! -f styx-emulator/justfile ]]; then
        git submodule update --init -- styx-emulator
    fi
    cd styx-emulator
    export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"
    if ! command -v rustup >/dev/null; then
        download https://sh.rustup.rs "$downloads/rustup-init.sh"
        sh "$downloads/rustup-init.sh" -y --no-modify-path --default-toolchain none
    fi

    rustup show active-toolchain
    local crate binary installed manifest hook backup
    local crates=(cargo-nextest@0.9.35 cargo-llvm-cov@0.6.16 cargo-valgrind@2.2.1
        taplo-cli@0.9.3 cargo-hakari@0.9.35 just@1.38.0 git-cliff@2.7.0)
    installed=$(cargo install --list)
    for crate in "${crates[@]}"; do
        binary=${crate%@*}
        if [[ $binary == taplo-cli ]]; then binary=taplo; fi
        if ! grep -Fxq "${crate%@*} v${crate#*@}:" <<< "$installed"; then
            cargo install --locked "$crate"
        elif ! command -v "$binary" >/dev/null; then
            cargo install --force --locked "$crate"
        fi
    done
    for manifest in Cargo.toml styx/bindings/Cargo.toml; do
        cargo fetch --offline --manifest-path "$manifest" 2>/dev/null || cargo fetch --manifest-path "$manifest"
    done

    if ! venv/bin/python3 -m pip --version >/dev/null 2>&1; then
        if [[ -e venv || -L venv ]]; then
            backup=$(mktemp -d venv-backup.XXXXXXXX)
            mv -- venv "$backup/venv"
            echo "Saved unusable Styx virtual environment in $backup/venv"
        fi
        /usr/bin/python3 -m virtualenv venv
    fi
    if ! venv/bin/python3 -m pip --disable-pip-version-check install --dry-run --no-index -q -r requirements.txt; then
        venv/bin/python3 -m pip install -r requirements.txt
    fi
    hook=$(git rev-parse --git-path hooks/pre-commit)
    if [[ ! -x "$hook" ]] || ! grep -Fq 'File generated by pre-commit' "$hook"; then
        venv/bin/pre-commit install
    fi
)

mkdir -p "$build_dir"

echo "Checking host packages..."
install_host_packages
echo "Checking Ghidra..."
ensure_ghidra
echo "Checking FR30 binutils, GCC and newlib..."
ensure_binutils
ensure_gcc
ensure_newlib
echo "Checking Styx development dependencies..."
ensure_styx
echo "Setup complete."
