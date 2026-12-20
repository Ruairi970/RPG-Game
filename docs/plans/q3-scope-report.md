# Scope Health Report: Q3 Bones 1 (2026-12-20)

Made with the vendored `/scope-guardian-scope-report` command, run inline. The inputs are the plan
(docs/plans/q3-bones-1.md), the spec (docs/superpowers/specs/2026-12-20-qud-bones-design.md, section 6)
and the commits on branch claude/project-thread-ifz6jk. No time budget was set, so there is no
time-elapsed metric.

## Executive summary
**Scope drift:** about +45% by count, but small by size | **Health score:** 8/10 | **Risk level:** Low

All ten planned features were built and nothing was cut. Eleven additions came in. Each one was needed
to meet the spec's playable test or pillar 3, or was a small fix to the view. None of them opens a new
system. One gap is stated plainly below: creatures choose their next action with a fixed priority list,
not the "goal stack" the spec names.

## Pillars checked
1. Who you become is earned. XP comes only from kills by level gap and first visits, both recorded.
2. One survivor, real stakes. Critical condition happens once, then death; the hero's body is saved with the zone.
3. Fights are puzzles with teeth. Fixed penetration, no rolls, and every attack shown for a turn before
   it lands.
4. The hub is a decision. Not in this milestone (Q6).
5. Deep but readable. Hover shows quickness, attitude, per-part armour, the blow's result and where a
   throw lands.
6. A recognisable world, rewritten. Church Bay on Rathlin, with invented people.

## Feature count
| Metric | Count |
| --- | --- |
| Originally planned (tasks 1-10) | 10 |
| Built as planned | 10 |
| Added since planning | 11 |
| Cut | 0 |

## Added since planning, each against the pillars
| Addition | Why | Pillar | Verdict |
| --- | --- | --- | --- |
| Sight radius 8 | Without it the ram saw the whole bay at once | 3 | Keep |
| `fears` on Brain (islanders fear beasts) | An islander who was hit stopped fleeing and fought the ram | 6, 3 | Keep |
| Attacks wait one shown turn ("ready") | Unseen hits broke "shown is what happens" | 3 | Keep, core |
| Second click to strike someone friendly | A newcomer clicking Cathal hit him | 5 | Keep |
| Throw preview (landing tile, hit, damage) | "Every number on hover" for throws | 5 | Keep |
| Save and load in play (F5/F9, "world" section) | The playable test includes save and load | 2 | Keep; additive, same save version |
| The ram's daily round | "A beast comes" needed staging before this | 6 | Keep |
| Click to pick up | The plan named no input for pick_up | 5 | Keep |
| Camera follows the hero on big zones | Sprites were about 25 px across the whole bay | 5 | Keep |
| Hero kit (2 rocks, a noisemaker) | The same as Q1, so throwing is possible | 3 | Keep |
| Dev actions (wait:N, hover_on, place) | Repeatable captures | (tooling) | Keep, dev only |

## Gaps and risks
- **Goal stack.** The spec says "a small goal stack". Creatures currently re-plan from a fixed priority
  list each turn: noise, then feared faction, then fight, then flee, then schedule, then wait. That
  matches the behaviour, but not the structure. Q4 (talk, following, use item) will need a real stack.
- **Save split.** The world section sits inside the hero file. CLAUDE.md calls for separate files for
  hero, lineage, settlement, world and settings. Split them when Q4 adds more zones.
- **Deferred minors** are in the local ledger. They are listed in the PR and the thread report.
- **Not judged.** Fun and readability. Ruairi has not walked Church Bay yet.

## Recommendations
1. Ruairi walks Church Bay before Q4 starts, and that walk is the gate.
2. In Q4, replace the priority list with a goal stack, and split the save files.
3. Keep the four-consult cap: three are used in Q3 (builder check, Qud deep dive, verify-implementation).
