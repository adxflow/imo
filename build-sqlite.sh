#!/bin/sh
set -eu
cd "$(dirname "$0")"
gprbuild -f -p -P imo_sqlite.gpr "$@" -XNATDB_BACKEND=sqlite
