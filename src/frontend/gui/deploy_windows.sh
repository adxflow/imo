#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
output=../../../bin
executable=${1:-imo_gui.exe}
objdump_tool=/ucrt64/bin/objdump.exe
if [[ ! -x "$objdump_tool" ]]; then
    echo 'Install mingw-w64-ucrt-x86_64-binutils in MSYS2 UCRT64.' >&2
    exit 1
fi
if [[ ! -f "$output/$executable" ]]; then
    echo 'No IMO GUI executable found.' >&2
    exit 1
fi

# Collect the executable's direct and transitive runtime DLL imports.
roots=(/ucrt64/bin)
if [[ -n ${NAT_TOOLCHAIN:-} ]]; then
    roots+=("$(cygpath -u "$NAT_TOOLCHAIN")")
fi
for tool in gnatmake gprbuild; do
    if tool_path=$(command -v "$tool"); then
        roots+=("$(dirname "$tool_path")")
    fi
done
system_dir="$(cygpath -u "${WINDIR:-C:\Windows}")/System32"
queue=("$output/$executable")
declare -A seen=()
for ((i=0; i<${#queue[@]}; i++)); do
    binary=${queue[i]}
    imports=$("$objdump_tool" -p "$binary")
    while IFS= read -r dll; do
        [[ -n "$dll" ]] || continue
        key=${dll,,}
        [[ -z ${seen[$key]+yes} ]] || continue
        seen[$key]=1
        case "$key" in api-ms-win-*|ext-ms-win-*) continue ;; esac
        [[ ! -f "$system_dir/$dll" ]] || continue
        source=''
        for root in "${roots[@]}"; do
            if [[ -f "$root/$dll" ]]; then source="$root/$dll"; break; fi
        done
        if [[ -n "$source" ]]; then
            cp -f "$source" "$output/$dll"
            printf 'Deploy: %s\n' "$dll"
        elif [[ ! -f "$output/$dll" ]]; then
            printf 'Missing runtime dependency: %s (imported by %s)\n' "$dll" "$binary" >&2
            exit 1
        fi
        queue+=("$output/$dll")
    done < <(printf '%s\n' "$imports" | awk '/DLL Name:/ {sub(/^.*DLL Name:[[:space:]]*/, ""); sub(/\r$/, ""); print}')
done
printf 'Runtime dependencies collected in %s\n' "$output"
