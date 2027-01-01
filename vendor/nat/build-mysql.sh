#!/bin/sh
set -eu
cd "$(dirname "$0")"
# Prefer the installed MySQL client; MariaDB Connector/C implements the
# corresponding native prepared-statement API as well.
if [ -z "${NAT_DATABASE_MYSQL_LIBS:-}" ]; then
    for client in mysqlclient libmariadb mariadb; do
        if pkg-config --exists "$client" 2>/dev/null; then
            NAT_DATABASE_MYSQL_CFLAGS=$(pkg-config --cflags "$client")
            NAT_DATABASE_MYSQL_LIBS=$(pkg-config --libs "$client")
            break
        fi
    done
    if [ -z "${NAT_DATABASE_MYSQL_LIBS:-}" ] && command -v mysql_config >/dev/null 2>&1; then
        NAT_DATABASE_MYSQL_CFLAGS=$(mysql_config --cflags)
        NAT_DATABASE_MYSQL_LIBS=$(mysql_config --libs)
    fi
    if [ -z "${NAT_DATABASE_MYSQL_LIBS:-}" ] && command -v mariadb_config >/dev/null 2>&1; then
        NAT_DATABASE_MYSQL_CFLAGS=$(mariadb_config --include)
        NAT_DATABASE_MYSQL_LIBS=$(mariadb_config --libs)
    fi
fi
if [ -z "${NAT_DATABASE_MYSQL_LIBS:-}" ]; then
    echo "Install the MySQL or MariaDB Connector/C development package." >&2
    exit 1
fi
export NAT_DATABASE_MYSQL_CFLAGS NAT_DATABASE_MYSQL_LIBS
exec ./build-database.sh -XNAT_DATABASE_BACKEND=mysql "$@"
