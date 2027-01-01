#!/bin/sh
set -eu
cd "$(dirname "$0")"
gprbuild -p -P nat_database.gpr "$@"
