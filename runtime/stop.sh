#!/usr/bin/env bash
# stop.sh — graceful stop over RCON (save-all, then stop). Needs enable-rcon=true + rcon.password in server.properties.
cd "$(dirname "$0")"
PORT=$(sed -n 's/^rcon.port=//p' server.properties); PW=$(sed -n 's/^rcon.password=//p' server.properties)
python3 diag/rcon.py "${PORT:-25575}" "$PW" "save-all flush" "stop" >/dev/null 2>&1 || true
# systemd waits TimeoutStopSec for the JVM to exit on its own
