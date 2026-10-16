# Optimization Compendium 2.x — audit (Minecraft 26.1.2 / NeoForge 26.1.2.114 / Java 25), 2026-10-16

Status legend: DONE / QA / WAIT / BLOCKED. Decision legend: MERGE / STANDALONE / EXPERIMENTAL / WAIT / SKIP.
All JARs are the official Modrinth files (SHA-1 verified on download): `forks/optimization/official-jars-2.1/`
(`manifest.json`, `SHA256SUMS`). The 0.1.0 baseline (9 mods) is unchanged: `optimization_compendium-0.1.0+26.1.2.jar`.

## 1. Availability and licences (licence = the one inside the released JAR; it wins over the Modrinth page)

| Mod | Version (NeoForge 26.1.2) | Licence in JAR | Side | Required deps | Decision |
|---|---|---|---|---|---|
| Lithium | mc26.1.2-0.24.7 | LGPL-3.0-only | both | — | MERGE after QA (P0) |
| ImmediatelyFast | 1.15.3+26.1 | LGPL-3.0-or-later | client | — | MERGE candidate (client) |
| Optimized Block Entities (OBE) | 1.1.52 | LGPL-3.0-or-later | both | — | MERGE candidate, sign module vs IF to be measured |
| More Culling | 1.7.3 | GPL-3.0-only | both | Cloth Config | MERGE candidate (makes the combined JAR GPL-3.0 as a whole; ServerCore parts already GPL) |
| Particle Core | 0.3.2+26.1 | MIT | client | Fzzy Config, Kotlin for Forge | MERGE candidate (deps stay external) |
| Signs Faster | 1.0.3 | **All Rights Reserved** (Modrinth page says CC-BY-4.0) | both | — | STANDALONE (no redistribution inside our JAR) |
| Fast Paintings | 26.1.2-1.4.0 | Supplementaries Team License v1.3 | both | Moonlight Lib | STANDALONE |
| Entity Culling | 1.11.3 | tr7zw Protective License | both | — | STANDALONE (already in the pack) |
| Sodium | 0.9.2 | Polyform Shield 1.0.0 | both | — | STANDALONE (external client module) |
| Iris | 1.11.4+26.1 | LGPL-3.0-only | client | Sodium | STANDALONE (renderer add-on, profile-dependent) |
| Sodium Extra | 0.9.4 | LGPL-3.0 | client | Sodium | STANDALONE (optional) |
| Distant Horizons | 3.3.3-26.1.2 | LGPL-3.0 (+ logo licence) | both (server-side LOD optional) | — | STANDALONE external client module, PROFILE_B (P1) |
| Async | 0.2.5+alpha | GPL-3.0 | both | — | EXPERIMENTAL (separate test server only, P4) |
| Voxy | — (Fabric only, newest 0.2.19-beta for 26.2) | ARR | client | — | WAIT (no NeoForge build; ARR → no port without permission) |
| GGTU | — (26.1.2 build 5.1.3 is Fabric; NeoForge builds only for 1.21.1) | ARR | client | — | WAIT (no NeoForge 26.1.2; ARR → no port without permission) |
| VulkanMod | — (Fabric/Quilt only) | LGPL-3.0 | client | — | WAIT (Fabric renderer: no mechanical JAR merge; no NeoForge port) |
| "Vulcan" | — | — | — | — | SKIP (no Minecraft renderer by that name; search hits are unrelated anti-cheat/packs) |
| Sodium Vulkan backend | — | — | — | — | WAIT (not released) |

## 2. Mixin overlap (tool: `forks/.port-tools/mixin-overlap.py`, raw: `.port-tools/qa-out/overlap-*.txt`)

### Server side: Lithium vs the 9 merged mods and Stxck (mixed.2 build, read-only)
| Target | Mods | Risk |
|---|---|---|
| `PalettedContainer.acquire/release` | FerriteCore and Lithium (`chunk.no_locking`) both `@Overwrite` | conflict — one overwrite wins; runtime log + chunk QA decide; fallback `mixin.chunk.no_locking=false` |
| `ItemEntity.mergeWithNeighbours` | Lithium `experimental.item_entity_merging`, ServerCore merging, Stxck (2 mixins) | Lithium part is under `mixin.experimental` (default **false**) → inactive |
| `ItemEntity.setItem` | Lithium count tracking, Stxck | runtime QA with Stxck |
| `EntityGetter.getEntityCollisions` | Lithium `entity.collisions.intersection`, Stxck Mixed collision | runtime QA with Stxck (Mixed Aggregation) |
| `EntitySection.add/remove/getEntities` | Lithium (cramming, entity iteration), Stxck Mixed section | runtime QA with Stxck |
| `AbstractFurnaceBlockEntity.serverTick` | FastFurnace (fleet fix), Lithium furnace sleeping | furnace `/reload` override test in the bench |
| `ServerChunkCache.tickChunks` | Lithium spawning, ServerCore | bench |
| `LevelChunk.<init>`, `ServerLevel.<init>`, `ChunkHolder.updateFutures`, `RedStoneWireBlock` | Lithium + ServerCore / ModernFix / Alternate Current | constructor/hook injections, low risk; bench |
| `ExperienceOrb.canMerge` | Clumps, ServerCore (existing) | known compatible |

### Client side: renderers and optimizers
- `AbstractSignRenderer.submitSignText/extractRenderState`: **ImmediatelyFast sign_text_buffering, OBE, Signs Faster,
  More Culling** — at most ONE text cache may stay enabled (Signs Stress Test decides; others disabled in config).
- `PaintingRenderer.submit`: Fast Paintings, More Culling, Sodium. `ParticleEngine.createParticle`: Particle Core, Sodium.
- `LevelRenderer.cullTerrain/prepareChunkRenders`: Sodium `@Overwrite` + DH/Iris injections — supported combination
  by their authors (DH and Iris target Sodium); Voxy/VulkanMod would compete here → never together.
- `SectionCompiler.compile`: ModernFix + OBE (OBE also hooks Sodium's meshing task) — client QA.

## 3. Async (static audit)
85 mixins; ticks **all** entities in parallel except `synchronizedEntities` (default: experience orbs, items, TNT),
patches the server watchdog, chunk map, POI, pathfinding and vanilla collections. Default config would tick
MineColonies citizens, Create contraptions, Mekanism/AE2 entities off-thread → violates the "no global async for
modded entities" rule. Experiment only with `synchronizedEntities` covering every modded namespace, on a test server.

## 4. Hosts (read-only audit, nothing changed)
| | FI (vdsfi) | NL |
|---|---|---|
| Virtualisation | KVM | KVM |
| vCPU | 8 × Xeon Skylake (IBRS) 2.0 GHz | 4 × EPYC 7451 2.0 GHz |
| RAM / swap | 12 GB / 512 MB (**swap full**) | 6 GB / 8 GB |
| Load (snapshot) | PZ server 2.8 GB RSS + gateways/agents; ~3.8 GB available | Codex/Claude agents, Stxck verification runs; ~3.6–4.3 GB available |
| JDK | Ubuntu OpenJDK 25.0.4.1 (also 11/17/21) | Ubuntu OpenJDK 25.0.4.1 |
| JDK 25 flags verified | `UseCompactObjectHeaders` (product), `UseZGC` (generational only), G1 | same |
A pack server with Create/AE2/MineColonies needs 6–8 GB heap + ~2 GB native; neither host can give that today
without stopping other services → the runtime profiles stay templates until a host is assigned.
