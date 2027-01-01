#!/bin/sh
set -eu
cd "$(dirname "$0")"
gprbuild -f -p -P imo_sqlite.gpr "$@" -XNAT_DATABASE_BACKEND=sqlite
