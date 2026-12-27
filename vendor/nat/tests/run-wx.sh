#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./wx-env.sh
# Check native geometry and scoped navigation styling as well as Ada text round-trips.
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM
"${CXX:-c++}" -std=c++11 $NAT_WX_CXXFLAGS -Isrc/backend/wxwidgets \
    tests/wx/label_layout.cpp src/backend/wxwidgets/nat_wx.cpp \
    $NAT_WX_LIBS -o "$tmp_dir/label_layout"
timeout 30s "$tmp_dir/label_layout"
for mode in enabled disabled; do
    ./build-wx.sh -XNAT_ASSERTIONS="$mode"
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
echo "Run ./bin/test_native_events for interactive native event tests."
