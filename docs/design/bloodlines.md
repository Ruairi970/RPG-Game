# Creator, bloodlines and skills (M4)

Content: `content/creation/*.tres` (`CreationOption`), validated by `ContentDB`. Rules read effect tags.
Hero: `Hero.create()` / `Hero.validate_build()`; effects via `Hero.effects()`.

## Creator
- **Origin** (pre-System job): a signature verb, free starting kit, a skill rank.
  - Electrician: *arc* 1 damage into any enemy rank, once a fight; live cables don't hurt you; a torch; mechanics 1.
  - Paramedic: *stabilise* heal 2 on yourself or an adjacent ally and leave Death's Door, once a fight; 2 bandages; first aid 1.
  - Tram driver: *shove* their rank 1 back a rank; chained gates open both ways; +1 light; throwing 1.
  - Butcher: *hamstring* (a leg strike that makes the enemy act last, once a fight); +1 damage on limbs; melee 1.
- **Body:** Ordinary (+1 trait point), Reed-bodied (+1 speed, -2 torso), Kiln-set (+2 torso, -1 speed).
- **Traits**, 3 points: Night-eyed 2, Quick hands 2, Thick skin 1, Pack mule 1, Steady hands 1;
  bad traits give a point back: Loud, Asthmatic, Bad knee, Frail, Night-blind.
- **Bloodline:** one innate rule with a price, and a line that awakens one of two ways.

## Bloodlines
| Line | Innate | Price | Awakening if you lure | Awakening if you protect / endure |
|---|---|---|---|---|
| Coppervein | *pulse*: ring any metal prop without a noisemaker | Rail hounds hit you 1 harder | False Pulse: lures hold one more swing | Earthed: blows taken for others lose 1 |
| Afterimage | *recall*: snap back to your starting slot, once a fight | An echo strikes the slot you left | Lag: the echo strikes their rank 1 | Ferry: no echo |
| Moultkin | Once an expedition, moult instead of Death's Door: every part heals | Soft 3 rounds (+1 damage), lose your best skill's last rank | Husk (breaking away): blows that round hit the shed skin | Carapace (moulting): +2 torso for good |

Line points: +1 for each fight where you used the bloodline's innate, +1 for each expedition you bring
home at Resonance 8+. At 3 points the line awakens at homecoming, whichever way your evidence points.
If your conduct hasn't picked a way yet, it waits.

## Skills by use
Melee (strikes), throwing (noise), first aid (bandages, stabilise), mechanics (arc, tools on curios).
At most 3 uses count per fight. Ranks come at 3, 8 and 15 uses. Rank 2 techniques: melee lets you
strike from rank 3; throwing gives *skip stone* (noise without a noisemaker, once a fight); first aid
gives *field dressing* (a bandage mid-fight); mechanics means crowbars no longer break.

## Not in this slice
Vows, appearance, the practice dummy in the creator, mutation lines beyond the bloodline, and the
level 10 evolution. Spec numbers cut: 10 traits, not 12. Logged in docs/decisions.md.
