# STATE

**Milestone:** M4 growth (creator, bloodlines, skills by use), on top of the M3 rework. Built and passing.
**Last verified:** 2026-12-19, `scripts/test.sh` with Godot 4.7.1: 89 tests, 0 failures. Screenshots in docs/evidence/m3b/ and m4/.

## What exists
- Combat (`rules/combat/encounter.gd`): two sides of 4 ranks, speed order, one action a round, rank-limited strikes, bleed, Death's Door, ranks close up, ambush. Telegraphed, no rolls.
- Expedition (`rules/expedition/`): 8-slot stacked pack, light meter, curios that react to provisions, Resonance danger at 8+, static tonic.
- Depot (`rules/settlement/`): provisioner, 4 plots with one powered, Signal Loft and Rain Garden.
- Growth: experience from deeds, wins and discoveries; levels add 1 torso hp; Skill Selections only at levels 3 and 6.
- `game/campaign.gd` runs the loop; `game/graybox_view.gd` draws depot, map with pack grid, fight with ranks and turn order, Skill Selection.

- Creator (`content/creation/`, `Hero.create`): origins with verbs, bodies, point-buy traits, Coppervein/Afterimage/Moultkin with prices and conduct-chosen awakenings; skills by use with techniques. See docs/design/bloodlines.md.

## Gates
- [x] Loft, Garden and fight-through routes (test/game/campaign_test.gd)
- [x] No duplicate payouts on reload; no saving mid-expedition
- [x] No Skill Selection before a milestone level; one opens where the milestone is reached
- [x] M4: every origin x body x bloodline (36) wins the first fight; three builds reach the sluice three different ways (test/game/growth_m4_test.gd)
- [ ] Ruairi plays it and says whether combat and inventory feel like Darkest Dungeon

## Known gaps
- Milestone levels (3, 6, 10) are scaled for the slice; confirm with Ruairi against Path of Dragons.
- Fights are tuned by automated traces only. Agents cannot judge fun.
- No corridors between rooms yet (Darkest Dungeon hallways); rooms connect directly.
- Heir UI postponed; plugin consults not run (plugins not loaded in this session).

## Next action
Ruairi plays the creator and a few expeditions. Then M5 (look and sound) once Ruairi approves; still open in growth: level 10 evolution, vows, mutation lines.
