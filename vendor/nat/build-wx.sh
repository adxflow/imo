#!/bin/sh
set -eu
cd "$(dirname "$0")"
export NAT_WX_CXXFLAGS="$(wx-config --cxxflags)"
export NAT_WX_LIBS="$(wx-config --libs)"
gprbuild -f -p -P nat.gpr -XNAT_BACKEND=wxwidgets "$@"
