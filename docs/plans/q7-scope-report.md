# Scope Health Report: Q7 The hub (2026-12-23)

Made with the vendored `/scope-guardian-scope-report` command, run inline. The inputs are the plan
(docs/plans/q7-hub.md), Ruairi's go-ahead ("Continue", 2026-12-23 21:45), the parity ledger
(docs/design/qud-parity.md, section "The hub") and the commits on branch claude/q7-hub.

## Executive summary
**Scope drift:** small | **Health score:** 8/10 | **Risk level:** Low to medium

All seven planned tasks were built. Cultivation at the heart was moved to Q8 when planning, and
tiers, the lookout and the jetty went to Not yet. The additions came from captures and the
whole-branch review. The gate is an automated test, not a playtest: Ruairi has not played Q7.
318 automated tests pass.

## Pillars checked
1. Who you become is earned. Building, taking down, sleeping, moving in and each dawn's work are
   recorded deeds. Materials are what you carried or salvaged.
2. One survivor, real stakes. Wounds now heal only in a bed at the hub, so the trip home matters.
3. Fights are puzzles with teeth. Unchanged; sleep is refused with anything hostile in sight.
4. The hub is a decision. The gate (test/rules/q7_gate_test.gd) builds two layouts at Brockley: with
   an infirmary near the shelter and a worked workbench beside a stockpile, the next morning starts
   fully healed with a torch made; with the workbench too far from the bed, the survivor is still
   hurt and nothing was made.
5. Deep but readable. The build panel lists every cost, rule and unlock; pointing at a tile in build
   mode says whether each rule is met before you pay; a building's hover says its beds, its worker,
   what it makes and why the last dawn made nothing.
6. A recognisable world, rewritten. Brockley's stone-axe heart is the hub; salvage is driftwood, a
   fence and a currach on Rathlin's shores.

## Feature count
| Metric | Count |
| --- | --- |
| Planned (tasks 1-7) | 7 |
| Built as planned | 7 |
| Added since planning | 9 |
| Cut | 0 (cultivation, tiers, lookout, jetty were cut when planning) |

## Added since planning
| Addition | Why | Pillar | Verdict |
| --- | --- | --- | --- |
| Staging actions for captures (key:build, pick, remove) | The captures needed the build panel | 5 | Keep (dev flags only) |
| "You build an infirmary" article and shorter shelter text | Seen in the captures | 5 | Keep |
| Take apart salvage from the pack (I) | Review: the island's salvage could not be reached from the screen | 4 | Keep |
| Islanders keep their own day while living at the hub | Review: moving in wiped it for good | 4 | Keep |
| A frozen hub's clock starts where you left it | Review: a hub you left did no dawn work | 4 | Keep |
| A fallen mast, a second driftwood, a tumbled byre and a rusted gate | Play-through: the island's salvage could not pay for the hub | 4 | Keep |
| Residents can move out or follow you again from talk | Play-through: the only way out was taking the shelter down | 4 | Keep |
| A stockpile's hover lists what it holds; take-down says what came back | Play-through | 5 | Keep |
| The build panel says where materials come from | Play-through | 5 | Keep |

## Rework after Ruairi's overrule (2026-12-24)
Ruairi overruled the calls below at 00:19 ("Overrule all of your calls...") and chose "Tinker
anywhere, like Qud" on the stations card at 00:23. Done on the same branch (docs/plans/q7-rework.md):
Qud's regeneration outside battle (healing.gd), sleep anywhere with Ctrl+Space (rest.gd), buildings to
scale with timber walls, doorways and furniture, turnable (buildings.gd, building_piece.gd), no
crafting stations, the forge's worker makes arrows, and more salvage to pay for the bigger buildings.
351 tests pass after both play-throughs' fixes and the crippling pace. The calls he overruled were: wounds heal only in a hub bed from 18:00; some recipes
need a station; one-tile buildings.

## Qud calls Ruairi may overrule (after the rework)
- Qud has no base building; the hub is an addition (Different on purpose).
- A crippled part comes back with a scar after about a day (Ruairi chose the pace on 2026-12-24), unless an infirmary's worker mends it at dawn.
- The infirmary doubles regeneration within 2 tiles; NPCs regenerate at the base rate.
- Sleep fast-forwards when nothing in the zone is hostile, a turn at a time otherwise.
- Followers can live and work at the hub; Qud's followers only travel and fight.
- Values to tune in play: glow 4, infirmary reach 2, work reach 6, build 20 to 60 turns, timber walls
  AV 3 and 12 HP, half the materials back on taking down.

## Debt carried forward
- Deferred minors from the review: the heart and a person on a tile share one refusal; no test of a
  stack split between pack and stockpile; no Q6 save fixture (the Q5 fixture still loads); salvage
  added to an old save is skipped if something stands on its tile; a job with no materials and no
  stockpile would fail; residents' tiles are chosen once at move-in.
- From the play-through, not fixed: the trade list can run off screen (Q5); Cathal still warns of a dead ram (Q4); a resident who moves out uses his home zone's tiles in the hub zone until he goes home.
- zones.gd still holds the salvage table as a constant (the known tables-in-content debt).

## Evidence
- Automated: 351 of 351 tests after the rework and both play-throughs' fixes (318 before it) (scripts/test.sh), including test/rules/q7_gate_test.gd and
  test/rules/q7_review_test.gd.
- Direct observation of captures: docs/evidence/q7 (retaken after the rework: the build panel, a
  footprint that fits, one refused outside the glow, the built hub, sleeping healed in the infirmary). The captures use staged materials and remove the stone warden.
- Human feedback: none yet. Agents cannot judge fun; Ruairi should build a hub and sleep in it.

- Play-through of the rework in the real window (docs/evidence/q7/rework-playtest/README.md): 8
  findings, 7 fixed with tests. A worker's second pass reached East Light, the infirmary, the forge,
  crippling and waking: 15 findings, 11 fixed (or partly) with tests; one is a design question.

## Agent consults
1 of 4 (the whole-branch review), plus the worker play-through Ruairi asked for (docs/evidence/q7/playtest/README.md).
