#!/bin/sh
set -eu

cd "$(dirname "$0")"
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

gprbuild -f -p -P imo_gui.gpr -XNAT_BACKEND="$backend" "$@"
