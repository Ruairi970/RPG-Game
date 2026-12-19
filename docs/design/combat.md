# Combat rules (M1)

Turn-based, 2D side view. Implemented in `rules/combat/`.

- **The line.** 8 slots, each with a front and a back depth. The hero, enemies, allies and props each occupy one cell. An attack aimed at a slot hits the front occupant, or the back occupant if the front is empty.
- **Turns.** The hero has 2 actions, then `end_turn()` resolves every enemy intent in order and telegraphs the next ones.
- **Actions.** `move` (one slot, needs a working leg, quiet), `strike` (adjacent slot, aimed at a body part, loud), `throw_noise` (up to 5 slots away, uses a noisemaker, loud), `guard` (step in front of an adjacent ally, who drops to the back depth, quiet), `brace` (halves the next hit this turn).
- **Intents.** Planned at the start of the fight and after each enemy phase, so they are always visible. Sound-hunting enemies re-aim at the newest sound immediately, so the telegraph always shows where the hit will land.
- **Body parts.** Head and torso are vital; limbs cripple at 0 hp. Both legs crippled means no moving.
- **Credit.** If an enemy hits something because the player made a noise there, the deed is credited to the player. Kills by enemies are never credited to the player.

## Test scenario: the drowned bell orchard

| Slot | Occupant |
| --- | --- |
| 1 front | Hero |
| 3 front | Moth procession (ally, "warm light") |
| 5 back | Hanging bell (prop) |
| 6 front | Blind bronze warden (hunts light and sound, 3 damage) |

The warden aims at the moths unless the player makes a sound. Throwing a noisemaker at slot 5 makes it strike the bell (a lure). Stepping to slot 2 and guarding slot 3 makes the hero take the blow meant for the moths (an interception).
