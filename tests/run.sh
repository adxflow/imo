#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for mode in enabled disabled; do
    echo "Assertions: $mode"
    ./build.sh -XIMO_ASSERTIONS="$mode"
    for test in model properties buildings units application object_api validation list_api relationships meters memory_backend invoices rental; do
        "./bin/test_$test"
    done
done
