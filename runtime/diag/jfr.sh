#!/usr/bin/env bash
# jfr.sh start|dump|stop [minutes] — time-boxed JFR on the running server JVM (no restart needed).
#   start: 'profile' settings, ring buffer limited to 512 MB / 30 min; dump: write diag/mc-<time>.jfr; stop: dump and stop.
set -e
cd "$(dirname "$0")/.."
PID=$(pgrep -f "neoforge.*nogui" | head -1); [ -n "$PID" ] || { echo "server JVM not found" >&2; exit 1; }
JCMD=${JCMD:-/usr/lib/jvm/java-25-openjdk-amd64/bin/jcmd}; T=$(date +%Y%m%d-%H%M%S)
case "${1:-}" in
  start) $JCMD $PID JFR.start name=diag settings=profile maxage=${2:-30}m maxsize=512m disk=true ;;
  dump)  $JCMD $PID JFR.dump name=diag filename=$PWD/diag/mc-$T.jfr && echo diag/mc-$T.jfr ;;
  stop)  $JCMD $PID JFR.stop name=diag filename=$PWD/diag/mc-$T.jfr && echo diag/mc-$T.jfr ;;
  nmt)   $JCMD $PID VM.native_memory summary > diag/nmt-$T.txt && echo diag/nmt-$T.txt ;;
  *) echo "usage: $0 start [minutes]|dump|stop|nmt"; exit 2 ;;
esac
