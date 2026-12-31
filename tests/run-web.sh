#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
./build-web.sh
# Do not risk testing against an unrelated server already running on this port.
python3 - <<'PY'
import socket
with socket.socket() as sock:
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind(("127.0.0.1", 8088))
PY
log=$(mktemp)
pid=""
cleanup() {
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; fi
    rm -f "$log"
}
trap cleanup EXIT
./bin/imo_gui_web > "$log" 2>&1 &
pid=$!
if ! python3 tests/gui/test_web_http.py; then
    cat "$log"
    exit 1
fi
wait "$pid"
pid=""
