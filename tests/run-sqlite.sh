#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for mode in enabled disabled; do
    echo "SQLite assertions: $mode"
    ./build-sqlite.sh -XIMO_ASSERTIONS="$mode"
    ./bin/test_sqlite "$work/$mode.imo"
    ./bin/test_sqlite "$work/$mode.imo" verify
    ./bin/test_sqlite "$work/$mode-v1.imo" migrate
done
