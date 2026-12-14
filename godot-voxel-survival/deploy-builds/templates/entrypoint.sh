#!/usr/bin/env bash
# Container entrypoint for the headless server.
# exec replaces the shell, so the server is PID 1 and receives SIGTERM itself:
# its native signal flag is polled every tick -> save -> checkpoint -> exit 0.
set -euo pipefail
mkdir -p "${DATA_DIR:-/data}"
exec /app/<game>-server.x86_64 --headless "$@"
