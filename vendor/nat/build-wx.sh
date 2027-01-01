#!/bin/sh
set -eu
cd "$(dirname "$0")"
. ./wx-env.sh
gprbuild -f -p -P nat_gui.gpr -XNAT_BACKEND=wxwidgets "$@"
