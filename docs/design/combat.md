# Combat rules (reworked 2026-12-19, Darkest Dungeon style)

Turn-based, 2D side view. Implemented in `rules/combat/encounter.gd`. Deterministic: no hit rolls.

- **Two sides.** Slots 0-3 are your side (slot 3 is your rank 1, nearest the enemy); slots 4-7 are
  theirs (slot 4 is their rank 1). Each slot has a front and a back depth. Nobody crosses sides.
- **Rounds and speed.** Everyone acts once per round, fastest first (`turn_order()`). The hero wins
  ties. In round 1 the hero acts first, unless it is an **ambush** (no light): then the hero acts last.
- **Telegraphs.** Every enemy always shows its next attack. An enemy plans its next attack straight
  after it acts, so every shown attack lands before your next turn. Attacks hit whatever occupies the
  targeted slot when they land.
- **Hero skills.** `move` (one slot on your side, quiet), `strike` (from your rank 1-2 at their rank
  1-2, aimed at a body part, loud), `throw_noise` (uses a noisemaker, loud), `guard` (step in front of
  an adjacent ally, quiet), `brace` (halves hits until your next turn), pass, break away.
- **Noise.** Sound hunters re-aim their shown attack at the newest noise at once. The lure is spent
  when they swing; their next attack goes back to what they prefer.
- **Statuses.** Rail hounds make the part they bite **bleed** (1 hp at the end of each of the next 2
  rounds). Crippled limbs are no longer targets: trackers go for the torso.
- **Death's Door.** The first blow that would destroy the hero's head or torso leaves it at 1 hp.
  Any later blow to a vital part kills. A bandage or rest pulls the hero back.
- **Ranks close up.** When an enemy falls, those behind step forward.
- **Pressure.** Resonance 8+ adds 1 damage to every enemy attack.

## Bell orchard
| Slot | Occupant |
| --- | --- |
| 2 (your rank 2) | Hero, speed 4 |
| 3 (your rank 1) | Moth procession (ally, warm light) |
| 4 back (their rank 1) | Hanging bell (prop) |
| 5 (their rank 2) | Blind bronze warden: hunts light and sound, 3 damage, speed 2, torso 6 |

Lure it onto the bell, guard the moths, or strike it between lures. Striking is loud, so the warden
answers at your slot.

## Maintenance hall
Two rail hounds at their ranks 1 and 2: speed 6 (they act before you after round 1), track the hero,
bite limbs in turn, cause bleeding. Torso 4 each.
