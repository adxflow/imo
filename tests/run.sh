#!/bin/sh
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$(dirname "$0")/.."
for mode in enabled disabled; do
    echo "Assertions: $mode"
    ./build.sh -XIMO_ASSERTIONS="$mode" -XNAT_ASSERTIONS="$mode"
    for test in model properties buildings units application object_api validation list_api relationships meters temporary_database invoices rental bank_import payment_assignment; do
        "./bin/test_$test"
    done
    ./bin/test_bank_import "$work/$mode.db"
    ./bin/test_payment_assignment "$work/$mode-assignment.db"
done
