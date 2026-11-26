# Shared lookup for tests/output/<test>-O<level>/<test>.{elf,bin}.
# Older builds use tests/output/<test>/<test>.elf.
test_output_stem() {
    local dir=$1 name=${1##*/}
    if [[ -f "$dir/$name.elf" ]]; then
        printf '%s\n' "$name"
    else
        printf '%s\n' "${name%-O*}"
    fi
}

resolve_test_output() {
    local root=$1 name=$2 dir
    if [[ -s "$root/$name-O0/$name.elf" ]]; then
        printf '%s\n' "$root/$name-O0"
    elif [[ -d "$root/$name" ]]; then
        printf '%s\n' "$root/$name"
    else
        local matches=()
        for dir in "$root/$name"-O*; do
            if [[ -s "$dir/$name.elf" ]]; then matches+=("$dir"); fi
        done
        if (( ${#matches[@]} == 1 )); then
            printf '%s\n' "${matches[0]}"
        elif (( ${#matches[@]} > 1 )); then
            printf 'Choose a build of %s:' "$name" >&2
            printf ' %s' "${matches[@]##*/}" >&2
            printf '\n' >&2
            return 1
        else
            echo "No compiled build found for $name in $root" >&2
            return 1
        fi
    fi
}
