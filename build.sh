#!/bin/sh
set -eu
cd "$(dirname "$0")"
case "${1:-}" in
    sqlite) shift ;;
    mysql|oracle|memory|mock)
        echo "This IMO revision supports only the SQLite NAT.Database backend." >&2
        exit 1 ;;
esac
# Only SQLite has an IMO schema and composition at this stage.
gprbuild -f -p -P imo.gpr "$@" -XNAT_DATABASE_BACKEND=sqlite
