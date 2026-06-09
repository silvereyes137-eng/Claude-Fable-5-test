# EMBERVEIL — Development Plan

Build order is chosen so that every phase ends in a **verifiable** state against the real
Godot 4.3 binary (headless): import clean → parse clean → smoke test green.

## Phase 0 — Foundations (gate: engine boots project headlessly)
- Repo scaffolding, `project.godot` (GL Compatibility, autoloads, input map, layers),
  `.gitignore`, licenses, docs (this package).
- Validation harness: `tools/validate.sh` (godot --import, parse-all, smoke test).

## Phase 1 — Asset pipeline (gate: manifest + sheets render correctly in previews)
- Pixel DSL + palette; characters, monsters, pets, NPCs, tiles, props, effects, UI,
  icons, portraits, fonts, title art; SFX + music synthesis.
- Review pass on 4× contact sheets; iterate until quality bar is met (readable
  silhouettes, consistent palette, no orphan pixels, clean outlines).

## Phase 2 — Core runtime (gate: smoke test boots to a generated overworld)
- Autoloads (assets/db/events/game/audio/save/pools), theme builder, fonts.
- Data tables: stats, classes, skills, talents, items+affixes, monsters, pets, biomes,
  quests, NPCs/dialogue, loot tables.
- Actor base + player movement/dodge + camera + HUD skeleton + virtual joystick.

## Phase 3 — Combat (gate: kill a goblin pack with all 4 classes in smoke test)
- DamagePacket pipeline, statuses, crits, knockback, hit-stop, damage numbers, pools,
  projectiles, melee arcs, AoE zones, all 20 class skills, dodge i-frames.
- Enemy FSM + 8 species behaviors + elites; XP/levels/stat allocation; loot drops & pickup magnet.

## Phase 4 — World (gate: walk Brighthaven → forest → dungeon → boss → reward)
- Overworld generation (biomes, towns, roads, props, portals, secrets, spawners),
  day/night, minimap model + fog.
- Dungeon generator + special rooms + bosses + scaling; chests; treasure/secret rooms.

## Phase 5 — Meta systems (gate: full loop save/loaded identically)
- Inventory/equipment/character/talents UI; vendors; dialogue; quests (14) + tracker;
  pets (hatch/follow/fight/level/evolve) + pets UI; map screen; settings; save slots.

## Phase 6 — Polish (gate: review screenshots; perf budget assertions in smoke test)
- Spell/hit VFX everywhere, ghost trails, screen shake, vignettes, boss intros,
  level-up fanfare, toasts, tutorial hints.
- Music/ambience hookup, UI sounds, volume settings.
- Performance: pooling audit, AI LOD, draw-call sanity, particle budgets.

## Phase 7 — Ship (gate: PR with docs + screenshots + green validation)
- Android export preset + mobile project settings audit.
- Final headless validation run; commit generated assets; draft PR.

## Risk register
| Risk | Mitigation |
|---|---|
| GDScript errors w/o editor | Validate with real engine binary headlessly every phase |
| Procedural art quality | Palette-locked DSL + outline/shade passes + visual review of contact sheets each iteration |
| Mobile perf unknowns in container | Conservative budgets (see GDD §13), GL Compatibility, pooling, LOD; budgets asserted in smoke test |
| Scope blowout | Data-driven content; systems written once, content as tables |

## Definition of Done (prototype)
All GDD systems present and interacting; no placeholder art/audio; smoke test exercises
boot → class select → overworld → combat vs every species → dungeon → boss → loot →
level/talents/pets → save/load round-trip; project opens clean in Godot 4.3 editor.
