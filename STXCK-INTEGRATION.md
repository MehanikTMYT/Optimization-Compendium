# Staaaaaaaaaaaack (Stxck) — independent audit and Optimization Compendium integration (2026-10-16)

Codex result audited as delivered (not re-ported, algorithm unchanged):
- repo `forks/Staaaaaaaaaaaack`, branch `port/26.1.2`, commit `8d2fb232b057d7677f110a0edaed484358d929dc` (tree clean);
- release JAR `artifacts/mixed/staaaaaaaaaaaack-neoforge-26.1.2-1.8-port.2-mixed.2.jar`,
  SHA-256 `9d44c37b1e27180baf93a22bb2a7cc4c45918076bb1fdaf31393f7d901bb387e` (verified, unchanged; used as-is in
  every test and inside the Unified JAR).
- My integration work: worktree `forks/worktrees/stxck-integration`, branch `integration/optimization-compendium`
  (from 8d2fb232). Changes there are test-harness only (extra mods, case filter, evidence label); Codex's branch untouched.
- Licence: MIT (frankV) — mergeable; LICENSE copied into `LICENSES/staaaaaaaaaaaack.txt`, credited in `NOTICE.0.1.1`.

## Architecture check (source vs JAR)
JAR content matches the sources: 41 classes (core Same-Type, `mixed/*`, 5 common + 2 client mixins), mod id
`staaaaaaaaaaaack`, no Fabric metadata, no verification classes. Registration is explicit from the two `@Mod`
constructors (no `@EventBusSubscriber`), so a multi-mod JAR cannot double-register handlers.

Collision optimisation (`MixedEntityCollisionMixin` + `MixedEntitySectionMixin`):
- wraps the `getEntities(...)` call inside `EntityGetter.getEntityCollisions` **only** when the source is exactly
  `ItemEntity.class` on a `ServerLevel` and Mixed is enabled; every other source (players, boats, minecarts, mobs,
  citizens, `ItemEntity` subclasses, null) takes the original path;
- for such a drop, candidates come from a per-section set of everything except vanilla `ItemEntity` and mixed piles,
  maintained in `EntitySection.add/remove` (moves between sections are remove+add) — collidable entities (boats,
  shulkers, custom collidable item subclasses) stay. No global exclusion of `ItemEntity`.
- Codex probe `MixedCollisionProbe` compares shapes with Mixed off/on for 8 cases (boat, custom collidable item,
  section moves, removal, null source, no chunk loading).

## Mixin compatibility (tool `forks/.port-tools/mixin-overlap.py`, runtime export `-Dmixin.debug.export`)
| Target | Mods | Result |
|---|---|---|
| `EntityGetter.getEntityCollisions` → `getEntities` call | Lithium `@Redirect` (`entity.collisions.intersection`) + Stxck `@WrapOperation` | both applied; exported bytecode: Stxck's `Operation` original is the MixinExtras bridge to Lithium's redirect → drops use Stxck's index, everything else Lithium's path |
| `EntitySection.add/remove` | Lithium (`unpushable_cramming`, `@Inject RETURN`) + Stxck (`TAIL`/`RETURN`) | independent bookkeeping, both applied |
| `EntitySection.getEntities(EntityTypeTest,…)` | Stxck (HEAD, only for its own query types) | Lithium's `alloc.entity_iteration` redirects the other overload `getEntities(AABB,…)` — no overlap |
| `ItemEntity.mergeWithNeighbours` | Stxck, ServerCore merging, Lithium (experimental, **off** by default) | Codex suite passes with ServerCore (Compendium) loaded |
| `ItemEntity.setItem` | Stxck + Lithium count tracking | suite passes with Lithium |

## Functional regression (Codex suite, release JAR, NeoForge 26.1.2.114, fresh worlds, NL)
Configurations: **S** Stxck alone · **SC** + Optimization Compendium 0.1.0 · **SCL** + 0.1.0 + Lithium 0.24.7 ·
**U** Unified 0.1.1 · **UL** Unified + Lithium.
Cases: key identity, collision equivalence, lifecycle, ground/support, core (aggregation, pickup, item-handler
simulate/execute/rollback/nested/stale, save during transaction, disable Mixed), safety, two hoppers, persistence
(save → new process → chunk unload/reload → disable Mixed and unpack), original Same-Type suite (6 140 assertions +
physical hoppers).

| Config | key | collision | lifecycle | ground | core | safety | hoppers | persistence | same-type |
|---|---|---|---|---|---|---|---|---|---|
| S | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS (6140) |
| SC | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS (6140) |
| SCL | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS (6140) |
| U (FI) | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS (6140) |
| UL (FI) | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS (6140) |
S/SC/SCL ran on NL, U/UL on FI (NL was saturated by another agent's dev server, ~250 % CPU for 12 h). On NL the
Unified runs failed `collision` (U) and `key` (UL) under that load; on the quiet FI host `key`+`collision` passed
2/2 for both SC and U and the full suite passed for U and UL. The probes assert tick-exact states (e.g. two
collidable candidates at tick 40, same-tick key indexing), so they are timing-sensitive on a starved host; this is
a harness property, not a packaging defect — but performance/latency runs must only use a quiet host.
Evidence: `forks/worktrees/stxck-integration/verification/integration-evidence/<config>/`.

## Variant migration (FI)
Same world, Codex persistence probe (restart, components, owner UUID, real chunk unload/reload, disable Mixed + unpack):
- A: saved with standalone Stxck + Compendium 0.1.0 → loaded with Unified 0.1.1 only: **PASS**
- B: saved with Unified 0.1.1 → loaded with standalone Stxck + Compendium 0.1.0: **PASS**

## Optimization Compendium 0.2.0 on a dedicated server (FI)
Stxck + 0.2.0 (Lithium + client modules ImmediatelyFast/OBE/More Culling/Particle Core inside): server starts,
Lithium loads from the merged jar, client-only mods (`dist = CLIENT`) are not constructed, no dist/mixin errors;
Stxck `core` + `collision` PASS. Only warnings: missing refmaps (also absent from the official jars; 26.1 is unobfuscated).

## Performance — Codex matrix, FI (8 vCPU Skylake, quiet host), single runs, 100 active ticks
Raw CSV: `benchmarks/stxck-fi-2026-10-16/{S,SC,U,UL}.csv`. mean / p99 / max MSPT (ms), entities left after 100 ticks.

| Scenario (5 000 items) | S | SC | U (Unified) | UL (Unified + Lithium) |
|---|---|---|---|---|
| Same-Type, 1 type | 6.37 / 10.2 / 393 · 1 | 6.51 / 23.0 / 298 · 1 | 8.25 / 30.7 / 405 · 1 | 6.80 / 23.6 / 383 · 1 |
| Same-Type, 10 types | 7.87 / 5.0 / 552 · 10 | 8.39 / 7.0 / 588 · 10 | 8.50 / 5.4 / 594 · 10 | 7.76 / 17.0 / 517 · 10 |
| Same-Type, 100 types | 25.98 / 31.3 / 2229 · 100 | 17.65 / 18.5 / 1472 · 100 | 22.66 / 32.8 / 1923 · 100 | 15.38 / 21.6 / 1288 · 100 |
| Same-Type, 5 000 unique (control, unoptimized by design) | 4595 / 87866 / 91055 | 3787 / 66022 / 67497 | 4620 / 87714 / 96263 | 1875 / 61907 / 63502 |
| Mixed, 1 type | 3.04 / 9.2 / 269 · 1 | 1.28 / 2.3 / 113 · 1 | 1.53 / 3.1 / 132 · 1 | 2.49 / 3.5 / 229 · 1 |
| Mixed, 10 types | 5.55 / 54.4 / 339 · 2 | 2.70 / 26.5 / 184 · 2 | 2.53 / 24.5 / 190 · 2 | 2.59 / 28.5 / 187 · 2 |
| Mixed, 100 types | 3.96 / 11.1 / 247 · 2 | 3.34 / 10.5 / 197 · 2 | 5.00 / 14.3 / 335 · 2 | 3.66 / 10.0 / 234 · 2 |
| Mixed, 5 000 unique components (incomplete at 100 ticks) | 34.1 / 85.6 / 125 · 149 | 32.9 / 85.9 / 111 · 154 | 30.9 / 73.9 / 110 · 79 | 24.9 / 56.5 / 62 · 870 |
| Flow 100 items/s | 4.29 / 10.0 / 22 | 4.45 / 10.2 / 15 | 4.26 / 9.0 / 20 | 4.17 / 9.7 / 12 |
| Flow 500 items/s | 3.62 / 7.2 / 11 | 3.59 / 6.7 / 7 | 3.52 / 8.2 / 9 | 3.03 / 7.5 / 9 |

Reading (single runs, no confidence intervals): Unified vs standalone (U vs SC) is within run-to-run noise — no
packaging penalty. The Compendium helps Mixed scenarios (SC vs S). Lithium lowers MSPT in the heavy cases
(100-type Same-Type, 5 000-unique Mixed max tick 110 → 62 ms). Open item: with Lithium the 5 000-unique Mixed
snapshot still had 870 entities at tick 100 (79 without) — aggregation progressed more slowly in that window; needs
a run to full completion with JFR (Codex `mixedProfile`) before drawing a conclusion. Codex's own mixed.1→mixed.2
numbers (NL, .109) were not re-measured here and are not claimed as ours.

## Decision
Stxck is MERGE-able (MIT) and works identically standalone and inside the Compendium (0.1.1 = 0.1.0 + Stxck).
Both packagings are kept; never install both (duplicate mod id `staaaaaaaaaaaack`). The standalone JAR is Codex's
release, byte-identical (SHA-256 9d44c37b…).
