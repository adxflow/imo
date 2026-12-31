#!/bin/sh
set -eu
cd "$(dirname "$0")"

# Either point to the pinned EWS checkout or use an installed ews.gpr.
if [ -n "${EWS_DIR:-}" ]; then
    EWS_DIR=$(cd "$EWS_DIR" && pwd)
    test -f "$EWS_DIR/ews.gpr" || { echo "EWS_DIR must contain ews.gpr" >&2; exit 1; }
    export GPR_PROJECT_PATH="$EWS_DIR${GPR_PROJECT_PATH:+:$GPR_PROJECT_PATH}"
fi

gprbuild -p -P gui_web.gpr -XNATDB_BACKEND=sqlite "$@"
