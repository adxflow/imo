#!/bin/sh
set -eu
cd "$(dirname "$0")"
gprbuild -f -p -P frontends.gpr "$@" -XNATDB_BACKEND=sqlite
