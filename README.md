# Optimization Compendium (Minecraft 26.1.2 / NeoForge)

One mod file with the pack's performance mods. Every mod keeps its own mod id, config file, mixins and resources —
the jar is a lossless fold of the official releases made by `../.port-tools/merge-modjars.py` (`./build.sh`).

| Mod (mod id) | Version | Source | License |
|---|---|---|---|
| FastSuite (`fastsuite`) | 7.0.0 | official Modrinth/CF jar | MIT |
| FastWorkbench (`fastbench`) | 10.0.0 | official | MIT |
| FastFurnace (`fastfurnace`) | 10.0.0-fleet.1 | official + **fleet fix** (recipe-cache invalidation on data reload) | MIT |
| Placebo (`placebo`) | 10.0.2 | official (library required by the three above) | MIT |
| Clumps (`clumps`) | 26.1.2.1 | official | MIT |
| Alternate Current (`alternate_current`) | 1.9.0 | official | MIT |
| ServerCore (`servercore`) | 1.5.19 | official (jar-in-jar libs kept) | MIT, some files GPL-3.0 |
| FerriteCore (`ferritecore`) | 9.0.0 | official (author signature not preserved by repacking) | MIT |
| ModernFix (`modernfix`) | 5.27.24 | official | LGPL-3.0 |

License texts: `LICENSES/`, summary: `NOTICE` (both inside the jar).

## Packaging rules
- Two variants, never together: **combined** (`optimization_compendium-*.jar`) or **independent** (the official jars
  from `../optimization/official-jars/` + `FastFurnace-26.1.2-10.0.0-fleet.1.jar`). Installing both is impossible —
  NeoForge refuses duplicate mod ids at startup.
- No class is rewritten; no duplicate classes (the merger aborts on any differing duplicate class/JSON); access
  transformers are renamed per mod id and declared; jar-in-jar metadata and service files are merged.
- The same tool folds the Compendiums into the pack-wide jar later.

## FastFurnace fleet fix
Upstream FastFurnace caches the last matching recipe (and the last failed input) per furnace and never resets it, so
after `/reload` (datapack/KubeJS recipe changes) a furnace keeps cooking with the recipe of the previous
RecipeManager and does not see a recipe newly added for an input that failed before. Benchmark mode D reproduced it
(raw iron kept giving iron after a datapack switched it to gold; vanilla and the other modes gave gold).
Fix: `FastFurnace.recipeGeneration` is bumped on every server data load (`TagsUpdatedEvent`, SERVER_DATA_LOAD); a
furnace drops its cache when its generation differs. Cooking time and results are untouched.

## FastCraft (1.7.10) — what is covered today
FastCraft is All-Rights-Reserved and closed source: nothing of it is used. Its publicly documented areas and their
modern equivalents in the pack:

| FastCraft area (public description) | Covered by |
|---|---|
| Faster/leaner model & texture loading, lower RAM | ModernFix (dynamic resources, faster loading), FerriteCore (blockstate/model memory) |
| Chunk rendering, smooth-lighting, fog/particles cost | Sodium, ImmediatelyFast, More Culling (pack mods, USE_READY) |
| Server tick: entity/chunk ticking, item & XP entity counts | ServerCore (activation range, dynamic view distance, merging), Clumps (XP orbs), Lithium |
| Redstone update storms | Alternate Current |
| Recipe lookups (crafting/furnaces) | FastSuite, FastWorkbench, FastFurnace |
| Lighting engine | vanilla 26.1 engine (ScalableLux optional, see roadmap) |
| Chunk generation/IO threading | C2ME (QA in roadmap) |
No gap was found that justifies own code now; pack-specific caches stay planned in "Modpack Performance Core".

## 0.2.x — additions to the baseline

| Mod (mod id) | Version in 0.2.0 / 0.2.1 | Side | License |
|---|---|---|---|
| Lithium (`lithium`) | 0.24.7 / 0.24.7 | both | LGPL-3.0-only |
| ImmediatelyFast (`immediatelyfast`) | 1.15.3 / 1.15.3 | client | LGPL-3.0-or-later |
| Optimized Block Entities (`obe`) | 1.1.52 / **1.2.6** | client | LGPL-3.0-or-later |
| More Culling (`moreculling`) | 1.7.3-fleet.1 / 1.7.3-fleet.1 | both | GPL-3.0-only |
| Particle Core (`particle_core`) | 0.3.2-fleet.1 / 0.3.2-fleet.1 | client | MIT |

`0.2.1` changes one module version: **OBE 1.1.52 → 1.2.6** (official Modrinth release for NeoForge 26.1.2,
SHA-1 `bc8aa22641d2245167f63c81ca6b8ff03a832903`, sources `maDU59/OptimisedBlockEntities` branch `neoforge-26.1.2`
commit `d2be37f2`, `mod_version=1.2.6`, LGPL-3.0-or-later), plus a crash fix inside Particle Core
(`me.fzzyhmstrs.particle_core.PcDisable`: static field order — `LOGGER`/`GSON` must be declared before
`INSTANCE = new PcDisable()`; without it the client died at mod load with
`ExceptionInInitializerError: "PcDisable.LOGGER" is null`, a Kotlin→Java port regression that a dedicated-server
smoke cannot catch because `particle_core` is client-side). Only the two `PcDisable*.class` files change;
mixin configs are byte-identical. Build: `./build.sh 0.2.1`; QA: `QA_REPORT.md`.

### OBE notes
- **Client-side only**: every mixin lives in the `client` array of `obe.mixins.json`, the `@Mod` constructor of
  `fr.madu59.obe.OBE` is empty and no client class is referenced from it, so a dedicated server loads the mod id
  and touches nothing else (verified by the 0.2.1 server smoke, see QA_REPORT.md).
- **Merging is mechanically safe** (same rules as every other module: own mod id, own mixin config `obe.mixins.json`,
  own access transformer `META-INF/obe_at.cfg`, own `assets/obe/*`), so OBE stays inside the Compendium instead of a
  standalone JAR — installing both is impossible anyway (duplicate `obe` mod id).
- Known mixin overlaps with pack modules (audit tool `.port-tools/mixin-overlap.py`): `AbstractSignRenderer`
  (OBE / ImmediatelyFast sign-text / More Culling / Iris) — only ONE sign-text cache may stay enabled;
  `SectionCompiler.compile` (ModernFix + OBE), `LevelRenderer.extractVisibleBlockEntities` (Sodium + OBE),
  `ChunkBuilderMeshingTask.execute` (Iris + OBE), Lithium `BlockEntity`/chest-lid methods. None is an
  `@Overwrite` pair; details in `QA_REPORT.md`.
