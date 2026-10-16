#!/usr/bin/env bash
# build.sh [version] — builds optimization_compendium-<version>+26.1.2.jar from modules/<version>.list
# (official jars + fleet FastFurnace) with merge-modjars.py, then adds NOTICE and LICENSES/. Default version: 0.1.0.
# Independent variant = the same jars installed separately; never install both (NeoForge refuses duplicate mod ids).
set -euo pipefail
cd "$(dirname "$0")"
V=${1:-0.1.0}; LIST=modules/$V.list; OUT=optimization_compendium-$V+26.1.2.jar
[ -f "$LIST" ] || { echo "no $LIST" >&2; exit 2; }
mapfile -t JARS < <(grep -v '^\s*#' "$LIST" | grep . | sed 's#^#../#')
case $V in
  0.1.0) LIC="MIT (FastSuite, FastWorkbench, FastFurnace, Placebo, Clumps, Alternate Current, ServerCore*, FerriteCore); LGPL-3.0 (ModernFix); *ServerCore: some files GPL-3.0" ;;
  0.1.1) LIC="MIT (FastSuite, FastWorkbench, FastFurnace, Placebo, Clumps, Alternate Current, ServerCore*, FerriteCore, Staaaaaaaaaaaack); LGPL-3.0 (ModernFix); *ServerCore: some files GPL-3.0" ;;
  *)     LIC="MIT (FastSuite, FastWorkbench, FastFurnace, Placebo, Clumps, Alternate Current, ServerCore*, FerriteCore); LGPL-3.0 (ModernFix, Lithium, ImmediatelyFast, OBE); GPL-3.0 (More Culling; *some ServerCore files); MIT (Particle Core)" ;;
esac
python3 ../.port-tools/merge-modjars.py "$OUT" "Optimization Compendium $V+26.1.2" "$LIC" "${JARS[@]}"
python3 - "$OUT" "$V" <<'PY'
import sys, zipfile, glob
def zi(n):
    i = zipfile.ZipInfo(n, date_time=(1980, 2, 1, 0, 0, 0)); i.compress_type = zipfile.ZIP_DEFLATED; i.external_attr = 0o644 << 16; return i
import os, re, tomllib
ver = sys.argv[2]
with zipfile.ZipFile(sys.argv[1]) as z: ids = {m["modId"] for m in tomllib.loads(z.read("META-INF/neoforge.mods.toml").decode())["mods"]}
lic = [f for f in sorted(glob.glob("LICENSES/*.txt")) if os.path.basename(f)[:-4].split("-")[0] in ids]
if any("GENERAL PUBLIC" in open(f, errors="ignore").read(3000) for f in lic) and ver not in ("0.1.0", "0.1.1"): lic.append("LICENSES/GPL-3.0.txt")
notice = f"NOTICE.{ver}" if os.path.exists(f"NOTICE.{ver}") else "NOTICE"
with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as z:
    z.writestr(zi("NOTICE"), open(notice, "rb").read())
    for f in lic: z.writestr(zi(f), open(f, "rb").read())
print("licences:", " ".join(os.path.basename(f) for f in lic), "| notice:", notice)
PY
sha256sum "$OUT"
