#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

backend=${1:-}
case "$backend" in
    sqlite) executable=./bin/database/sqlite/test_bulk ;;
    native) executable=./bin/database/native/test_bulk ;;
    mysql)
        executable=./bin/database/mysql/test_bulk
        # Same disposable schema defaults as run-mysql.sh.
        export NAT_DATABASE_MYSQL_HOST="${NAT_DATABASE_MYSQL_HOST:-127.0.0.1}"
        export NAT_DATABASE_MYSQL_PORT="${NAT_DATABASE_MYSQL_PORT:-3306}"
        export NAT_DATABASE_MYSQL_USER="${NAT_DATABASE_MYSQL_USER:-natdb}"
        export NAT_DATABASE_MYSQL_DATABASE="${NAT_DATABASE_MYSQL_DATABASE:-natdb}"
        export NAT_DATABASE_MYSQL_PASSWORD="${NAT_DATABASE_MYSQL_PASSWORD-TESTPASSWORT}"
        ;;
    oracle)
        executable=./bin/database/oracle/test_bulk
        export NAT_DATABASE_ORACLE_HOST="${NAT_DATABASE_ORACLE_HOST:-127.0.0.1}"
        export NAT_DATABASE_ORACLE_PORT="${NAT_DATABASE_ORACLE_PORT:-1521}"
        export NAT_DATABASE_ORACLE_SERVICE="${NAT_DATABASE_ORACLE_SERVICE:-FREEPDB1}"
        export NAT_DATABASE_ORACLE_USER="${NAT_DATABASE_ORACLE_USER:-nat_database}"
        : "${NAT_DATABASE_ORACLE_PASSWORD:?Set NAT_DATABASE_ORACLE_PASSWORD for the disposable test user}"
        export NAT_DATABASE_ORACLE_PASSWORD
        ;;
    *)
        echo "Usage: $0 sqlite|native|mysql|oracle [row_count >= 20]" >&2
        exit 1 ;;
esac
shift
for mode in enabled disabled; do
    echo "$backend bulk test (assertions: $mode)"
    "./build-$backend.sh" -f -XNAT_ASSERTIONS="$mode" test_bulk.adb
    "$executable" "$@"
done
