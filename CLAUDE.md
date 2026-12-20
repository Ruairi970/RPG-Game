# CLAUDE.md

## The game
An original turn-based expedition RPG in 2D side view. One customisable survivor on modern Earth, just
after the System integrated everyone and broke the world. The hero explores a district of rooms and
corridors, fights on a side-view line using that spot's props and hazards, decides when to retreat, and
comes home to a tram-depot settlement they build. The hero can die; the bloodline carries on.
Big powers arrive only at milestone levels, as in Path of Dragons; what the System offers there traces
to recorded deeds. The hero is no chosen saviour: everyone got the same System and the same potential.
Grit, determination and some luck make the difference.
Pitch: "Everyone is unique, and your actions shape what you become."
Creative director: Ruairi. Their latest message overrides anything here.
PIVOT IN PROGRESS (Ruairi, 2026-12-20): gameplay moves toward Caves of Qud and Cataclysm, made
approachable and better looking; the world stays Earth with a hub you grow, like Elijah's start in Path
of Dragons. The view is not chosen yet. Side-view and Darkest Dungeon text below is pending rewrite.

## References (take structure, never content)
- Darkest Dungeon: expedition loop, provisions and stacked inventory, light meter, curios, ranked
  side-view combat with speed order and rank-limited skills, Death's Door, ink-heavy art.
- Caves of Qud, Cataclysm: Dark Days Ahead: body parts, mutations and thresholds, point-buy traits,
  skills that grow by use, wounds on body parts.
- Ruairi's progression brief (closest; summarises Path of Dragons through Book 5). Path of Dragons, Primal Hunter, Chrysalis: levels from what you do, small gains per level,
  big upgrades (skills, evolutions) only at milestone levels; the System notices individual conduct.

## Pillars (ranked; cut from the bottom)
1. Who you become is earned. Every power traces to a deed or exposure the player remembers and enables
   a tactic that was impossible before. A bigger number is never a branch.
2. One survivor, real stakes. Death is possible. Pressure comes from wounds, supplies, Resonance and
   the survivors at home; the bloodline and settlement outlive the hero.
3. Fights are puzzles with teeth. Darkest Dungeon ranks and speed order, but deterministic: telegraphed
   enemy intent, positions, body parts and props matter more than stats. No hit rolls; no stun-locks.
4. Home is a decision. Settlement layout and power visibly change the next expedition.
5. A recognisable world, rewritten. Real modern places with new System rules, taught through play.

## Growth layers (keep them distinct; see docs/design/progression.md)
Ruairi pivoted growth to his progression brief on 2026-12-20. Origins give Aspects, Aspects open an
archetype with a start action. Five attributes (S, D, C, E, R) grow by allocation and later by class.
Levels come from resolved sites (100 XP each, cap 12). Classes are earned by recorded deeds at the
level 5 gate. Cultivation (Body, Mind, Soul, Core) changes how existing power works. Specialisation at
9 and evolution of an existing action at 12. Bloodlines, skills by use, traits and wounds stay as their
own layers. An upgrade that fits none of these is cut.

## Non-goals (until Ruairi says otherwise)
Deckbuilding, party rosters (one main character, Ruairi 2026-12-19), node-map ladders, procedural level layouts, top-down or isometric views,
real-time combat, hunger/thirst/temperature upkeep, multiplayer, monetisation, percentage-bonus
progression. Heir/succession UI is postponed: reserve data fields only.

## Where things are
- docs/STATE.md        current milestone, last verified checkpoint, next action (read every session; keep < 60 lines)
- docs/design/         combat.md, growth.md, milestones.md, plugins.md, milestone-kickoff-prompt.md
                       (later: loop.md, bloodlines.md, settlement.md, art-audio.md)
- Full pre-production pitch: Ruairi's "RPG pre-production direction" doc (ask Ruairi for access)
- docs/decisions.md    one line per decision: date, decision, reason, evidence path
- docs/research-log.md dependency and tool research: source, version, licence, risk, decision
- docs/evidence/       playtest notes, captures, test reports (never invented)

## Architecture rules
- Godot 4 (pinned version in docs/decisions.md), typed GDScript, 2D side view.
- rules/ is a scene-free core: line and slots, body parts, actions, intents, evidence, mutations,
  offers, saves. Presentation reads results and never changes rules or randomness.
- Content is Resources with stable string IDs, validated on load and in tests.
- Separate seeded RNG streams: encounters, loot, mutations, offers, cosmetics.
- Saves: versioned JSON split into hero, lineage, settlement, expedition, settings. Never overwrite a
  good save with a failed write.
- Add abstractions only for variation that already exists.

## Working rules
- Small runnable steps: plan, smallest playable change, test, evidence, update STATE.md.
- Stop and ask Ruairi before: changing a pillar or non-goal, changing engine or a pinned version, adding
  a dependency, breaking save compatibility, spending money, uploading project material anywhere, or
  starting the next milestone.
- Everything else reversible: decide, do it, log it in docs/decisions.md.
- Tests: headless GdUnit4 via `GODOT_BIN=... scripts/test.sh`. After a failure, re-run only the failing
  tests while fixing.
- Honesty: distinguish automated results, direct observation, hypothesis and human feedback. Never claim
  a playtest, listening session or screenshot that did not happen. Agents cannot judge fun; ask Ruairi.

## Specialist plugins (sponticelli/gamedev-claude-plugins)
They are advisors and document templates. They do not build or run the game. See docs/design/plugins.md
for the routing table. Defaults:
- Prefer a plugin command (runs in this session, cheap) over spawning a plugin agent (cold start, costly).
- Spawn a plugin agent only for an independent critique or a bounded specialist question. Give it file
  paths, the pillars and the exact question; ask for a verdict plus at most 5 recommendations.
- At most 4 agent consults per milestone unless Ruairi asks for more.
- If a plugin is not loaded in this session, say so once and apply its checklist inline.
