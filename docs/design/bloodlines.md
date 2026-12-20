# Creator, bloodlines and skills

Content: `content/creation/*.tres` (`CreationOption`), validated by `ContentDB`. Rules read effect tags.
Hero: `Hero.create()` / `Hero.validate_build()`; effects via `Hero.effects()`. Tests:
test/rules/creation_test.gd.

These layers were first built for the retired side-view build (M4). The content and the hero rules
stay; each verb's grid version is designed in the depth milestone. Until then only the archetype
actions (Mark, Hold, Salvage) and strikes and throws act on the grid.

## Creator
- **Origin** (pre-System job, now a person adapting to a changed world): a signature verb, free
  starting kit, a skill rank, three aspects.
  - Electrician: *arc* a jolt into a nearby enemy, once a fight; a torch; mechanics 1.
  - Paramedic: *stabilise* heal 2 on yourself or an adjacent person and pull back from critical
    condition, once a fight; 2 bandages; first aid 1.
  - Tram driver (from Belfast): *shove* an adjacent enemy back a tile; throwing 1.
  - Butcher: *hamstring* a leg strike that makes the enemy act last, once a fight; melee 1.
- **Body:** Ordinary (+1 trait point), Reed-bodied (+1 speed, -2 torso), Kiln-set (+2 torso, -1 speed).
- **Traits**, 3 points: Night-eyed 2, Quick hands 2, Thick skin 1, Pack mule 1, Steady hands 1;
  bad traits give a point back: Loud, Asthmatic, Bad knee, Frail, Night-blind.
- **Bloodline:** one innate rule with a price, and a line that awakens one of two ways.

## Bloodlines
| Line | Innate | Price | Awakens if you lure | Awakens if you protect / endure |
|---|---|---|---|---|
| Coppervein | *pulse*: ring any metal prop without a noisemaker | Rail hounds hit you 1 harder | False Pulse: lures hold one more swing | Earthed: blows taken for others lose 1 |
| Afterimage | *recall*: snap back to where you started, once a fight | An echo strikes the tile you left | Lag: the echo strikes the nearest enemy | Ferry: no echo |
| Moultkin | Once an outing, moult instead of falling into critical condition: every part heals | Soft for 3 turns (+1 damage taken), lose your best skill's last rank | Husk (retreating): blows that turn hit the shed skin | Carapace (moulting): +2 torso for good |

The line awakens at 3 line points, the way the journal points: lures (`lured`) or protection
(`ally_protected`), moulting or retreating. How line points are earned on the grid is a depth
milestone question.

## Skills by use
Melee (strikes), throwing (noise), first aid (bandages, stabilise), mechanics (tools). Ranks come at
3, 8 and 15 uses. Rank 2 techniques unlock new options (melee reaches one tile further, a skip stone
without a noisemaker, a bandage mid-fight, tools that no longer break), never percentages.
