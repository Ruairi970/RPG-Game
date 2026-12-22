# Scope Health Report: Q6 Bones 4, kits, sneaking and materials (2026-12-22)

Made with the vendored `/scope-guardian-scope-report` command, run inline. The inputs are the plan
(docs/plans/q6-bones-4.md), Ruairi's calls of 2026-12-20 17:29 and 17:39, the parity ledger
(docs/design/qud-parity.md) and the commits on branch claude/q6-bones-4. No time budget was set.

## Executive summary
**Scope drift:** about +25% by count, small by size | **Health score:** 8/10 | **Risk level:** Low

All twelve planned tasks were built. One planned item, the Wildcaller's snare, was cut because no
rule for traps exists yet. The additions make the new systems reachable in play or came from the
whole-branch review. The gate runs are automated tests, not playtests: Ruairi has not played Q6.
264 automated tests pass.

## Pillars checked
1. Who you become is earned. Setting fire, discharging a bolt, breaking a wall, crafting, taking
   apart and modding are recorded deeds, and the log names each one. Recipes come from a calling or a
   person who shows you (the rite), never from nowhere.
2. One survivor, real stakes. Carry weight, darkness, burning and hunters who follow you across a
   zone edge all press on the one survivor.
3. Fights are puzzles with teeth. The seal bull can be passed three ways with no rule naming it:
   fire, lightning through the tide pools, or sneaking with a lure. Bolts show every tile and target
   before you commit; a wall shows how many blows it takes. No rolls.
4. The hub is a decision. Not yet (Q7).
5. Deep but readable. Hover explains burning, coats (wet, oily, bloody), walls, light and the bolt's
   path. The pack panel names what each thing is made of and what you can make.
6. A recognisable world, rewritten. Rathlin's tide pools under the East Lighthouse carry the bolt;
   combustion barely works (lamp oil burns, nothing explodes), and magic (the storm glass) does
   what technology no longer can.

## Feature count
| Metric | Count |
| --- | --- |
| Planned (tasks 1-12) | 12 |
| Built as planned | 12 (the snare inside Task 4 cut) |
| Added since planning | 7 |
| Cut | 1 |

## Added since planning
| Addition | Why | Pillar | Verdict |
| --- | --- | --- | --- |
| A drop action in the pack panel | Overburdened needs a way out other than throwing | 2 | Keep |
| A pick in Siobhán's Boathouse chest | No digger existed to test walls in play | 1, 3 | Keep |
| Tide pools and a hidden storm glass at the East Lighthouse | The lightning way past the bull needed water and a source | 3, 6 | Keep |
| Burning creatures marked orange on the map | The fire capture could not show who was burning | 5 | Keep |
| Older saves gain what Q6 placed (Zones.upgrade, "since" on zone tables) | Review: a Q5 save had no chests, glass or tide pools | 2 | Keep |
| Loose things of one kind share a pack line; a chest beside you comes first | Review: twelve arrows pushed the chest off screen | 5 | Keep |
| Water poured on burning oil puts it out | Review: the plan promised it | 3 | Keep |

## Cut
| Item | Why | Where it went |
| --- | --- | --- |
| The Wildcaller's snare | No trap rule exists; CLAUDE.md forbids placeholders | qud-parity.md: "Traps and snares, Not yet" |

## Qud calls Ruairi may overrule
- A blow that cannot dent a wall is refused with its reason and costs no turn (Qud lets you flail).
- Lightning is a softener: one bolt leaves the seal bull on 2 of 6, and an arrow finishes it.
- Bolts spread four ways through connected water, not diagonally.
- Values to tune in play: torch heat 400, lamp oil flame point 250, bolt 5 to the target and 4 along
  the water, stone wall AV 6 and 30 hp, field wall AV 2 and 8 hp.

## Debt carried forward
- Two small tables still live in scripts: the liquid kinds (rules/world/liquids.gd) and the wall
  stats (rules/world/walls.gd). PR 8's rule puts tables in content/; move them when a second liquid
  or wall type needs content.
- Creatures do not avoid fire when they path, so NPCs can walk into a burning pool.
- By day the view still shows every creature; only at dusk and night does it hide what you cannot see.
- Deferred minors from the review: theft ignores darkness and sneaking; night shading costs about
  39 ms a frame; a torch in a chest still lights; crossing onto a pool doesn't coat; severing one leg
  drops the boots.
- Two origins (Electrician, Paramedic) lost their side-view gear when the kits moved to archetypes.

## Evidence
- Automated: 264 of 264 tests (scripts/test.sh), including test/rules/q6_gate_test.gd (the three
  ways past the bull and the opening run) and test/rules/q6_review_test.gd (the review fixes).
- Direct observation of captures: docs/evidence/q6 (fire, bolt preview, pack panel, wall hover, night).
- Human feedback: none yet. Agents cannot judge fun; Ruairi should play the three ways past the bull.

## Agent consults
1 of 4 (the whole-branch review).
