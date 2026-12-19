# STATE

**Milestone:** M2 graybox room. Built and passing; waiting for Ruairi to play it.
**Last verified:** 2026-12-19, `scripts/test.sh` with Godot 4.7.1: 44 tests, 0 failures. Screenshots in docs/evidence/m2/.

## What exists
- M1 rules core (`rules/`), plus the three earned powers: cast_sound (Borrowed Peal), shelter_swarm (Lantern Ribs), plant_silence (Hush Orchard).
- `game/game_session.gd`: fight 1, evolution offer, fight 2 with the new power, reset. No UI inside.
- `scenes/main.tscn` + `game/graybox_view.gd`: graybox view of the line, intents, action buttons, offer screen and a debug panel.

## M2 gate
- [x] One room, one threat, one terrain trick (the bell), one offer used immediately
- [x] Two opposite approaches recorded (docs/evidence/m2/approaches.md, automated)
- [ ] Ruairi plays both approaches

## Known gaps
- Fights end by retreat or death; there is no win condition except killing the warden (slow). Add the sluice objective in M3.
- Graybox only: rectangles and text, no art, sound or animation.
- Plugin consults not run: the gamedev plugins are not loaded in this session.

## Next action
Ruairi plays the graybox (README has controls), then approves M3 (the loop: depot, district, second expedition).
