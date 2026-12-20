# STATE

**Milestone:** Q3 Bones 1 (entities and one living zone), built 2026-12-20 from the approved plan
docs/plans/q3-bones-1.md (design: docs/superpowers/specs/2026-12-20-qud-bones-design.md, revision 4,
approved by Ruairi 03:14 with Qud's XP mix). Waiting for Ruairi to walk Church Bay.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 98 tests, 0 failures (after the review fixes).

## What exists
- **Entity core** (`rules/world/`): Entity bags of Parts that answer GameEvents in order (first veto
  stops them); PartRegistry; BlueprintDef Resources with inheritance in `content/blueprints/`
  (survivor, rail hound, seal bull, System ram, islander, rock, noisemaker, foghorn); JsonUtil so saves
  round-trip byte for byte.
- **Parts:** Render, Description, Physics, Speed, Anatomy (humanoid, quadruped, pinniped bodies),
  Armor (AV per part), MeleeWeapon, Inventory, Brain (faction, temperament, feelings, shown intent,
  level), CriticalCondition, SystemPowers (mark, hold, salvage), Schedule.
- **Zone** (`zone.gd`): grid, entities, world clock (1000 ticks a turn, 1440 turns a day), Qud's energy
  timeline (quickness, move speed, terrain, crippled legs); step, strike, throw anything light, pick up,
  wait and the powers; intents melee, ranged, move, flee and wait, all shown and exactly what happens
  (an attack planned since your last action is shown for a turn before it can land);
  penetration `clamp(1 + floor((PV - AV) / 3), 0, 3)`; noise lures sound hunters; death drops what was
  carried; sight radius 8.
- **Factions** (`factions.gd`): beasts hate the player and islanders; islanders are neutral until hurt.
- **Zones** (`zones.gd`): church_bay (32x20: cottages, harbour wall, the slip; Cathal mends nets at
  06:00, eats at the wall at 12:00, rests at home at 18:00, and flees home from beasts; the System ram
  grazes its field and comes down to the green above the harbour from 08:30 to 15:00), platform and
  east_light.
- **Saves:** `SaveStore.save_game/load_game` keep the hero and their zone (a "world" section);
  F5 and F9 in the view.
- **Experience:** creatures by level gap (`5 x max(0, their level - yours + 3)`), 25 for a first visit
  (saved), 100 a level, cap 12. Quests and secrets come in Bones 2.
- **Growth rules** (`rules/progression/`, `rules/hero/hero.gd`): attributes, aspects, archetypes, the
  My Path journal, classes at the level 5 gate, bloodlines, skills by use.
- **Isometric screen** (`scenes/iso_zone.tscn`, the main scene; `game/iso/iso_zone_view.gd`):
  `--zone=church_bay|platform|east_light`, clock in the status block, hover shows quickness, faction
  and attitude, activity, armour per part and the combat line for your aimed blow; in a throw mode,
  where the item lands and what it hits; a second click is needed to strike someone not hostile. Evidence:
  docs/evidence/q3/ (automated captures only).

## Removed in Bones 1
- TacticsFight, TacticsActor and Sites (Q1). Their tests were ported to the zone tests first; the grid
  tests moved to test/rules/tile_grid_test.gd.

## Gates
- [x] Every Q1 test ported and passing on the new core
- [x] Save and load match byte for byte (zone_test, zone_powers_test, church_bay_test)
- [x] The same 40 actions replay identically in Church Bay
- [x] Every tile, person and refusal explains itself (iso_view_test)
- [ ] Ruairi walks Church Bay: an islander follows their day, a beast comes, the islander flees, you
      throw a rock, every number shows on hover

## Next action
Ruairi walks Church Bay and confirms the currency name (the Path of Dragons one). The place of power is Brockley. Then,
with his go-ahead, plan Q4 Bones 2 (many zones, factions and talk).
