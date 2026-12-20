# STATE

**Milestone:** Pivot (2026-12-20). Growth follows Ruairi's progression brief; gameplay pivots toward Caves
of Qud and Cataclysm with an Earth hub. The view (top-down tiles, side view or isometric) is waiting on Ruairi.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 103 tests, 0 failures.

## What exists
- M1-M4 (PRs 1-4): side-view Darkest Dungeon-style combat, district, depot, creator, bloodlines, skills by use.
- Progression rules, view-independent (`rules/progression/`, `rules/hero/hero.gd`, `content/classes/`):
  five attributes with creation points, level points and undo; origins give Aspects that open two
  archetypes each (Wildcaller, Breaker, Artificer); the My Path journal with once-only keys and phases;
  classes earned by deeds at the level 5 gate (Rootbinder, Hidebound, Stormcaller, Chain Guard,
  Lampwright) with pure checks, progress and reasons; XP held at the gate; class growth from level 6;
  forms rebuild the body without free healing; the brief's energy formulas.
- Skill Selections at levels 3 and 6 are retired. Campaign still gives XP from evidence and victories.

## Not wired yet (waits for the view)
- Combat does not read attributes, energy or the new actions. A side-view version of those actions is
  shelved outside the repo, in case Ruairi keeps the side view.
- Sites worth 100 XP, the class gate screen, the My Path screen, the creator's archetype and points.

## Gates
- [x] Growth arithmetic through 12 (68 points before specialisation; 74 with it in P4)
- [x] Same origin, different deeds: Hidebound for the protector, Stormcaller for the caster
- [x] No deeds: the baseline class is still offered
- [x] Energy bottleneck: 6, 6 and 9 as in the brief
- [ ] Ruairi chooses the view; plan rewritten for Qud/Cataclysm play and the Earth hub

## Next action
Ruairi picks the view on the decision card. Then rewrite milestones.md for Qud/Cataclysm play (grid
movement, line of sight, crafting, mutations, the hub) and build the first playable step in that view.
