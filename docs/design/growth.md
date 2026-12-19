# Growth: experience, levels and Skill Selections (reworked 2026-12-19)

Ruairi's direction: no offer after every expedition. Like Path of Dragons, big upgrades come only at
milestone levels. Everyone has the same potential; what you do decides what you get.

1. **Deeds.** The encounter records facts it resolved (`DeedLog`) with stable ids.
2. **Evidence.** `EvidenceLedger.absorb()` turns player-credited deeds into keys like
   `lured_strike:bell`, once per key and target per fight. Practice never counts.
3. **Experience.** New evidence gives 1 xp per point. Winning a fight gives 4. Curios and the sluice
   objective give more. Farming the same trick in one fight does not count twice.
4. **Levels** (`Hero.LEVEL_XP`). Each level adds 1 max hp to the torso. Nothing else: a bigger number
   is never a branch.
5. **Skill Selections at milestone levels** (`Hero.SKILL_MILESTONES`, now 3 and 6). When you reach one,
   wherever you are (after the fight if you are in one), the System opens a Skill Selection built
   from your evidence: deed skills first, hybrids above those, universal skills fill the rest.
   You can choose now or later. The choice applies once.
6. **Level 10 evolution** is reserved for M4.

Open question for Ruairi: the milestone levels (3, 6, 10) are scaled for a short slice. I could not
read the books' text from here, so the exact levels should follow what Ruairi wants from the series.

## Content
Evolutions are `EvolutionDef` resources in `content/evolutions/`, validated on load by `ContentDB`.

| Id | Tier | Requires | Grants |
| --- | --- | --- | --- |
| borrowed_peal | deed | lured_strike:bell | cast_sound |
| lantern_ribs | deed | intercepted:moth_procession | shelter_swarm |
| hush_orchard | hybrid | both, in the same encounter | plant_silence |
| second_wind, scavengers_eye, rooted_stance | universal | nothing | rally, appraise, root |
