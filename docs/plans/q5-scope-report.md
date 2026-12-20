# Scope Health Report: Q5 Bones 3, closing the Qud gaps (2026-12-20)

Made with the vendored `/scope-guardian-scope-report` command, run inline. The inputs are the plan
(docs/plans/q5-bones-3.md), Ruairi's scope calls of 11:23 and 11:27, the parity ledger
(docs/design/qud-parity.md) and the commits on branch claude/project-thread-ifz6jk after Q4. No time
budget was set.

## Executive summary
**Scope drift:** about +35% by count, small by size | **Health score:** 8/10 | **Risk level:** Low

All ten planned tasks were built and nothing was cut. The additions were needed to make Q5's
features reachable in play (there was no sling anywhere, so missiles were dead code) or were bugs the
gate run and the captures found. None opens a new system. The gate run is an automated test, not a
playtest: Ruairi has not played Q5. 195 automated tests pass.

## Pillars checked
1. Who you become is earned. Finds, shots, crits, severed limbs and bought secrets are recorded deeds
   and the log names each one. Skills grow by use or from a trainer (the rite), as Ruairi chose.
2. One survivor, real stakes. Severed limbs stay lost; a creature you hurt now hunts you.
3. Fights are puzzles with teeth. Crits come from position (unaware, flanked), not rolls. Aiming a
   sling shows the exact part and damage before you commit, and aiming costs nothing.
4. The hub is a decision. Not yet (Q7).
5. Deep but readable. Every price, travel time, crit and refusal gives its reason in plain words;
   hover lists bleeding, dazed, cleaved and lost limbs.
6. A recognisable world, rewritten. Terrain costs follow the real ground: Ballycastle's roads, Church
   Bay's fields, Brockley's moor, the East Lighthouse cliffs.

## Feature count
| Metric | Count |
| --- | --- |
| Planned (tasks 1-10) | 10 |
| Built as planned | 10 |
| Added since planning | 6 |
| Cut | 0 |

## Added since planning
| Addition | Why | Pillar | Verdict |
| --- | --- | --- | --- |
| A sling and two stones in the starting kit | Nothing in the world carried a missile weapon | 1, 3 | Keep; tune in play |
| Seal bull sight 2 | Its text says it hunts by sound; gives an unaware ranged crit target | 3 | Keep; tune in play |
| A creature you hurt hunts you | Captures showed a struck creature carrying on as if nothing happened | 2, 3 | Keep, bug fix |
| A loaded round crosses zones with you | The gate run lost it at the zone edge | - | Keep, bug fix |
| Missile crits record a deed | The gate run found none | 1 | Keep, bug fix |
| Log lines for finds, shots, crits, severing and secrets | The log was silent on all five | 5 | Keep |

## Deliberately left out (as Ruairi decided at 11:23)
Materials and crafting, equipment slots and armour, hostiles following you between zones: Q6, with
hooks in place (body slots, worn items, reserved events, a turn tick, a crossing list). Hub building
Q7, LitRPG classes on the grid Q8, the HD-2D look Q9.

## Open questions for Ruairi (Qud features)
- Sneaking and perception. Today every hostile notices you as soon as you are in its sight, so
  "unaware" crits only land on short-sighted or busy creatures. Qud has a stealth skill. Not yet.
- Getting lost on the world map. Qud has it; we don't. Not yet.

## Debts carried forward
- Q4 saves load, but the old world misses Q5 content (no restocking merchant, no hidden cache or
  hatch in zones already built, no sling). No migration was written.
- Islanders fleeing a beast carry two identical flee goals (harmless).
- Islanders never flank beasts, so "flanked" needs a follower or a hostile creature.
- Creation option descriptions still use the retired side-view words (ranks, expeditions, Resonance).
- All Q4 debts stand (talk state not saved, half-swapped two-file save, and the rest).

## Review (verify-implementation, 1 of 4 agent consults for Q5)
Verdict: ship after fixes. Three findings were fixed test-first, each test seen failing first:
- Aiming in fire mode spent a Wildcaller's mark or an Artificer's scrap, so the shown damage was never dealt.
- Hover didn't show bleeding, daze, cleaved armour or lost limbs.
- Shots out of range or without a clear line used the throw's words.
Deferred minor: a creature with no hand can still take up a carried weapon.
