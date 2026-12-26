#!/bin/sh
set -eu
cd "$(dirname "$0")"
export NAT_GTK_LIBS="$(pkg-config --libs gtk+-3.0)"
gprbuild -f -p -P nat.gpr -XNAT_BACKEND=gtk "$@"
