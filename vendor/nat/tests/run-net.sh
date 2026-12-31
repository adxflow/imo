#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for mode in enabled disabled; do
    echo "NAT.Net assertions: $mode"
    gprbuild -p -P nat_net.gpr -XNAT_ASSERTIONS="$mode"
    ./bin/test_net
    python3 tests/test_net.py
done
