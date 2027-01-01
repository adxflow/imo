#!/bin/sh
set -eu

cd "$(dirname "$0")"
backend=gtk
if [ "$#" -gt 0 ]; then
    case "$1" in
        gtk|wxwidgets|mock|web) backend=$1; shift ;;
    esac
fi

# Optional storage choice, independent of the native GUI backend.
# Existing GPRbuild arguments (including -XIMO_STORAGE) are still accepted.
if [ "$#" -gt 0 ]; then
    case "$1" in
        memory|sqlite) storage=$1; shift; set -- "-XIMO_STORAGE=$storage" "$@" ;;
    esac
fi

case "$backend" in
    gtk)
        NAT_GTK_LIBS=$(pkg-config --libs gtk+-3.0)
        export NAT_GTK_LIBS
        ;;
    wxwidgets)
        . vendor/nat/wx-env.sh
        ;;
    mock) ;;
    web)
        exec gprbuild -f -p -P gui_web.gpr "$@" -XNAT_DATABASE_BACKEND=sqlite
        ;;
esac

gprbuild -f -p -P gui.gpr -XNAT_BACKEND="$backend" "$@" -XNAT_DATABASE_BACKEND=sqlite
