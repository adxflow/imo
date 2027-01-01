#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
# The configured schema must be disposable, empty and utf8mb4.
# Test defaults; override any setting in the environment.
export NAT_DATABASE_MYSQL_HOST="${NAT_DATABASE_MYSQL_HOST:-127.0.0.1}"
export NAT_DATABASE_MYSQL_PORT="${NAT_DATABASE_MYSQL_PORT:-3306}"
export NAT_DATABASE_MYSQL_USER="${NAT_DATABASE_MYSQL_USER:-natdb}"
export NAT_DATABASE_MYSQL_DATABASE="${NAT_DATABASE_MYSQL_DATABASE:-natdb}"

# Local disposable test password; override for other environments.
export NAT_DATABASE_MYSQL_PASSWORD="${NAT_DATABASE_MYSQL_PASSWORD-TESTPASSWORT}"
printf 'MySQL test database: %s@%s:%s/%s\n' \
    "$NAT_DATABASE_MYSQL_USER" "$NAT_DATABASE_MYSQL_HOST" "$NAT_DATABASE_MYSQL_PORT" "$NAT_DATABASE_MYSQL_DATABASE"

for mode in enabled disabled; do
    echo "MySQL tests (assertions: $mode)"
    ./build-mysql.sh -f -XNAT_ASSERTIONS="$mode"
    ./bin/database/mysql/test_database
    ./bin/database/mysql/test_strings
    ./bin/database/mysql/test_ada_types
    ./bin/database/mysql/test_mysql
    ./bin/database/mysql/db_hello
    ./bin/database/mysql/db_crud
    ./bin/database/mysql/db_transactions
done
