#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for mode in enabled disabled; do
    echo "Assertions: $mode"
    ./build.sh -XIMO_ASSERTIONS="$mode"
    for test in model haeuser wohnungen; do
        "./bin/test_$test"
    done
done
