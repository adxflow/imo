#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    ./build-gtk.sh -XNAT_ASSERTIONS="$mode"
    ./bin/test_backend_contract
    ./bin/test_conformance
    ./bin/test_layout
    ./bin/test_labels
    ./bin/test_styles
    ./bin/test_entries
    ./bin/test_checkboxes
    ./bin/test_selectors
    ./bin/test_table_cells
    ./bin/test_tables
    ./bin/test_menus
    ./bin/test_dialogs
    timeout 30s ./bin/test_native_queue
done
echo "Run ./bin/test_native_events for shared interactive native event tests."
