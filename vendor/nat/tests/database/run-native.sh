#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    echo "Native tests (assertions: $mode)"
    ./build-native.sh -f -XNAT_ASSERTIONS="$mode"
    ./bin/database/native/test_database
    ./bin/database/native/test_strings
    ./bin/database/native/test_ada_types
    ./bin/database/native/test_native
    # Each assertion mode gets its own disposable directory.
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT HUP INT TERM
    ./bin/database/native/test_native_persistence "$tmp"
    ./bin/database/native/test_native_persistence "$tmp" read
    rm -rf -- "$tmp"
    trap - EXIT HUP INT TERM
    ./bin/database/native/db_hello
    ./bin/database/native/db_crud
    ./bin/database/native/db_transactions
done
