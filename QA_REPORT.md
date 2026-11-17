# QA_REPORT — Optimization Compendium 0.2.1 (Optimized Block Entities 1.2.6)

Date: 2026-11-17 · Target stack: Minecraft 26.1.2, NeoForge 26.1.2.126, Java 25 · Host: de (KVM, 8 vCPU,
**no GPU — llvmpipe only**), QA harness `.agent-sandbox/obe-126/qa-harness` (moddev2, private Xvfb `:98`).

Legend: **PASS** / **FAIL** / **NOT TESTED**.

## 1. Source and licence verification — PASS

| Check | Result |
|---|---|
| Official release JAR | Modrinth `obe` 1.2.6 for NeoForge 26.1.2, file `obe+26.1.2-neoforge-1.2.6.jar`, id `cEokRCzr`, **SHA-1 `bc8aa22641d2245167f63c81ca6b8ff03a832903` verified against the Modrinth API**; local SHA-256 `8a59eb9554940d7d892890e24b8ee20790239a37b16037e58117a9de68dabc40` |
| Sources | `github.com/maDU59/OptimisedBlockEntities`, branch **`neoforge-26.1.2`**, head `d2be37f2` (2026-11-15 19:00, the release commit window): `mod_version=1.2.6`, `neo_version=26.1.2.126`, `minecraft_version=26.1.2` |
| Source ↔ JAR identity | `obe.mixins.json` on the branch is **byte-identical** to the one in the JAR; `META-INF/accesstransformer.cfg` identical apart from CRLF/LF; `[[mods]]` builds `version="1.2.6"`, `license="${mod_license}"` = `LGPL-3.0-or-later` |
| Licence | `LICENSE` in the repo = full **GNU LGPL v3** text (168 lines); `neoforge.mods.toml` declares `license="LGPL-3.0-or-later"`; same declaration in OBE 1.1.52. Fleet `LICENSES/obe.txt` (LGPL-3.0 text) and `NOTICE`/`NOTICE.0.2.1` credit `maDU59` + source URL — **kept, version bumped to 1.2.6** |
| JAR contains no own licence file | licence is carried by mods.toml + our `LICENSES/obe.txt` (as with 1.1.52) |

### What 1.2.6 adds over 1.1.52 (115 → 144 files)
New client mixins: `BlockEntityRendererMixin`, `AtlasManagerMixin`, `ModelManagerMixin` (moved from `mixin/core`),
`NeoForgeVanillinConfigMixin`, chest- compat mixins (IronChest / Pipez / FramedBlocks / Lootr already present),
`CompatChestBlockRendererMixin`; new compat classes (Amendments, EveryCompat, TwilightForest, Vanillin, EntityCulling,
ImmediatelyFast, blacklist); `assets/obe/blacklist.json`, `icon-white.png`, new registry helpers
(`ModelGetter`, `SpecialModelBuilderGetter`); 34 → **41 `client` mixins**, all still in the `client` array.

## 2. Client-only safety — PASS (static) / see §4 for the runtime proof

- Every mixin of `obe.mixins.json` is in the **`client`** array (`"mixins": []`, `"server": []`) → not applied on a
  dedicated server.
- `fr.madu59.obe.OBE` (`@Mod("obe")`, no dist) has an **empty constructor** — it touches no client class.
- `fr.madu59.obe.OBEClient` is a second entrypoint annotated **`@Mod(value="obe", dist=[Dist.CLIENT])`** → NeoForge
  does not construct it on a dedicated server (same structure as the already-QA'd 1.1.52).
- Sodium-compat mixins are `@Pseudo` (targets may be absent), so a client without Sodium is safe too.
- Access transformer only widens `net.minecraft.client.*` / BE classes; unused classes are never loaded on the server.

## 3. Conflict audit (tool: `forks/.port-tools/mixin-overlap.py`, raw `.agent-sandbox/obe-126/qa/overlap-*.txt`)

OBE 1.2.6 vs each pack module — **no `@Overwrite`/`@Overwrite` pair anywhere; OBE itself contains no `@Overwrite`**:

| Module | Same-method overlaps | Same-class only | vs 1.1.52 |
|---|---|---|---|
| **Sodium 0.9.2** | `LevelRenderer.extractVisibleBlockEntities` (OBE + 2 Sodium mixins) | `AtlasManager` (**new in 1.2.6**), `LevelRenderer` | +AtlasManager only |
| **ImmediatelyFast 1.15.3** | `AbstractSignRenderer.submitSignText` | `SignText` | unchanged |
| **ModernFix 5.27.24** | `SectionCompiler.compile` (ModernFix `RebuildTaskMixin` + OBE) | `ModelManager` | unchanged |
| **More Culling 1.7.3** | `AbstractSignRenderer.extractRenderState` | `LevelRenderer`, `BlockStateModelSet`, `ModelManager` | unchanged |
| **FerriteCore 9.0.0** | — | — | unchanged (no overlap) |
| **Iris 1.11.4** | `ChunkBuilderMeshingTask.execute`, `AbstractSignRenderer.submitSignText` | `SodiumWorldRenderer`, `RenderSectionManager`, `LevelRenderer`, `BannerRenderer` | unchanged |
| **Distant Horizons 3.3.3** | — | `LevelRenderer` | unchanged |
| Lithium 0.24.7 (inside the JAR) | `BlockEntity.<init>` (**new in 1.2.6**), `BlockEntity.setBlockState`, chest/ender/shulker animation methods | — | +`<init>` |
| Particle Core 0.3.2, Entity Culling 1.11.3 | — | 4 classes (Entity Culling) | n/a |

Decisions carried over from `AUDIT-2.1.md` (unchanged by 1.2.6): **exactly one sign-text cache** may stay enabled
(OBE / ImmediatelyFast `sign_text_buffering` / More Culling / Iris all patch `AbstractSignRenderer`); the Sodium and
ModernFix overlaps are injector-vs-injector and were re-verified at runtime (§4).

## 4. Runtime QA — PASS (one client FAIL found and fixed, see below)

Artifact under test: `optimization_compendium-0.2.1+26.1.2.jar`, **SHA-256
`d973e5cdc3e53e67187adcb69b1c5787cc0979ae8d21793368c6cc9b8a5c1be7`** (all 7 entries of `SHA256SUMS` verify).

| # | Check | Result | Evidence |
|---|---|---|---|
| 4.1 | Build | **PASS** | `./build.sh 0.2.1` → 2418 files, 14 jars, jarjar=6, licences 15 + `NOTICE.0.2.1` embedded; `sha256sum -c SHA256SUMS` → 7/7 OK |
| 4.2 | Dedicated server start | **PASS** | `qa-server.sh` on the final JAR: `STARTED saved=yes reload=yes errors=3`, `Done (11.253s)`, world copied to `run/saves/qaobe` |
| 4.3 | OBE present and current | **PASS** | `[obe] Found status: UP_TO_DATE Current: 1.2.6`; `optimization_compendium-0.2.1+26.1.2.jar` in the server Mod List; no client class loaded (§2) |
| 4.4 | Block entities — server side | **PASS** | 16-block BE platform built over RCON batches (`fill` stone pad + `setblock`: chest, ender chest, white shulker box, banner, red bed ×2, lectern, decorated pot, skeleton skull, oak sign, hanging sign, bell, copper golem statue …); `data get block` returns the expected `id`/NBT; sign text written as `OBE 1.2.6` |
| 4.5 | `/reload` | **PASS** | `[Rcon: Reloading!]` after `reload`, no errors, server keeps running |
| 4.6 | Server save | **PASS** | `saved=yes`, `world copied to run/saves/qaobe` |
| 4.7 | Client start (1st attempt) | **FAIL → fixed** | `ExceptionInInitializerError … me.fzzyhmstrs.particle_core.PcDisable.LOGGER is null` → screen «Error loading mods / Failed to create entrypoint object». **Not an OBE defect**: the Kotlin→Java port of `PcDisable` declared `INSTANCE = new PcDisable()` *before* `LOGGER`/`GSON`. Fixed in `optimization/ParticleCore` (commit `9de0ca3`), JAR rebuilt, Compendium rebuilt — see §4.9 |
| 4.8 | Client start + join (after fix) | **PASS** | run 1 (`RUN-EXIT=124` = harness timeout, world already loaded): `Dev joined the game`, `Total time to load game and open world was 90.6 s`, no crash report, no «Error loading mods». Run 1 used the preceding build `f239d669…`, which differs from the final `d973e5cd…` **only in the embedded `NOTICE` text** (the PcDisable fix and all code were already in it) |
| 4.9 | Client on the **final** JAR | **PASS** | runs 2 and 3 both use `d973e5cd…` (verified by SHA of `run/mods/…jar`): `RUN-EXIT=0` (clean exit through *Quit Game*), `All dimensions are saved` after *Save and Quit to Title* |
| 4.10 | Block entities — client render | **PASS** | screenshots `qa/out/run2_ingame1.png`, `run2_ingame2.png`, `run3_ingame.png`: the BE platform renders (chest, ender chest, shulker box, banner, beds, lectern, decorated pot, skull, signs, bell, copper golem statue, …) with correct models — no black/missing models, no missing textures, no render crash |
| 4.11 | Save / reopen | **PASS** | server save (4.6) → client opens it (run 1) → client *Save and Quit to Title* writes `level.dat` + `All dimensions are saved` → client reopens the same world (run 3) and quits cleanly. Chain: `20:56` server → `21:00` client → `21:28` client save → `21:34` reopen |
| 4.12 | `InjectionError` / mixin injection failures | **PASS** | `grep -r "InjectionError\|FATAL"` over every QA log (`client*.log`, `server.log`, `run/logs/*`) → **0 matches** |
| 4.13 | Crash reports | **PASS** | `run/crash-reports/` empty after all runs |

### 4.9a The Particle Core failure (client-only, caught by this QA)

`me.fzzyhmstrs.particle_core.PcDisable` is a Java port of the Kotlin `object PcDisable`. The port put
`public static final PcDisable INSTANCE = new PcDisable();` above `LOGGER`/`GSON`; static initializers run
top-down, so the constructor read a null `GSON`, caught the NPE and logged to a null `LOGGER` →
`ExceptionInInitializerError: "PcDisable.LOGGER" is null` while FML created the entrypoint.
A dedicated-server smoke cannot see this: `particle_core` is `side=CLIENT`, so the class is never initialized
there (the server smoke was green throughout). Fix: declare `LOGGER`/`GSON` **before** `INSTANCE`
(`optimization/ParticleCore` commit `9de0ca3`); the rebuilt module differs from 0.2.0's only in
`PcDisable.class` + `PcDisable$DisabledOptimizations.class`, `particle_core.mixins.json` byte-identical.
Recorded as trap #84 in `AGENTS.md`.

### Known benign noise (identical to 0.2.0, not regressions)

- `mixin … Error loading class: … ClassNotFoundException` for Quark `BackpackMenu`, IronChest, Lootr, Pipez,
  FramedBlocks, EveryCompat, Vanillin — optional compat targets that are simply not installed (OBE 1.2.6 adds
  three more of these; they are `@Pseudo`/client-compat probes).
- `NeoForge Version Check` gson `JsonSyntaxException: Expected BEGIN_OBJECT but was STRING` — the Mojang
  version-check payload, unrelated to the pack.
- `ModernFix: No rules matched mixin 'perf.dynamic_resources', treating as foreign and disabling!` — ModernFix's
  own config rule, present in 0.2.0 too.
- `Sodium has applied one or more workarounds … [NO_ERROR_CONTEXT_UNSUPPORTED]` — llvmpipe/Xvfb GL.
- `GL ERROR 65547: X11: Standard cursor shape unavailable` while quitting — Xvfb limitation, not a mod issue.
- `Reference map '*.refmap.json' could not be read` — dev-time refmap notice (normal for this setup).

Server smoke error count stays at **3**, all benign (Quark `BackpackMenu` ClassNotFound + two gson
version-check lines) — same three as in the 0.1.x/0.2.0 smokes.

## 5. Performance comparison — NOT TESTED

This host (`de`) has **no GPU**: the client runs on Mesa **llvmpipe** software rendering, so any FPS number
measured here would be meaningless — per the QA rules, llvmpipe is not a benchmark.

FPS/1 %-low comparison for 0.2.0 vs 0.2.1 (OBE 1.1.52 → 1.2.6, sign-text and block-entity render paths) must be
run on a real GPU: use the Windows harness in **`client-profiles/WINDOWS-TEST-PACK.md`**
(Windows 11, RTX 4070 Laptop, 2560×1440 @ 240 Hz, Java 25, PresentMon/CapFrameX, same mod set from
`client-profiles/profiles.yaml`, sign-text stress + block-entity scenes). Until that run exists:
**average FPS, 1 % low, frametimes, GPU busy — NOT TESTED.**
