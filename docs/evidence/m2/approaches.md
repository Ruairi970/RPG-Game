# M2 gameplay pass 1: two opposite approaches

Date: 2026-12-19. Source: **automated traces** run through `GameSession` (seed 42) and screenshots captured under a virtual display. Not a human playtest; Ruairi still needs to play both.

| | Approach A: Lure (`DevTraces.LURE`) | Approach B: Protect (`DevTraces.PROTECT`) |
| --- | --- | --- |
| Turn 1 decision | Throw a noisemaker at the bell (slot 6) so the warden re-aims there; brace. | Step to slot 3, then guard the moths in slot 4. |
| What the telegraph showed | Warden aimed at the moths (warm light), then re-aimed at the bell after the throw. | Warden aimed at the moths; after guarding, the hit lands on the hero. |
| Cost | One of two noisemakers. Moths still exposed next turn. | 3 torso damage (8 to 5). |
| Result | Bell struck; evidence `lured_strike:bell`. | Moths saved; evidence `intercepted:moth_procession`. |
| Offer | Borrowed Peal + 2 fallbacks | Lantern Ribs + 2 fallbacks |
| Power in fight 2 | Cast sound: lure without noisemakers, but you must walk to the echo before casting again. | Shelter swarm: carry the moths inside you; the warden now hunts you. |

Both together in one fight (`DevTraces.BOTH`) offers Hush Orchard first (see `both.png`), and planting the silent zone in fight 2 is shown in `trial_hush.png`.

## Checks from the brief
- **Can one safe action be repeated without reading the room?** Throwing noise at the bell is the safest move, but there are only 2 noisemakers; on turn 3 the player must protect, move or accept losses. Borrowed Peal removes that limit and replaces it with a walk to the echo next to the warden. No change needed yet.
- **Found a gap:** the fight can only end by retreat or death in practice. The warden has 10 torso hp and the hero deals 2 per strike from an adjacent slot, so killing it takes 5 strikes while taking 3 damage per turn. M3 should add an objective (the sluice) so a fight can be won without killing.
- **Not yet observed:** whether any of this is fun. That needs Ruairi's play.
