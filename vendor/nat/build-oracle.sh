#!/bin/sh
set -eu
cd "$(dirname "$0")"

# Oracle Instant Client Basic + SDK must be installed locally.
# Prefer explicit flags; otherwise use the extracted Instant Client directory.
if [ -z "${NAT_DATABASE_ORACLE_LIBS:-}" ]; then
    client=${NAT_DATABASE_ORACLE_HOME:-}
    if [ -z "$client" ]; then
        echo "Set NAT_DATABASE_ORACLE_HOME to the Oracle Instant Client Basic + SDK directory." >&2
        echo "Alternatively set NAT_DATABASE_ORACLE_CFLAGS and NAT_DATABASE_ORACLE_LIBS." >&2
        exit 1
    fi
    if [ ! -f "$client/sdk/include/oci.h" ] || [ ! -f "$client/libclntsh.so" ]; then
        echo "Oracle Instant Client SDK header or libclntsh.so missing in $client." >&2
        exit 1
    fi
    case "$client" in
      *" "*) echo "Instant Client directory must not contain spaces." >&2; exit 1 ;;
    esac
    client=$(cd "$client" && pwd)
    NAT_DATABASE_ORACLE_CFLAGS="-I$client/sdk/include"
    NAT_DATABASE_ORACLE_LIBS="-L$client -Wl,-rpath,$client -lclntsh"
fi
export NAT_DATABASE_ORACLE_CFLAGS NAT_DATABASE_ORACLE_LIBS
exec ./build-database.sh -XNAT_DATABASE_BACKEND=oracle "$@"
