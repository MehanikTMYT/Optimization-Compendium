#!/usr/bin/env bash
# report.sh <file.jfr> — short text report: GC pauses, allocation, hot methods, lock contention, CPU/VPS.
# Separates Minecraft (server thread) time from GC, mod code (by package) and OS/VPS (steal, CPU load).
set -e
J=${JFR:-/usr/lib/jvm/java-25-openjdk-amd64/bin/jfr}; F=$1
echo "== GC pauses (longest 15)"; $J print --events jdk.GarbageCollection "$F" | awk '/startTime|name|longestPause|sumOfPauses/' | paste - - - - | sort -t= -k5 -r | head -15
echo "== Allocation by top frames"; $J view allocation-by-site "$F" 2>/dev/null | head -25
echo "== Hot methods (execution samples)"; $J view hot-methods "$F" 2>/dev/null | head -30
echo "== Lock contention"; $J view contention-by-site "$F" 2>/dev/null | head -15
echo "== CPU load (JVM user/system vs machine total)"; $J view cpu-load "$F" 2>/dev/null | tail -12
echo "== Long safepoints"; $J view safepoints "$F" 2>/dev/null | head -12
echo "== Host: steal/iowait now"; vmstat 1 3 | tail -2
