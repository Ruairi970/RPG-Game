# Growth: deeds, evidence and offers (M1)

Implemented in `rules/growth/`, `rules/hero/` and `content/evolutions/`.

1. **Deeds.** The encounter records facts it resolved (`DeedLog`), each with a stable id `<encounter>:<n>`, actor, target, target kind, credit and intent.
2. **Evidence.** `EvidenceLedger.absorb()` turns player-credited deeds into evidence keys like `lured_strike:bell`. Practice fights never count. Each key and target counts once per encounter. A deed id never counts twice. Resonance adds +1 evidence per 5 points.
3. **Offers.** At a milestone, `Hero.open_offer()` freezes the evidence and builds an offer once. Reopening returns the same offer, and so does reloading a save. Eligibility is checked before ranking. Ranking is tier (hybrid > deed > universal), then weight x evidence, then a draw from the dedicated `offer` stream. Universal fallbacks fill the remaining places so there is always a pivot. The `debug` map says why each evolution was eligible, rejected or displaced.
4. **Choice.** `Hero.accept(offer_id, evolution_id)` applies once. Repeated or stale confirms change nothing. Evolutions grant actions; a bigger number alone is never a branch.

## Content

Evolutions are `EvolutionDef` resources in `content/evolutions/`, validated on load by `ContentDB`.

| Id | Tier | Requires | Grants |
| --- | --- | --- | --- |
| borrowed_peal | deed | lured_strike:bell | cast_sound |
| lantern_ribs | deed | intercepted:moth_procession | shelter_swarm |
| hush_orchard | hybrid | both, in the same encounter | plant_silence |
| second_wind, scavengers_eye, rooted_stance | universal | nothing | rally, appraise, root |

## Adding an evolution

1. Copy a `.tres` file in `content/evolutions/` and give it a new `id`.
2. Set `requires_all` to the evidence keys it needs (`<deed type>:<target kind>`).
3. Add a test in `test/rules/growth_gate_test.gd` that runs a trace and asserts it appears.
