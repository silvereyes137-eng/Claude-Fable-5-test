# EMBERVEIL — Game Design Document

*A 2D fantasy action RPG for Android tablets (Godot 4.3, GL Compatibility renderer).*

---

## 1. High Concept

You are a Veilbearer — one of four heroes sworn to relight the Ember Sigils before the
Archnecromancer Vhorlak drowns the realm of Emberveil in permanent dusk. Explore seven
biomes, clear procedurally generated dungeons, tame and evolve pets, build a talent
spec, and gear up through a five-tier rarity system in fast, readable, real-time combat
designed for touch.

- **Genre:** Top-down real-time action RPG (Secret of Mana / Hyper Light Drifter pacing)
- **Platform:** Android tablets — reference device Samsung Galaxy Tab S9+ (2800×1752, 120 Hz)
- **Session length:** 10–40 minute loops (town → quest → biome → dungeon → reward → town)
- **Art:** Polished 16 px pixel art, fully procedurally generated, consistent 48-color master palette
- **Audio:** Fully synthesized chiptune-orchestral score + DSP sound effects

## 2. Player Fantasy & Core Loop

1. **Prepare** in Brighthaven: accept quests, buy gear/potions, hatch or swap pets, spend talent points.
2. **Travel** through an open overworld with day/night, roaming monsters, secrets, and outposts.
3. **Delve** a procedural dungeon: fight packs, defeat the floor-2 miniboss, loot the treasure
   room, find the cracked secret wall, kill the boss.
4. **Reward**: rare loot, XP for hero *and* pet, quest progress, an Ember Sigil from story dungeons.
5. **Grow**: level up, allocate stats, unlock talents, evolve pets — return stronger.

The loop closes when three Ember Sigils unlock the Citadel of Dusk in the Darklands and
Vhorlak is defeated (victory screen + free play continues).

## 3. Classes

All classes share controls (move / dodge / basic attack / 4 skills) but differ in stats,
scaling, skill kits, animations, weapon visuals, and talent trees.

| | Warrior | Mage | Wizard | Rogue |
|---|---|---|---|---|
| Fantasy | Unbreakable vanguard | Elemental artillery | Arcane manipulator | Lethal shadow |
| Combat style | Melee arcs, crowd control, soak damage | Mid-range fire/ice AoE bursts | Summoned orbs, space/time control, beams | Burst melee, crits, poison, stealth |
| Primary stat | STR | INT | INT | AGI |
| HP / Mana growth | Very high / low | Low / high | Low / very high | Medium / medium |
| Strength | Survivability, AoE stuns | Highest AoE damage, status stacking | Safety, utility, sustained DPS | Highest single-target burst, mobility |
| Weakness | Short reach, slow cooldowns | Fragile, mana hungry | Low burst, projectile reliant | Fragile, must commit to melee |
| Basic attack | Sword arc (combo ×3) | Firebolt projectile | Arcane bolt (slight homing) | Dual dagger stabs (fast) |

### Skill kits (unlock at level 1 / 3 / 5 / 8)

**Warrior** — *Shield Bash* (cone stun + knockback), *Whirlwind* (spin AoE, moves while
spinning), *War Cry* (self buff: +ATK/+armor, fear-flinches nearby), *Crushing Charge*
(dash that drags enemies, slams into a stun).

**Mage** — *Fireball* (explodes, burns), *Frost Nova* (self-centered chill + freeze-burst),
*Flame Wave* (cone of fire), *Meteor* (targeted, huge AoE after delay, burning ground).

**Wizard** — *Blink* (offensive teleport, leaves damaging rift), *Arcane Orbs* (3 orbiting
orbs that fire at enemies), *Time Warp* (field that slows enemies 60%), *Arcane Beam*
(piercing lance across the screen).

**Rogue** — *Shadowstep* (teleport behind target + guaranteed crit), *Fan of Knives*
(radial poison knives), *Smoke Veil* (stealth, drop aggro, next hit crits), *Eviscerate*
(executes low-HP targets, bonus vs poisoned).

### Progression identity
- **Stat points:** +3 per level into STR / AGI / INT / VIT.
- **Talent tree:** one per class, 3 branches × 5 tiers (15 talents), 1 point per level.
  Branches: Warrior (Bulwark / Berserker / Warlord), Mage (Inferno / Glacier / Cataclysm),
  Wizard (Manipulation / Aether / Singularity), Rogue (Venom / Shadow / Precision).
  Talents are passives and skill modifiers (e.g. "Whirlwind radius +35%", "Fireball
  leaves burning ground", "Shadowstep resets on kill").

## 4. Combat System

- **Real-time**, 60 FPS simulation; touch: floating left joystick, right-side action
  cluster (attack, 4 skills with radial cooldowns, dodge).
- **Damage pipeline:** `attack → DamagePacket {amount, school, crit, knockback, status, source}`
  → defender applies armor (physical: `100/(100+armor)`), elemental resists, immunities
  → floating damage number (pooled; crits larger, colored by school) → hit flash shader,
  hit-stop (40 ms), knockback impulse, on-hit statuses → death → loot table roll + XP orbs.
- **Damage schools:** physical, fire, ice, arcane, poison, shadow, holy(=pure, used by pets/heals).
- **Critical hits:** chance = 5% + AGI·0.4% + gear; damage ×(1.5 + bonuses). Big number pop + sound.
- **Dodge roll:** 0.38 s, i-frames frames 2–9, ghost-trail afterimages, 1.1 s cooldown, costs stamina-free (cooldown gated).
- **Status effects:** Burn (DoT), Chill (-40% speed, stacking to Freeze), Poison (stacking DoT),
  Stun, Weaken (+20% damage taken), Haste/Might/Stoneskin (buffs). Icons over HUD bars; tinted actors.
- **Knockback** scaled by skill and resisted by mass (bosses ~immune).
- **Projectiles**: pooled, school-tinted trails, pierce/bounce/homing flags, wall collision.
- **Melee**: animated arc hitboxes swept over 3 physics frames, multi-hit protection.

## 5. Leveling, Items, Economy

- **XP curve:** `xp_to_next(L) = round(28 · L^1.55) + 40`; level cap 30. XP from kills
  (scaled by level delta), quests, secrets.
- **Equipment slots:** weapon, armor, helm, boots, ring, amulet.
- **Rarity:** Common (white) → Uncommon (green) → Rare (blue) → Epic (purple) → Legendary (orange).
  Rarity adds 0–4 affixes (e.g. +crit, +burn damage, +move speed, life on kill) and a stat multiplier.
- **Item level** tracks source (zone tier / dungeon tier); stats roll from item level.
- **Consumables:** HP/MP potions (cooldown-gated), buff foods. **Materials:** quest drops (pelts, ears, dust).
- **Economy:** gold from loot/vendoring; blacksmith (weapons/armor), alchemist (potions/food),
  pet keeper (eggs, evolution), outpost traders (biome-tier stock). Buyback supported.

## 6. Pet System

- Hatch **eggs** (drops, vendor, quests) into one of 4 species; one active pet follows you.
- Pets **fight** (own stats, AI target selection), **level independently** (gain 50% of
  player XP share, own curve, cap 30), and **evolve at level 10** into a stronger form
  with an upgraded ability and new sprite.

| Pet | Ability | Evolved form | Evolved ability |
|---|---|---|---|
| Ember Imp | Firebolt every 2.5 s | Infernal Imp | Fireball (small AoE + burn) |
| Moss Sprite | Heals owner 3% HP / 4 s | Grove Guardian | Heal + regen aura + cleanses poison |
| Frost Owl | Chilling bolt | Blizzard Owl | Bolt + periodic frost nova |
| Shadow Cat | Pounce (high crit) | Phantom Panther | Pounce executes low-HP enemies |

Pet management screen: active pet, stable, stats, XP bars, evolve ceremony, release.

## 7. Monsters

| Monster | Role / AI | Strengths | Weaknesses | Signature loot |
|---|---|---|---|---|
| Goblin | Pack skirmisher: flanks, hit-and-run retreat | Fast, attacks in groups | Low HP | gold, goblin ear, daggers |
| Wolf | Circles target, telegraphs lunge | Very fast, pack howl buff | Low armor, predictable lunge | pelt, fang |
| Slime | Slow hopper; **splits into 2 slimelings on death** | Immune poison, knockback-resistant | Fire (+50%) | slime dust, potions |
| Skeleton | Relentless melee; **reassembles once** unless shattered by crit | Immune poison/shadow | Arcane (+50%), crits prevent revive | bone, old weapons |
| Spider | Skitters, spits **webs** (slow), poison bite | Applies poison, fast bursts | Fire (+50%), low HP | web silk, venom gland |
| Orc | Heavy bruiser: charge + ground slam AoE | High HP/armor, knockback immune | Slow, magic (+25% from all schools) | heavy armor, war axes |
| Shade | Phasing ghost: teleports, drains HP | **Immune to physical**, periodically phases out | Magic only — arcane/fire (+50%); flees War Cry | shadow essence, rings |
| Necromancer | Caster: raises up to 3 skeletons, shadow bolts, retreats | Summons, ranged | Fragile once summons die (they die with him) | tomes, amulets, sigil fragments |

**Elites/minibosses:** affix-bearing variants (Fierce / Frostbound / Vampiric / Colossal) with
auras and bonus loot. **Bosses:** Goblin Warchief, Slime Mother, Bone Colossus, Orc Warlord,
Broodmother, Shade Lord, **Vhorlak the Archnecromancer** (final; 3 phases: bolts → summon
storm → desperation nova). All bosses have unique sprites, intro banners, HP bars, enrage timers (soft).

## 8. World

One seamless, deterministically generated overworld (320×320 tiles, fixed seed = designed layout):

| Biome | Position | Tier | Town/Outpost | Dungeon (boss) |
|---|---|---|---|---|
| Forest | Center | 1 | **Brighthaven** (main town) | Verdant Hollow (Goblin Warchief) → **Sigil of Dawn** |
| Swamp | SE | 2 | Mirefen Outpost | Sunken Fane (Slime Mother) |
| Desert | S | 3 | Dunerest Outpost | Tomb of Ash (Bone Colossus) |
| Mountain | NW | 3 | High-Pass Camp | Kragmaw Hold (Orc Warlord) → **Sigil of Stone** |
| Snow | N | 4 | — | Frostgrave Depths (Shade Lord) |
| Ruins | W | 4 | — | Shattered Archive (Broodmother) → **Sigil of Stars** |
| Darklands | NE | 5 | — | **Citadel of Dusk** (Vhorlak, final) |

- **Brighthaven:** Elder Maren (main quests), Captain Bram (bounties), Blacksmith Tora,
  Alchemist Fizwick, Pet Keeper Lulu, Innkeeper Odo (rest = full heal + save), villagers with flavor lines.
- **Day/night:** 8-minute cycle; night tints the world, spawns extra wolves/shades, lights torches.
- **Secrets:** shimmer-marked hidden caches, hidden groves behind tree gaps, cracked dungeon
  walls (attack to open), treasure rooms; each grants chests/XP and one quest hunts them.
- **Roaming spawns** per biome tier; spawn density tuned per zone, capped globally.

## 9. Dungeons

- **Procedural:** seeded rooms-and-corridors (8–11 rooms/floor), 2–3 floors by tier.
- Special rooms: entrance, stairs, **treasure room** (locked by miniboss key), **secret room**
  (cracked wall), **miniboss arena** (mid floor), **boss arena** (final floor, gate seals).
- **Scaling:** monster level = dungeon tier base + floor index, nudged toward player level
  (±1) so revisits stay relevant; elite chance and pack size grow per floor.
- **Rewards:** boss chest (guaranteed Rare+, weighted Epic/Legendary by tier), sigils in
  story dungeons, gold piles, breakables.

## 10. Quests (14)

**Main chain:** The Dimming → Sigil of Dawn (Verdant Hollow) → Sigil of Stone (Kragmaw
Hold) → Sigil of Stars (Shattered Archive) → Citadel of Dusk (kill Vhorlak).
**Side:** wolf pelts ×6, goblin ears ×8, Fizwick's swamp reagents, the lost locket
(swamp chest), light the High-Pass braziers ×3, clear the spider nests ×4, egg delivery
(pet tutorial), the shade of the archive, secret-cache hunt ×3, Odo's pantry (food intro).
Quest log tracks objectives live; markers on minimap/world map; rewards: XP, gold, gear, eggs.

## 11. UI / UX (touch-first)

- **HUD:** portrait + HP/MP + buffs (top-left), minimap + clock (top-right), quest tracker
  (under minimap), XP bar (bottom edge), gold, floating joystick (left half), action cluster
  (right: basic attack large, 4 skills arc, dodge), pet status chip, potion quick-slots, pause button.
- **Pause hub tabs:** Inventory (grid, sort, use/equip/sell), Character (paper-doll,
  derived stats, stat-point spend), Talents (3-branch tree), Quests, Pets, Map, Settings.
- **Vendor & dialogue** panels; item popups with compare; toasts for loot/quest/level;
  boss bars; damage numbers; tutorial toasts on first actions.
- All hit targets ≥ 64 px physical; UI scales from a 1280×800 canvas.

## 12. Audio

- **Music (synthesized):** title, town, forest, swamp/ruins (eerie), desert, mountain/snow,
  darklands, dungeon, boss, victory jingle, game-over sting. Crossfaded by area/state; combat layer ducks ambience.
- **Ambience:** birds (day, forest), crickets (night), wind (mountain/snow), cave drips (dungeon), swamp croaks.
- **SFX (~40):** per-school casts/impacts, melee swings, crits, dodge, footsteps (grass/stone),
  monster deaths, boss roars, UI clicks, coins, chests, level-up fanfare, egg hatch, evolution, quest complete, secret found.

## 13. Performance Targets (Tab S9+)

60 FPS sustained (120 Hz capable device; we cap at 60 for thermals).
Budgets: ≤ 24 active monsters, ≤ 48 live projectiles (pooled), ≤ 8 PointLight2D visible,
CPUParticles2D ≤ 32 particles/emitter, draw calls minimized via atlas sheets, zero
per-frame allocations in hot paths, AI LOD (off-screen enemies tick at 5 Hz, far ones sleep),
AStarGrid2D pathfinding with repath throttling, GL Compatibility renderer, nearest filtering,
no light-occluder shadows (blob shadows instead).
