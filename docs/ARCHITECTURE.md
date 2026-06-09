# EMBERVEIL — Technical Architecture

Target engine: **Godot 4.3 stable**, GL Compatibility renderer, Android (arm64) primary,
desktop for development. Validated headlessly with the real engine binary in CI fashion
(`tools/validate.sh`).

---

## 1. Guiding principles

1. **Code-built scenes.** Apart from `main.tscn` (boot), every node tree is constructed in
   GDScript. Generated assets are described by a JSON **manifest**; the runtime builds
   `SpriteFrames`, `AtlasTexture`s, `TileSet`s, the UI `Theme`, and fonts from it. This keeps
   hundreds of assets wired without hand-maintained `.tres` files and makes the whole game
   verifiable headlessly.
2. **Data-driven content.** Classes, skills, talents, items, affixes, monsters, pets,
   quests, biomes, NPCs and dialogue live in `src/data/*.gd` as typed dictionaries.
   Systems read data; they do not special-case content (with documented exceptions for
   bespoke boss behavior).
3. **Pooling everywhere it counts.** Projectiles, damage numbers, VFX sprites, pickups,
   and particles are pooled (`Pools` autoload). Nothing hot allocates per frame.
4. **One source of truth for combat math** (`src/core/damage.gd`), used by players, pets,
   monsters, traps and DoTs alike.

## 2. Folder structure

```
res://
├── project.godot              # GL Compatibility, autoloads, input map, 1280×800 canvas
├── main.tscn                  # boot scene: root Node + main.gd
├── export_presets.cfg         # Android export preset (arm64, ETC2/ASTC)
├── assets/gen/                # ALL generated assets (committed)
│   ├── manifest.json          # sheets, animations, tiles, ui slices, audio, fonts
│   ├── sheets/*.png           # packed sprite-sheet atlases (characters, monsters, tiles…)
│   ├── audio/*.wav            # synthesized SFX + music loops
│   └── fonts/*.fnt|png        # generated BMFont pixel fonts (plain + outlined)
├── src/
│   ├── main.gd                # boot: builds Game root, menus, HUD layers
│   ├── autoload/
│   │   ├── assets.gd          # manifest loader: textures, SpriteFrames, TileSet, Theme, fonts
│   │   ├── db.gd              # aggregates src/data/* into lookup tables
│   │   ├── events.gd          # global signal bus
│   │   ├── game.gd            # run state, area transitions, clock, difficulty, shake
│   │   ├── audio.gd           # bus setup, music crossfade, ambience, pooled SFX voices
│   │   ├── save.gd            # JSON save slots (user://saves), autosave
│   │   └── pools.gd           # generic node pools
│   ├── core/                  # damage.gd, stats.gd, status.gd, loot.gd, xp.gd, cooldowns.gd, rngx.gd
│   ├── data/                  # classes, skills, talents, items, affixes, monsters, pets,
│   │                          # quests, biomes, npcs, dialogue  (pure data)
│   ├── entities/              # actor.gd (base), player.gd, player_skills.gd, enemy.gd,
│   │                          # enemy_brain.gd, boss.gd, pet.gd, npc.gd, projectile.gd,
│   │                          # melee_arc.gd, aoe_zone.gd, pickup.gd, chest.gd, portal.gd,
│   │                          # damage_number.gd, vfx.gd, shadow_blob.gd
│   ├── world/                 # area.gd (base), overworld.gd, worldgen.gd, dungeon.gd,
│   │                          # dungeon_gen.gd, spawner.gd, daynight.gd, minimap_model.gd
│   └── ui/                    # hud.gd, joystick.gd, action_cluster.gd, unit_frames.gd,
│                              # minimap.gd, boss_bar.gd, toasts.gd, pause_menu.gd,
│                              # inventory_ui.gd, character_ui.gd, talents_ui.gd, quests_ui.gd,
│                              # pets_ui.gd, map_ui.gd, settings_ui.gd, vendor_ui.gd,
│                              # dialogue_ui.gd, item_popup.gd, main_menu.gd, class_select.gd,
│                              # widgets.gd (shared builders), game_end.gd
├── tools/
│   ├── asset_gen/*.py         # the entire asset pipeline (see §5)
│   ├── smoke_test.gd          # headless integration test (boot → world → combat → save)
│   └── validate.sh            # import + parse + smoke test against real Godot binary
└── docs/                      # GDD, this file, DEVELOPMENT_PLAN, screenshots
```

## 3. Runtime composition

```
root
└── Main (main.gd)
    ├── WorldRoot (Node2D)           # current Area child: Overworld | Dungeon
    │   └── <Area> ── TileMapLayers (ground, decor, props-flat, walls, overhang)
    │                ├── YSort entities (player, pets, monsters, NPCs, props-tall, chests)
    │                ├── Projectiles/VFX/Pickups (pooled, reparented here on acquire)
    │                └── Lights (night/dungeon), CanvasModulate (day-night tint)
    ├── FXLayer (CanvasLayer 50)     # screen flashes, vignettes
    ├── HUD (CanvasLayer 80)
    ├── Menus (CanvasLayer 90)       # pause hub, vendor, dialogue, popups
    └── Overlay (CanvasLayer 100)    # toasts, transitions (fade), boss intro banner
```

- `Game.change_area(area_id, spawn_tag)` fades out, frees the old area, builds the new
  one (overworld is cached and re-parented, dungeons rebuilt per visit), fades in.
- **Persistent world state** (opened chests, found secrets, cleared bosses, quest flags)
  lives in `Game.flags` and serializes with the save.

## 4. Major systems

### 4.1 Asset manifest → runtime (assets.gd)
`manifest.json` entries:
- `anim`: `{sheet, frame_w, frame_h, x, y, count, fps, loop}` → built into one big
  `SpriteFrames` library keyed `"goblin/walk"`, `"warrior/attack_down"`, …
- `tile`: tile atlas coords + collision + animation columns → runtime-built `TileSet`
  per sheet with physics polygons added from manifest flags (solid / water / hole).
- `ui`: nine-patch margins and icon regions → `AtlasTexture` registry + `Theme`
  (panels, buttons, tabs, sliders, fonts, colors) built once at boot.
- `audio`: file + default volume/loop flag → preloaded `AudioStreamWAV`s, loop points set at runtime.
- `font`: BMFont files loaded as `FontFile` (plain + outlined variants).

### 4.2 Combat (core/damage.gd, entities/*)
`DamagePacket` (RefCounted): raw, school, crit flag, knockback vector, status list, source.
`Actor.take_damage(packet)` applies: shade-style immunities → armor/resist mitigation →
HP, hit-flash (white modulate spike), hit-stop (Engine.time_scale dip for 40 ms on crits),
knockback (mass-scaled), damage number spawn, status application, death → `Loot.drop()` +
XP orbs + `Events.enemy_died`. Players additionally get i-frames, screen shake, red vignette.

### 4.3 AI (enemy_brain.gd)
Shared FSM: SLEEP → WANDER → CHASE → ATTACK/SPECIAL → RECOVER → FLEE, with per-species
parameter blocks and override hooks (goblin flank vector, wolf circling, shade teleport,
necromancer summon budget, orc charge telegraph, slime split-on-death, skeleton reassemble,
spider web volleys). Movement: straight-line steering with wall probe; if blocked,
A* path via the area's `AStarGrid2D` (repath ≤ 2 Hz, paths cached). LOD: off-screen >900 px
ticks at 5 Hz, >1600 px sleeps (timer-checked). Bosses extend the FSM with phase tables.

### 4.4 World generation (worldgen.gd / dungeon_gen.gd)
Overworld: fixed seed → zone Voronoi (7 biome sites + falloff noise edges), height noise
for cliffs/lakes, roads (A* between settlements over cost map), biome prop scatter
(Poisson-ish jitter grid), town stamping (prefab plans in code: buildings, NPCs, props),
dungeon portals, secret spots, spawner regions. Output: tile layers + entity spawn lists +
minimap color image + AStar solid mask.
Dungeon: seeded BSP-ish room scatter + corridor carving; special room assignment
(entrance/stairs/treasure/secret/miniboss/boss) by distance ranking; brazier/prop dressing;
per-floor spawn tables from `biomes.gd` themes.

### 4.5 Items & loot (core/loot.gd)
`Loot.roll(table_id, item_level, luck)` → weighted base item + rarity roll (tier-biased) +
affix rolls from `affixes.gd` (slot-legal pools) + stat scaling by item level. Vendors use
the same generator with curated stock seeds. Drops spawn as pooled pickups with magnet-to-player.

### 4.6 Quests (game.gd + data/quests.gd)
Quest defs: id, giver, stages [{objective kind: kill/collect/visit/use/boss, target, count}],
rewards, follow-up. Counters advance via Events signals; UI reads live state; main-chain
gates (sigils) unlock the Citadel portal.

### 4.7 Save system (save.gd)
3 slots, JSON at `user://saves/slot_<n>.json`: hero (class/level/xp/stats/talents/gold),
inventory + equipment (serialized item dicts), pets (stable + active, levels), quest states,
world flags, clock, position/area, settings, playtime. Autosave on town enter, dungeon
clear, quest turn-in; manual save at inn/settings. Versioned for migration.

### 4.8 Audio (audio.gd)
Buses: Master → Music / Ambient / SFX / UI. Music: two crossfading players; per-area track
selection + combat intensity ducking. SFX: 12-voice round-robin pool, per-sound cooldown
(anti-spam), random pitch ±5%. Ambience: day/night + biome layers.

### 4.9 Performance kit
`Pools` (acquire/release by scene-builder callable), AI LOD, `VisibleOnScreenNotifier2D`-free
distance checks batched in one manager pass (4 Hz), CPUParticles2D presets ≤32 particles,
single atlas per domain (≤2048²), nearest filtering, physics layers: world/player/enemy/
player-hit/enemy-hit/pickup/sensor (minimal pair matrix), 60 FPS cap, monsters hard-capped,
damage numbers capped (oldest recycled).

## 5. Asset pipeline (tools/asset_gen)

Deterministic Python (Pillow + numpy), one command: `python3 tools/asset_gen/gen_all.py`.

1. `palette.py` — master 48-color palette + named ramps (skin, iron, gold, foliage per
   biome, fire/ice/arcane/poison/shadow schools…). Every sprite samples only these ramps →
   global visual consistency.
2. `sprites.py` core — tiny pixel "canvas" DSL: plot/line/disc/ellipse, 2-tone shading,
   1 px dark outline pass, dithering, mirroring, sheet packer that emits manifest entries.
3. Domain generators — `characters.py` (4 classes × 3 facings × idle/walk/attack/roll/hurt/die),
   `monsters.py` (8 species + 7 bosses + elite tinting), `pets.py` (4 species × 2 forms),
   `npcs.py`, `tiles.py` (7 biomes + town + 3 dungeon themes, animated water/lava),
   `props.py` (trees, rocks, furniture, chests, braziers…), `effects.py` (slashes, spells,
   explosions, rings, sparkles), `ui.py` (9-patches, bars, buttons, joystick, rings),
   `icons.py` (skills, items, statuses), `portraits.py`, `title.py` (logo + menu vista).
4. `fonts.py` — hand-authored 5×7 pixel glyph set → BMFont (.fnt+png) in plain and
   outlined variants, 1× and 2× sizes.
5. `audio_sfx.py` — DSP synth (osc/noise/FM + envelopes + filters) → ~40 WAVs.
   `audio_music.py` — pattern sequencer (square/tri/saw/noise voices, echo, per-track
   scale/progression/instrumentation) → 11 music loops + ambience beds.
6. `gen_all.py` — runs everything, packs sheets, writes `manifest.json`, emits 4× preview
   contact sheets to `docs/screenshots/` for review.

All generated output is committed; the pipeline is reproducible (`--seed` fixed).
License: generated assets are CC0; code MIT.

## 6. Input & display

- Touch: floating joystick (left half), action cluster buttons (multi-touch tracked by
  index), tap = interact/menus. Keyboard/mouse dev fallback (WASD + Space dodge + J attack
  + UIOP skills, E interact, Esc menu).
- Display: 1280×800 base, `canvas_items` stretch, `expand` aspect, nearest filtering,
  camera zoom 3× (≈427×267 world px visible), UI authored for 1280×800 and scales.
- Android: landscape sensor lock, immersive mode, GL Compatibility, ETC2/ASTC textures.
