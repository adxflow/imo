#!/bin/sh
set -eu
cd "$(dirname "$0")"

gprbuild -p -P gui_web.gpr -XNATDB_BACKEND=sqlite "$@"
