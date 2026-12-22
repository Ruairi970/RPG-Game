# CLAUDE.md

## The game
An original turn-based survival RPG in isometric 2.5D. One customisable survivor on modern Earth, just
after the System integrated everyone and remade the world into something closer to a medieval fantasy
realm (Path of Dragons and LitRPG tone; not a zombie or Walking Dead apocalypse, not grimdark). Like
Elijah's start in Path of Dragons, the survivor finds a place of power on Rathlin Island, off Ballycastle
in County Antrim, claims it and grows it into a hub that others come to; the hub boosts cultivation and
is built up like a Loop Hero camp on a city-builder map. The bones are Caves of Qud and Cataclysm: one
seamless simulated world of linked zones where the hero, NPCs and creatures follow the same rules; NPCs
live their own lives, can be talked to, traded with and hurt, and can die. The hero can die; the
bloodline and the hub carry on. Big powers arrive only at milestone levels and trace to recorded deeds.
The hero is no chosen saviour: everyone got the same System and the same potential. Grit,
determination and some luck make the difference. All characters are invented.
Functionally the game should be very close to Caves of Qud, almost a mod overhaul (Ruairi
2026-12-20): copy Qud's systems unless a deliberate difference applies (no dice, shown intents,
hand-built zones, per-part wounds, LitRPG growth, gentle first hour, HD-2D look, failing technology).
Qud baseline rule (Ruairi 2026-12-20 11:19): the game starts out as a clone of Caves of Qud. It differs
only in its world, its isometric view, the added features and the goals stated here. Keep
docs/design/qud-parity.md current: every Qud system is In, Partly, Not yet or Different on purpose.
Tell Ruairi whenever you are deciding whether to add, drop or change a Qud feature.
The story is optional; no planned fights beyond the introduction; no railroading. Combustion,
electricity and explosions barely work since the System arrived; magic and classes carry people.
Islanders follow you only if you ask; party combat is not a focus. The art direction is NOT Qud's:
a less cartoony Octopath-like HD-2D look. See docs/superpowers/specs/2026-12-20-qud-bones-design.md
and docs/research/caves-of-qud-deep-dive.md.
Pitch: "Everyone is unique, and your actions shape what you become."
Creative director: Ruairi. Their latest message overrides anything here.

## References (take structure and feel, never content)
- Caves of Qud, Cataclysm: Dark Days Ahead (functionally the gold standard, Ruairi 2026-12-20): grid
  movement and line of sight, body parts and wounds, mutations and thresholds, point-buy traits, skills
  by use, salvage and crafting, item and terrain interactions. Not their ASCII look or steep start.
- Octopath Traveler's HD-2D feel, less cartoony: pixel-art sprites in a lit 3D isometric world, depth of
  field, warm light and bloom. Original art only.
- Ruairi's progression brief (summarises Path of Dragons through Book 5), Path of Dragons, Primal
  Hunter, Chrysalis: levels from what you do, classes earned by deeds, cultivation, a hub/grove that
  grows, big upgrades only at milestone levels.
- Loop Hero's camp and city builders (Ruairi 2026-12-20): base building from what you bring home,
  buildings that unlock new things, placement and people who work the buildings. Qud's world structure
  (zones you walk between, a world map), made more approachable.

## Pillars (ranked; cut from the bottom)
1. Who you become is earned. Every power traces to a deed or exposure the player remembers and enables
   a tactic that was impossible before. A bigger number is never a branch.
2. One survivor, real stakes. Death is possible. Pressure comes from wounds, supplies, Resonance and
   the people at the hub; the bloodline and the hub outlive the hero.
3. Fights are puzzles with teeth. Turn-based on a grid and deterministic: every enemy shows what it
   will do and where, and positions, line of sight, terrain, body parts and items matter more than stats.
   No hit rolls; no stun-locks.
4. The hub is a decision. What you build, where, and who you shelter visibly changes the next outing.
5. Deep but readable. Qud and Cataclysm depth, taught through play: every tile, status and option
   explains itself on hover, and the first hour asks for nothing a newcomer must look up.
6. A recognisable world, rewritten. Real modern places with new System rules.

## Growth layers (keep them distinct; see docs/design/progression.md)
Ruairi pivoted growth to his progression brief on 2026-12-20. Origins give Aspects, Aspects open an
archetype with a start action. Five attributes (S, D, C, E, R) grow by allocation and later by class.
Levels come from Qud's mix: creatures by level gap, quests, first visits and secrets (100 XP a level, cap 12). Classes are earned by recorded deeds at the
level 5 gate. Cultivation (Body, Mind, Soul, Core) changes how existing power works. Specialisation at
9 and evolution of an existing action at 12. Bloodlines, skills by use, traits and wounds stay as their
own layers. An upgrade that fits none of these is cut.

## Non-goals (until Ruairi says otherwise)
Deckbuilding, party combat as a focus (one main character; followers only when the player asks, Ruairi
2026-12-20), planned fights or a railroaded story beyond the introduction, node-map ladders, procedural level
layouts (hand-built sites for now), side or top-down views (isometric 2.5D, Ruairi 2026-12-20),
real-time combat, dice-roll hits, hunger/thirst/temperature upkeep (not now; a possible later addition, Ruairi 2026-12-20),
regular raids on the hub (a possible future goal, Ruairi 2026-12-20), getting lost on the world map
(out of scope, Ruairi 2026-12-20 17:29), multiplayer,
monetisation, percentage-bonus progression. Heir/succession UI is postponed: reserve data fields only.

## Where things are
- docs/STATE.md        current milestone, last verified checkpoint, next action (read every session; keep < 60 lines)
- docs/ARCHITECTURE.md how the code fits together and how to add a system (read before changing rules/ or game/)
- docs/design/         milestones.md, progression.md, tactics.md, hub.md, art-direction.md, bloodlines.md,
                       plugins.md, qud-parity.md (which Qud systems are in, partly in, not yet, or different)
- docs/superpowers/specs/  milestone designs (Q3: 2026-12-20-island-hub-design.md)
- Full pre-production pitch: Ruairi's "RPG pre-production direction" doc (ask Ruairi for access)
- docs/decisions.md    one line per decision: date, decision, reason, evidence path
- docs/research-log.md dependency and tool research: source, version, licence, risk, decision
- docs/evidence/       playtest notes, captures, test reports (never invented)

## Architecture rules
- Godot 4 (pinned version in docs/decisions.md), typed GDScript. Isometric 2.5D: a 3D world with an
  angled camera and pixel-art Sprite3D billboards (HD-2D style).
- rules/ is a scene-free core: grid, line of sight, timeline, intents, body parts, actions, journal,
  progression, saves. Presentation reads results and never changes rules or randomness.
- The old side-view build was removed on 2026-12-20 (Ruairi: drop the Darkest Dungeon leftovers). Its
  body rules now live in rules/body/ and the deed log in rules/progression/.
- Entities are Qud's model: parts that talk through events, built from blueprints. No ECS library.
- Write systemic rules: code acts on properties (flammable, conductive, heavy), never on a named creature,
  person, item or place. A new thing should need only a content file.
- Content is Resources with stable string IDs, validated on load and in tests. Maps, people, factions and
  other tables go in content/, not in script constants.
- One system per file. zone.gd routes to systems; don't add new rules to it.
- Separate seeded RNG streams: encounters, loot, mutations, offers, cosmetics.
- Saves: versioned JSON split into hero, lineage, settlement, world, settings. Never overwrite a
  good save with a failed write.
- Add abstractions only for variation that already exists.

## Working rules
- Small runnable steps: plan, smallest playable change, test, evidence, update STATE.md.
- Stop and ask Ruairi before: changing a pillar or non-goal, changing engine or a pinned version, adding
  a dependency, breaking save compatibility, spending money, uploading project material anywhere, or
  starting the next milestone.
- One system at a time: build it, test it alone, test it meeting at least one existing system, then
  start the next.
- No placeholders: no TODOs, stub functions or made-up data in rules/ or game/. If something isn't
  finished, leave it out and mark it Partly or Not yet in qud-parity.md. (Graybox art is fine until Q9.)
- Everything else reversible: decide, do it, log it in docs/decisions.md.
- Tests: headless GdUnit4 via `GODOT_BIN=... scripts/test.sh`. After a failure, re-run only the failing
  tests while fixing. test/rules/architecture_test.gd enforces the rules above that a test can check;
  never loosen it to get a pass.
- Honesty: distinguish automated results, direct observation, hypothesis and human feedback. Never claim
  a playtest, listening session or screenshot that did not happen. Agents cannot judge fun; ask Ruairi.

## Specialist plugins (sponticelli/gamedev-claude-plugins, vendored into .claude/)
Advisors and document templates, vendored at a pinned commit by scripts/sync_gamedev_plugins.py
(prefixed names: `/game-design-loop-check`, agent `game-design-mechanics-architect`). They do not
build or run the game. docs/design/plugins.md has the working loop and the routing per milestone.
Ruairi (2026-12-20): use them and plan carefully; speed is not the top priority. Defaults:
- Every milestone: plan (brainstorm, pre-mortem, scope check, written plan in docs/plans/), specs,
  test-first build, code review and verify-implementation, scope report.
- Prefer a command (runs in this session, cheap) over an agent (cold start, costly). If a command is
  not registered in this session, read its file in .claude/commands and follow it inline.
- Spawn an agent only for an independent critique or a bounded specialist question. Give it file
  paths, the pillars and the exact question; ask for a verdict plus at most 5 recommendations.
- At most 4 agent consults per milestone unless Ruairi asks for more.
