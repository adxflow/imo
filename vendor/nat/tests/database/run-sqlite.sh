#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    echo "SQLite tests (assertions: $mode)"
    ./build-sqlite.sh -f -XNAT_ASSERTIONS="$mode"
    ./bin/database/sqlite/test_database
    ./bin/database/sqlite/test_strings
    ./bin/database/sqlite/test_ada_types
    ./bin/database/sqlite/test_sqlite
    ./bin/database/sqlite/test_types
    ./bin/database/sqlite/test_db_lifetime
    ./bin/database/sqlite/db_hello
    ./bin/database/sqlite/db_crud
    ./bin/database/sqlite/db_transactions
done
