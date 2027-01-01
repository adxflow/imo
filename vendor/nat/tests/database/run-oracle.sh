#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
# Use an empty disposable Oracle user/schema in an AL32UTF8 database.
export NAT_DATABASE_ORACLE_HOST="${NAT_DATABASE_ORACLE_HOST:-127.0.0.1}"
export NAT_DATABASE_ORACLE_PORT="${NAT_DATABASE_ORACLE_PORT:-1521}"
export NAT_DATABASE_ORACLE_SERVICE="${NAT_DATABASE_ORACLE_SERVICE:-FREEPDB1}"
export NAT_DATABASE_ORACLE_USER="${NAT_DATABASE_ORACLE_USER:-nat_database}"
# Require an explicit password; never store real Oracle credentials.
: "${NAT_DATABASE_ORACLE_PASSWORD:?Set NAT_DATABASE_ORACLE_PASSWORD for the disposable test user}"
export NAT_DATABASE_ORACLE_PASSWORD

printf 'Oracle test database: %s@%s:%s/%s\n' \
    "$NAT_DATABASE_ORACLE_USER" "$NAT_DATABASE_ORACLE_HOST" "$NAT_DATABASE_ORACLE_PORT" "$NAT_DATABASE_ORACLE_SERVICE"

# Test the SQL marker translator even without a database connection.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
"${CC:-cc}" -std=gnu11 -Wall -Wextra -Werror -I src/database/backend/oracle \
    tests/database/oracle/native/test_oracle_sql.c src/database/backend/oracle/nat_database_oracle_sql.c -o "$tmp/test_oracle_sql"
"$tmp/test_oracle_sql"
rm -rf "$tmp"
trap - EXIT HUP INT TERM

for mode in enabled disabled; do
    echo "Oracle tests (assertions: $mode)"
    ./build-oracle.sh -f -XNAT_ASSERTIONS="$mode"
    ./bin/database/oracle/test_database
    ./bin/database/oracle/test_strings
    ./bin/database/oracle/test_ada_types
    ./bin/database/oracle/test_oracle
    ./bin/database/oracle/db_hello
    ./bin/database/oracle/db_crud
    ./bin/database/oracle/db_transactions
done
