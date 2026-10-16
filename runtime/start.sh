#!/usr/bin/env bash
# start.sh — launch a NeoForge 26.1.2 server with a JVM profile.
#   MC_PROFILE=g1gc|default|zgc-experimental (default g1gc), MC_HEAP=<e.g. 6G> (required),
#   MC_DIAG=1 adds jvm/diagnostic.args, MC_COH=1 adds -XX:+UseCompactObjectHeaders.
# Run from the server directory (the one with run.sh / libraries/). Rollback: MC_PROFILE=default or the old start script.
set -euo pipefail
cd "$(dirname "$0")"
: "${MC_HEAP:?set MC_HEAP, e.g. MC_HEAP=6G (see runtime/README.md)}"
P=${MC_PROFILE:-g1gc}; [ -f "jvm/$P.args" ] || { echo "unknown profile $P" >&2; exit 2; }
mkdir -p logs diag
ARGS=(-Xms"$MC_HEAP" -Xmx"$MC_HEAP" @jvm/common.args @"jvm/$P.args")
[ "${MC_DIAG:-0}" = 1 ] && ARGS+=(@jvm/diagnostic.args)
[ "${MC_COH:-0}" = 1 ] && ARGS+=(-XX:+UseCompactObjectHeaders)
JAVA=${JAVA:-/usr/lib/jvm/java-25-openjdk-amd64/bin/java}
echo "$(date -Is) profile=$P heap=$MC_HEAP diag=${MC_DIAG:-0} coh=${MC_COH:-0}" >> logs/launch-profile.log
# NeoForge server: the installer writes libraries/net/neoforged/neoforge/<ver>/unix_args.txt
NEO=$(ls -d libraries/net/neoforged/neoforge/*/ | sort -V | tail -1)
exec "$JAVA" "${ARGS[@]}" @"${NEO}unix_args.txt" nogui "$@"
