#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for mode in enabled disabled; do
    echo "Assertions: $mode"
    ./build.sh -XIMO_ASSERTIONS="$mode" -XNATDB_ASSERTIONS="$mode"
    for test in model properties buildings units application object_api validation list_api relationships meters temporary_database invoices rental; do
        "./bin/test_$test"
    done
done
