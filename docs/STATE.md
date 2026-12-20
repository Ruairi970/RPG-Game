# STATE

**Milestone:** Q4 Bones 2 (many zones, factions and talk), built 2026-12-20 from docs/plans/q4-bones-2.md
after Ruairi's go-ahead (10:21). Q3 Bones 1 merged in PR 6. Waiting for Ruairi to try Q4.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 148 tests, 0 failures (before the final review).

## New in Bones 2
- **World** (`rules/world/world.gd`): one active zone, others frozen with the time they were left
  and caught up on return (scheduled people go where their day says). Edges link Ballycastle harbour
  and seafront, and on Rathlin Church Bay, Brockley (west) and the East Lighthouse (east). The world
  map travels to visited places on the same land at 30 turns a zone, never with a hostile in sight.
  The Sound is crossed only by rowing the currach (90 turns); it stays on the far side.
- **Reputation and opinions** (`factions.gd`, `brain.gd`): islanders and mainlanders keep a standing
  with you (-600..600, /6 into feeling); each person keeps opinions with reasons for 7 days. An
  unprovoked blow costs 50, a kill 150; witnesses think less of you; the dead are remembered.
- **Goal stack and followers:** follow and stay goals; a follower fights what threatens its leader
  and crosses edges and the Sound with you if within 6 tiles. People wield the best weapon they carry.
- **Talk, quests and trade** (`talk.gd`, `quests.gd`, `trade.gd`, `content/conversations`,
  `content/quests`): conversations with conditions and actions plus trade, give, follow/stay/go home
  and goodbye. Quests pay once by any route; secrets pay 25 once. Aetherium is a stacking currency;
  prices move with feeling and each says why; traders pay from their own purse.
- **The introduction:** start at Ballycastle harbour at 07:50 with 12 aetherium and the light over
  Rathlin; free Maren from the ticket office, row across, reach Brockley and claim the heart (100 XP).
  Beasts cannot enter the heart.
- **Saves:** a folder with hero.json and world.json; Q3 single-file saves still load.
- **Screen:** walk off an edge to cross; click a friendly person to talk (numbered panel, 1-9 keys);
  X then click to strike; W wields; M opens the map. Evidence: docs/evidence/q4 (automated only).

## From Bones 1
- Entity/Part/Blueprint/GameEvent core, Zone energy timeline and clock, shown intents (an attack is
  shown a turn before it lands), sight 8, penetration against per-part armour, throw anything, System
  powers, schedules and fleeing, Qud's XP mix, growth rules in `rules/progression/` and `rules/hero/`.
  Main scene `scenes/iso_zone.tscn` (`--zone=`, `--minute=`, `--actions=` for captures).

## Gates
- [x] Q3: every Q1 test ported; byte-for-byte saves; 40-action replay; everything explains itself
- [x] Q4 gate run as an automated test (test/rules/q4_gate_test.gd): escape the harbour with Maren,
      cross, anger an islander and see the faction shift, trade, give a follower a spear she wields,
      kill an NPC and see it remembered across zones and a save, claim the heart
- [ ] Ruairi plays Q4 (Ruairi watched Q3 clips on 10:20: the ram killing Cathal is fine for a testing build)

## Next action
Ruairi tries Q4 (or watches the clips). Then, with his go-ahead, plan Q5 Bones 3 (materials and
interactions).
