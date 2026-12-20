# Scope Health Report: Q4 Bones 2 (2026-12-20)

Made with the vendored `/scope-guardian-scope-report` command, run inline. The inputs are the plan
(docs/plans/q4-bones-2.md), its approved milestone row (docs/design/milestones.md, Q4) and the commits
on branch claude/project-thread-ifz6jk since PR 6 merged. No time budget was set.

## Executive summary
**Scope drift:** about +40% by count, small by size | **Health score:** 8/10 | **Risk level:** Low

All ten planned tasks were built and nothing was cut. The additions below were each needed to make
the gate run work or to keep pillar 3 and 5 promises. None opens a new system. The gate run is an
automated test, not a playtest: Ruairi has not played Q4.

## Pillars checked
1. Who you become is earned. Quests pay once by any route; secrets pay 25 once; first visits 25; the
   introduction pays 100 when the heart is claimed. Every one is a recorded deed.
2. One survivor, real stakes. The dead stay dead across zones and saves, and people speak of them.
3. Fights are puzzles with teeth. Followers and traders use the same shown-intent rules; a wielded
   spear changes the shown blow.
4. The hub is a decision. Not yet (Q6); claiming Brockley is the seed.
5. Deep but readable. Hover lists why someone feels as they do; every price says why; every refusal
   has plain words (tested); every greyed-out choice gives its reason.
6. A recognisable world, rewritten. Ballycastle harbour and seafront, the Sound, Church Bay, Brockley
   and the East Lighthouse, with four invented people.

## Feature count
| Metric | Count |
| --- | --- |
| Planned (tasks 1-10) | 10 |
| Built as planned | 10 |
| Added since planning | 4 |
| Cut | 0 |

## Added since planning
| Addition | Why | Pillar | Verdict |
| --- | --- | --- | --- |
| Stone warden sight 4 | Arriving at Brockley started a fight at once | 5 (gentle first hour) | Keep; tune in play |
| Non-solid things share tiles (`place_near`) | A boat could block the hero's arrival tile | - | Keep, bug fix |
| Journal floats decode on load | The new save round-trip test exposed a Q3 bug | 2 | Keep, bug fix |
| Narration lines in the talk panel aren't quoted | "Siobhán: \"Siobhán shows you...\"" read oddly | 5 | Keep |

## Deliberately left out (as planned)
Liquids, fire and lightning (Q5); building at Brockley (Q6); classes on the grid (Q7); art and sound
(Q8); getting lost on the map, the water ritual and trading secrets (Qud features not yet needed).

## Debts carried forward
- Talk state is not saved: a save mid-conversation reopens nothing.
- Thawed zones lose their layout markers; nothing reads them after build today.
- The `platform` zone stays as a test-only zone for the ported Q1 brawl test; it is not on the map.
- Hover still describes a creature on a tile you can't see (from Q3).

## Review (verify-implementation, 1 of 4 agent consults for Q4)
Verdict: ready with fixes. Four important findings were fixed test-first: giving coin corrupted
purses, talk and trade stayed open after the person walked away or turned hostile, the screen could
not find a Q3 save, and a follower you struck kept following you. Deferred minors:
- Followers left behind (more than 6 tiles away, or the boat is full) silently stop following.
- "Go home" only clears goals; no home zone is recorded.
- The seafront's closed east edge says "blocked" instead of "no way on".
- A Q3 save's old feelings still override and aren't listed in the reasons.
- Combat trusts the wielded weapon even if it is no longer carried.
- A two-file save can be half-swapped if the second rename fails.
- `Boat.moored_at` from the plan was never added (harmless).
