#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
for mode in enabled disabled; do
    echo "Mock tests (assertions: $mode)"
    ./build-mock.sh -f -XNAT_ASSERTIONS="$mode"
    ./bin/database/mock/test_mock
done
