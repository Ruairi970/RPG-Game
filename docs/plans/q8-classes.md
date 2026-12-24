# Q8.1 Classes on the grid: plan

Spec: docs/superpowers/specs/2026-12-24-q8-classes-design.md. Go-ahead: Ruairi, 2026-12-24 18:50.
Executed inline, test-first; one code review and one worker play-through at the end (Q8 consults:
2 of 4).

## Global constraints
- Systemic: code reads deed fields and entity parts, never a named creature, person or place.
- One system per file: the feed in rules/progression/path_feed.gd, class actions in
  rules/world/class_powers.gd; zone.gd only routes.
- Content in content/ with stable ids, validated on load (ContentDB) and in tests.
- No randomness added. Saves stay compatible: new hero fields default when missing.

## Pre-mortem (what would make this fail)
1. A class can't be earned in normal play because its deed never fires: the gate test must earn
   each earned class through world actions only, no direct path writes.
2. The path pays twice (reload, repeated clicks): every path entry has a key; a test reloads.
3. Actions read well in tests but not on screen: each action shows its cost, range and refusal on
   hover, and the play-through must reach level 5 (a dev flag sets XP for the worker's run).
4. Scope creep into cultivation or forms: out until Q8.2 and Q8.3.
5. Old class text (ranks, rounds) leaks to the screen: the class files are rewritten and a test
   checks no description says "rank" or "round".

## Scope check
Pillar 1 (earned powers) and 3 (tactics on the grid): in. Six classes, one action and one passive
each. Cut first if it runs long: the Glasswright (Artificer keeps Lampwright).

## Tasks
1. **Path feed.** PathRuleDef (content/path/*.tres: deed type, field conditions, path kind, key
   fields, text). PathFeed.observe(zone, from_index) after each hero action turns new hero-credited
   deeds into Hero.note. Tests: a kill by Mark makes one entry; a reload and the same deed again
   make none; a deed by someone else makes none.
2. **Deed fields.** `killed` gains `means` (strike, shot, throw, power:<kind>, lightning, fire);
   a new `spoiled` deed when an attack shown at the hero fails because the hero killed or dazed the
   attacker or left its reach. Tests on each.
3. **Classes as content.** Rewrite the five class files for the grid, add Wake Duelist and
   Glasswright, drop Hidebound from offers until Q8.3 (kept as a file, marked `offered = false`).
   Hero.class_offers(db) returns each class with eligible, progress, because, growth, action,
   passive and trade-off. Tests: baseline always offered; locked shows 1 of 2; choose applies held
   levels and growth at 6.
4. **Class actions.** ClassPowers: root, detonate, counter, flurry, lamp, burning_glass, and the
   six passives; per-target waits in SystemPowers; previews for hover. Each tested alone and with
   one existing system: Root with shown intents, Detonate with Mark, Counter with Hold, Flurry with
   crits and daze, Lamp with Light and Healing, Burning glass with Fire and Light.
5. **Screen.** The System panel opens at the gate (and on [V]); class action on [A] after the
   archetype action key; hover previews; log lines; HUD drops "classes come in a later build".
   Screen tests for the panel, choosing, and one action.
6. **Gate.** test/rules/q8_gate_test.gd: two Wildcallers from the same start; one kills two kinds
   with Mark and is offered Stormcaller, the other is offered only Rootbinder; a Breaker who steps
   out of two shown attacks is offered Wake Duelist; an Artificer who crafts two recipes and mods
   one item is offered Glasswright.
7. **Docs and evidence.** qud-parity row, decisions, progression.md, ARCHITECTURE, STATE, captures
   in docs/evidence/q8, pull request, code review, worker play-through, fix pass.
