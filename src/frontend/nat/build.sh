#!/bin/sh
set -eu

cd "$(dirname "$0")"
IMO_ROOT=$(cd ../../.. && pwd)
NAT_DIR=${NAT_DIR:-"$IMO_ROOT/../nat"}

if [ ! -f "$NAT_DIR/nat.gpr" ]; then
    echo "NAT project not found: $NAT_DIR/nat.gpr" >&2
    echo "Set NAT_DIR to your local adxflow/nat checkout." >&2
    exit 1
fi

NAT_DIR=$(cd "$NAT_DIR" && pwd)
export GPR_PROJECT_PATH="$NAT_DIR${GPR_PROJECT_PATH:+:$GPR_PROJECT_PATH}"

backend=gtk
if [ "$#" -gt 0 ]; then
    case "$1" in
        gtk|wxwidgets|mock) backend=$1; shift ;;
    esac
fi

case "$backend" in
    gtk)
        NAT_GTK_LIBS=$(pkg-config --libs gtk+-3.0)
        export NAT_GTK_LIBS
        ;;
    wxwidgets)
        NAT_WX_CXXFLAGS=$(wx-config --cxxflags)
        NAT_WX_LIBS=$(wx-config --libs)
        export NAT_WX_CXXFLAGS NAT_WX_LIBS
        ;;
    mock) ;;
esac

gprbuild -f -p -P imo_nat.gpr -XNAT_BACKEND="$backend" "$@"
