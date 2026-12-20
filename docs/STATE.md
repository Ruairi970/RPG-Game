# STATE

**Milestone:** Q1 grid rules core, built and passing. Pivot (2026-12-20): isometric 2.5D with an HD-2D
feel, Caves of Qud and Cataclysm gameplay, growth from Ruairi's progression brief, an Earth hub.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 125 tests, 0 failures.

## What exists
- Grid rules (`rules/tactics/`): TileGrid (walls, low walls, water, rubble; symmetric line of sight;
  deterministic paths without corner cutting), TacticsFight (speed timeline, every enemy shows its next
  action, melee lands only if still adjacent, ranged hits locked tiles, noise lures sound hunters,
  strike/throw/step/wait, Mark/Hold/Salvage for energy, Death's Door, crippled legs slow steps),
  Sites (hand-built "platform" and "bell_garden"). Tests: test/rules/tactics_test.gd.
- Growth rules (`rules/progression/`, `rules/hero/hero.gd`, `content/classes/`): attributes, aspects,
  archetypes, My Path journal, classes earned at the level 5 gate. Tests: test/rules/progression_test.gd.
- Old side-view build (M1-M4: rules/combat, rules/expedition, game/) still runs and is tested; it is
  being replaced and should not be extended.

## Not built yet
- Any isometric presentation (Q2). The grid fight has no screen yet.
- Hub, outings, 100 XP sites, class gate and My Path screens (Q3-Q4). Class actions on the grid.

## Gates
- [x] A hand-built site plays end to end headless (platform, bell garden)
- [x] Same trace replays identically
- [x] Shown melee lands only if you stay; ranged only on the shown tile (tested by cases, not exhaustively)
- [ ] Ruairi approves starting Q2 (isometric graybox)

## Open questions for Ruairi
- Where on Earth the hub is (the tram depot, a park, somewhere else).
- Hunger and thirst are assumed out; Qud and Cataclysm both have them.

## Next action
Ask Ruairi to start Q2: a Godot 3D scene with an angled camera, block tiles, placeholder pixel
billboards, light, depth of field and bloom, playing the platform fight with mouse and hover help.
