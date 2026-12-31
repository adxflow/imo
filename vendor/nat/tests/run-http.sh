#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
gprbuild -p -P nat_http.gpr
python3 tests/test_web_server.py

python3 tests/test_web_server_stress.py
