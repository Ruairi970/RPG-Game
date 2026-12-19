# STATE

**Milestone:** M1 rules core. Built and passing; waiting for Ruairi's review.
**Last verified:** 2026-12-19, `scripts/test.sh` with Godot 4.7.1: 32 tests, 0 failures.

## What exists
- `rules/`: scene-free rules core (line, body parts, encounter, intents, deeds, evidence, offers, hero, saves, RNG streams).
- `content/evolutions/`: 6 evolutions (3 from the worked example, 3 universal fallbacks).
- `test/`: GdUnit4 suites for combat rules, anti-farming, the M1 growth gate, determinism and saves.

## M1 gate
- [x] Scripted histories produce Borrowed Peal, Lantern Ribs, Hush Orchard and none correctly
- [x] Same trace and seed replay identically, including the next offer draw
- [x] Save and reload mid-offer is safe; a second confirm is harmless

## Not done yet (M2 and later)
- No scenes, art or input; nothing is playable yet.
- Evolution effects are recorded as granted actions; the actions themselves are not implemented.
- Bloodlines, mutations, skills by use, traits and the creator are designed but not built.
- Plugin consults for M1 were not run: the gamedev plugins are not loaded in this session.

## Next action
Ruairi reviews the M1 pull request, then approves M2 (graybox room).
