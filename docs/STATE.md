# STATE

**Milestone:** Q3, design revision 4 ("Qud bones", docs/superpowers/specs/2026-12-20-qud-bones-design.md)
waiting for Ruairi's approval and his choice of XP sources. Revision 3 (island-hub-design.md) holds the
setting and the later hub. It covers Rathlin, one seamless Qud and
Cataclysm-style world, NPCs who live lives and can die, and a System-made medieval fantasy tone. Q2
is built, but Ruairi has not played it yet.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 50 tests, 0 failures. This is after
the side-view build was removed.

## What exists
- **Grid rules** (`rules/tactics/`):
  - TileGrid: walls, low walls, water and rubble; symmetric line of sight; deterministic paths with no
    corner cutting.
  - TacticsFight: a speed timeline. Every enemy shows its next action. Melee lands only if the target
    is still adjacent, ranged attacks hit locked tiles, and noise lures sound hunters. Strike, throw,
    step and wait. Mark, Hold and Salvage cost energy. Critical condition, and crippled legs slow steps.
  - Two hand-built sites: "platform" (rail hounds) and "east_light" (Rathlin's East Lighthouse yard, a
    seal bull and a foghorn).
  - Tests: test/rules/tactics_test.gd.
- **Body rules** (`rules/body/`) and the **deed log** (`rules/progression/deed_log.gd`).
- **Growth rules** (`rules/progression/`, `rules/hero/hero.gd`, `content/classes/`):
  - attributes, aspects and archetypes;
  - the My Path journal;
  - classes earned at the level 5 gate;
  - creator content, bloodlines and skills by use.
  - Tests: progression_test.gd, creation_test.gd and save_test.gd.
- **Isometric screen** (`scenes/iso_fight.tscn`, the main scene; `game/iso/`):
  - block tiles, cutaway, placeholder pixel billboards, lights, glow, depth of field and SSAO setup;
  - click and key controls;
  - intents drawn on tiles, and hover help for everything.
  - Evidence: docs/evidence/q2/.

## Removed 2026-12-20 (Ruairi: drop the bell garden and the Darkest Dungeon leftovers)
- The side-view build: rules/combat (except the body rules), expedition, settlement, growth offers and
  evidence, scenarios, evolutions, structures, game/campaign, the graybox, scenes/main.tscn, and their
  tests and docs.
- The bell garden became the East Lighthouse, and Death's Door became critical condition.
- Origin and bloodline verbs have no grid version yet; they come in the depth milestone.

## Gates
- [x] A hand-built site plays end to end headless (platform, east_light)
- [x] The same trace replays identically
- [x] Every tile explains itself on hover (tested)
- [ ] Ruairi plays a fight and says whether it reads clearly
- [ ] Ruairi approves the Q3 design (revision 4, Qud bones) and picks XP sources

## Next action
Once Ruairi approves: write the Q3 plan with superpowers:writing-plans in docs/plans/, then build it
test-first. Bones 1 first: the entity, part, blueprint and event core, porting every Q1 test before adding anything.
