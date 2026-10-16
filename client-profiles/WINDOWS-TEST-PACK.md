# Client benchmark pack (Windows 11, RTX 4070 Laptop, 2560x1440 @ 240 Hz, Java 25)

Headless VPS results are not GPU results; these runs need the gaming laptop.

## Setup (once)
1. Prism Launcher → new instance: Minecraft 26.1.2, NeoForge 26.1.2.114, Java 25 (Temurin/Microsoft 25).
   Memory: -Xmx6G (same for every run).
2. Mods: the pack client mods + `optimization_compendium-*.jar` + the profile JARs from `profiles.yaml`.
3. Video settings fixed for all runs: 2560x1440 fullscreen, VSync OFF, max framerate unlimited, render distance 16,
   simulation distance 8, graphics Fancy, smooth lighting on, particles All, biome blend 5x5, GUI scale 3.
4. NVIDIA: power mode "Prefer maximum performance", laptop on AC power, same thermal profile every run.
5. Capture tool: PresentMon 2.x (or CapFrameX) — records frametime, GPU busy, display FPS (frame generation aware).

## Scenes (worlds from `benchmarks/worlds/`, seed + /tp coordinates fixed)
| Scene | Content | Camera path |
|---|---|---|
| signs | 1000 signs (normal + hanging, both sides, glow, coloured, Cyrillic, long lines) | `/tp @s 0 80 -40 0 10`, 60 s still + 30 s strafe |
| colony | MineColonies city (warehouse wall of chests, workers, build holograms, Domum blocks) | fixed fly-through command block path |
| factory | Create (encased fans, belts, Flywheel), Mekanism, AE2 | same |
| decor | paintings, banners, item frames, Domum Ornamentum | same |
| far | Regions Unexplored forest, Chunky-pregenerated 2048x2048 | LOD runs: 64/128/256/512 chunks |

## Run order (one variable at a time)
A base (no new optimizers) → B +ImmediatelyFast → C1/C2/C3 sign-text variants → D +OBE → E +More Culling →
F +Particle Core → G final; then PROFILE_B (DH 64/128/256/512).
Each run: load world, wait 60 s, record 90 s, repeat 3x; report mean of the 3.

## What to record (PresentMon CSV + F3)
average FPS, 1% low, p95/p99 frametime, CPU frame time (MsBetweenPresents vs MsGPUActive), GPU busy, VRAM (Task
Manager dedicated GPU memory), process RAM, F3 "E:" (entities) and block-entity count, sign text prep time (OBE/IF
debug overlay if present). Visual checks: signs edited after chunk load, chest open/close animation, Lootr chests,
resource pack switch, transparent blocks/Domum models while moving the camera (no popping), EMI/AE2/BlockUI text.

`collect.ps1` (next to this file) renames the PresentMon CSVs to `<profile>-<scene>-<n>.csv`; send them back for the report.
