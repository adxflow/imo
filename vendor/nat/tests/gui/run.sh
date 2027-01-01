#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    echo "Assertions: $mode"
    gprbuild -f -p -P nat_gui.gpr -XNAT_BACKEND=mock -XNAT_ASSERTIONS="$mode"
    for test in lifetime ownership exceptions finalization stress; do
        "./bin/test_$test"
    done
    ./bin/nat-gui-test_faults
    ./bin/nat-gui-test_events
    ./bin/nat-gui-test_dialogs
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
done
