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

## Qud calls Ruairi may overrule
- Qud has no base building; the hub is an addition (Different on purpose).
- Wounds heal only by sleeping in a shelter at the hub, from 18:00; Qud heals over time anywhere.
  Sleep also ends bleeding and critical condition.
- Some recipes need a workbench or forge beside you; Qud tinkers anywhere.
- Followers can live and work at the hub; Qud's followers only travel and fight.
- Values to tune in play: glow 3, infirmary reach 2, work reach 6, sleep +2 a part, build 10 turns,
  half the materials back on taking down.

## Debt carried forward
- Deferred minors from the review: the heart and a person on a tile share one refusal; no test of a
  stack split between pack and stockpile; no Q6 save fixture (the Q5 fixture still loads); salvage
  added to an old save is skipped if something stands on its tile; a job with no materials and no
  stockpile would fail; residents' tiles are chosen once at move-in.
- Healing over time outside a bed is Not yet.
- From the play-through, not fixed: the trade list can run off screen (Q5); Cathal still warns of a dead ram (Q4); a resident who moves out uses his home zone's tiles in the hub zone until he goes home.
- zones.gd still holds the salvage table as a constant (the known tables-in-content debt).

## Evidence
- Automated: 318 of 318 tests (scripts/test.sh), including test/rules/q7_gate_test.gd and
  test/rules/q7_review_test.gd.
- Direct observation of captures: docs/evidence/q7 (build panel, a refused tile, the built hub, the
  morning after sleep). The captures use staged materials and remove the stone warden.
- Human feedback: none yet. Agents cannot judge fun; Ruairi should build a hub and sleep in it.

## Agent consults
1 of 4 (the whole-branch review), plus the worker play-through Ruairi asked for (docs/evidence/q7/playtest/README.md).
