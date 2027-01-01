#!/bin/sh
set -eu
cd "$(dirname "$0")"
exec ./build-database.sh -XNAT_DATABASE_BACKEND=native "$@"
