#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
for mode in enabled disabled; do
    echo "GUI assertions: $mode (SQLite in-memory)"
    # Compile the actual shell too; the page tests do not launch the event loop.
    ./src/frontend/gui/build.sh mock memory -XIMO_ASSERTIONS="$mode" -XNATDB_ASSERTIONS="$mode" -XNAT_ASSERTIONS="$mode" -c gui_main.adb
    ./src/frontend/gui/build.sh mock memory -XIMO_ASSERTIONS="$mode" -XNATDB_ASSERTIONS="$mode" -XNAT_ASSERTIONS="$mode" test_gui_components.adb
    ./bin/test_gui_components
    echo "GUI assertions: $mode (SQLite)"
    ./src/frontend/gui/build.sh mock sqlite -XIMO_ASSERTIONS="$mode" -XNATDB_ASSERTIONS="$mode" -XNAT_ASSERTIONS="$mode" test_gui_sqlite.adb
    ./bin/test_gui_sqlite "$work/$mode.db"
done
