# STATE

**Milestone:** M3 the loop. Built and passing; waiting for Ruairi to play it.
**Last verified:** 2026-12-19, `scripts/test.sh` with Godot 4.7.1: 54 tests, 0 failures. Screenshots in docs/evidence/m3/.

## What exists
- M1 rules core and the three M2 earned powers (cast_sound, shelter_swarm, plant_silence).
- `rules/expedition/`: a hand-built district of 10 rooms (district.gd) and one expedition's state: pack, Resonance, wounds, break away, death (expedition.gd).
- `rules/settlement/`: depot with 4 plots, one powered; Signal Loft and Rain Garden (content/structures/).
- Second encounter: the Maintenance Hall rail hounds. They track the hero and go for limbs, then the torso once a limb is crippled. Reach slot 8 of any fight to slip through.
- `game/campaign.gd`: the whole loop with no UI (depot, district, fight, offer, saves, death and a new survivor).
- `game/graybox_view.gd`: depot screen, district map, fight line, offer screen.

## M3 gate
- [x] Loft and Garden each change the same district: the Loft empties the patrol hall, the Garden opens the flooded track (test/game/campaign_test.gd)
- [x] A third route with neither: slip through the orchard and the patrol hall
- [x] No duplicate payouts on reload; no saving mid-expedition
- [ ] Ruairi plays a second expedition and says whether home felt like a decision

## Known gaps
- Walking past the bell orchard is easy: the warden ignores a quiet hero. Fine for the loop test; revisit with Ruairi.
- Only two evolution milestones; offers open on the first two homecomings.
- Resonance rises and raises evidence value but has no threshold effects yet (M4).
- Heir UI postponed: a new numbered survivor arrives on death; the memorial keeps the dead.
- Plugin consults not run: the gamedev plugins are not loaded in this session.

## Next action
Ruairi plays the loop (README has the steps), then approves M4 (growth).
