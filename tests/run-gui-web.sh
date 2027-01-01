#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for storage in memory sqlite; do
    ./build-gui.sh web "$storage"
    case "$storage" in
        memory) executable=imo_gui ;;
        sqlite) executable=imo_gui_sqlite ;;
    esac
    python3 tests/gui/test_gui_web.py "bin/$executable" "$storage"
done
