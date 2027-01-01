#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
gprbuild -p -P nat_web.gpr
python3 tests/web/test_web_server.py

python3 tests/web/test_web_server_stress.py
