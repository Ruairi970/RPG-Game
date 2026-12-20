# STATE

**Milestone:** Q3 island hub, design revision 3 (Rathlin, one seamless world, System-fantasy tone) waiting for Ruairi's approval (docs/superpowers/specs/2026-12-20-island-hub-design.md). Q2 built; Ruairi has not played it yet. (Q1 grid rules core done.) Pivot (2026-12-20): isometric 2.5D with an HD-2D
feel, Caves of Qud and Cataclysm gameplay, growth from Ruairi's progression brief, an Earth hub.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 129 tests, 0 failures.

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

- Isometric screen (`scenes/iso_fight.tscn`, now the main scene; `game/iso/`): block tiles, angled
  camera, cutaway near walls, placeholder pixel billboards, warm and cyan lights, glow, DOF and SSAO set
  up; click to step and strike, keys for aim part, rock, noisemaker, archetype action, wait; enemy
  intent drawn on tiles; turn order strip; hover help for every tile and enemy; refusals in plain words.
  Evidence: docs/evidence/q2/. Tests: test/game/iso_view_test.gd.

## Not built yet
- Animation, sound, real art; class actions on the grid.
- Hub, outings, 100 XP sites, class gate and My Path screens (Q3-Q4). Class actions on the grid.

## Gates
- [x] A hand-built site plays end to end headless (platform, bell garden)
- [x] Same trace replays identically
- [x] Shown melee lands only if you stay; ranged only on the shown tile (tested by cases, not exhaustively)
- [x] Q2 screen built; every tile explains itself on hover (tested)
- [ ] Ruairi plays a fight and says whether it reads clearly

## Settled by Ruairi (2026-12-20)
- The hub is an island close to the mainland, as in Path of Dragons (docs/design/hub.md).
- No hunger or thirst for now; maybe later.

## Next action
Ruairi plays the platform and bell garden fights (open the project in Godot 4.7.1, press F5;
`--site=bell_garden --origin=electrician --archetype=wildcaller` as run arguments for the other).
Q3: once Ruairi approves the revised design, write the plan (superpowers:writing-plans) in docs/plans/, then build test-first.
