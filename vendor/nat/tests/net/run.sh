#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    echo "NAT.Net assertions: $mode"
    gprbuild -p -P nat_net.gpr -XNAT_ASSERTIONS="$mode"
    "./bin/net/$mode/test_net"
    NAT_NET_BIN_DIR="$PWD/bin/net/$mode" python3 tests/net/test_net.py
done
