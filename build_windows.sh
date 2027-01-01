#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
export PATH="$PATH:/ucrt64/bin:/usr/bin"
if [[ -n ${NAT_TOOLCHAIN:-} ]]; then
    toolchain=$(cygpath -u "$NAT_TOOLCHAIN")
    export PATH="$toolchain:$PATH"
fi

if ! command -v gprbuild >/dev/null; then
    echo 'GPRbuild not found. Set NAT_TOOLCHAIN to the GNAT/GPRbuild bin directory.' >&2
    exit 1
fi

WX_CONFIG=${WX_CONFIG:-/ucrt64/bin/wx-config}
# GPRbuild runs natively on Windows and needs native include/library paths.
normalize_flags() {
    local flag prefix path
    for flag in $1; do
        case "$flag" in
            -I/*|-L/*) prefix=${flag:0:2}; path=${flag:2}; path=$(cygpath -m "$path") || return; flag="$prefix$path" ;;
        esac
        printf '%s ' "$flag"
    done
}

if [[ -z ${NAT_WX_CXXFLAGS:-} || -z ${NAT_WX_LIBS:-} ]]; then
    if [[ ! -f "$WX_CONFIG" ]]; then
        echo 'wx-config not found. Install mingw-w64-ucrt-x86_64-wxwidgets3.2-msw in MSYS2 UCRT64.' >&2
        exit 1
    fi
    if [[ -z ${NAT_WX_CXXFLAGS:-} ]]; then
        flags=$("$WX_CONFIG" --cxxflags)
        NAT_WX_CXXFLAGS=$(normalize_flags "$flags")
    fi
    if [[ -z ${NAT_WX_LIBS:-} ]]; then
        flags=$("$WX_CONFIG" --libs)
        NAT_WX_LIBS=$(normalize_flags "$flags")
    fi
fi
export NAT_WX_CXXFLAGS NAT_WX_LIBS

# GPR scenario selection is independent of wxWidgets. Keep the console
# for the SQLite command-line filename and startup error diagnostics.
storage=${IMO_STORAGE:-memory}
for arg in "$@"; do
    case "$arg" in -XIMO_STORAGE=*) storage=${arg#-XIMO_STORAGE=} ;; esac
done

if [[ ! -f /ucrt64/lib/libsqlite3.dll.a && ! -f /ucrt64/lib/libsqlite3.a ]]; then
    echo 'SQLite library not found. Install mingw-w64-ucrt-x86_64-sqlite3 in MSYS2 UCRT64.' >&2
    exit 1
fi
sqlite_lib=$(cygpath -m /ucrt64/lib)
if [[ "$storage" == sqlite ]]; then
    gprbuild -f -p -P gui.gpr -XNAT_BACKEND=wxwidgets -XNAT_DATABASE_BACKEND=sqlite "$@" -largs "-L$sqlite_lib"
    bash ./deploy_windows.sh imo_gui_sqlite.exe
else
    gprbuild -f -p -P gui.gpr -XNAT_BACKEND=wxwidgets -XNAT_DATABASE_BACKEND=sqlite "$@" -largs "-L$sqlite_lib" -mwindows
    bash ./deploy_windows.sh
fi
