# Decisions

| Date | Decision | Reason | Evidence |
| --- | --- | --- | --- |
| 2026-12-19 | Turn-based combat in 2D side view, Darkest Dungeon style | Ruairi's call | Pre-production doc |
| 2026-12-19 | The hero can die; the bloodline passes to heirs (heir UI postponed) | Ruairi's call | Pre-production doc |
| 2026-12-19 | Character design draws on Caves of Qud and Cataclysm: DDA (body parts, mutations, traits, learn-by-use) | Ruairi's call | Pre-production doc |
| 2026-12-19 | Engine: Godot, typed GDScript | Ruairi's call | Thread message |
| 2026-12-19 | Pin Godot 4.7.1-stable and GdUnit4 v6.2.3 | Newest pair GdUnit4 lists as compatible | docs/research-log.md |
| 2026-12-19 | Combat line: 8 slots x 2 depths shared by hero, enemies and props | Gives a solo hero space in side view | docs/design/combat.md |
| 2026-12-19 | Attacks hit whatever occupies the targeted slot when the intent resolves | Makes luring, baiting and intercepting real rules | docs/design/combat.md |
| 2026-12-19 | Moving and guarding are quiet; strikes and thrown noise are loud | Otherwise every step re-aims sound hunters at the hero and protection becomes impossible | test/rules/combat_rules_test.gd |
| 2026-12-19 | Evolution powers implemented as rules actions gated by granted_actions | A power must be a new verb, testable headless | test/rules/earned_powers_test.gd |
| 2026-12-19 | The graybox UI is built in code, not hand-edited .tscn | Scene files are fragile for agents to edit | game/graybox_view.gd |
| 2026-12-19 | Reaching slot 8 ends a fight as "passed" (slip through) | M2 fights could only end by retreat; the M3 third route needs a non-violent way past | test/game/campaign_test.gd |
| 2026-12-19 | Breaking away costs +3 Resonance and the last pack item, and returns you to the previous room | Retreat must cost something but never kill | rules/expedition/expedition.gd |
| 2026-12-19 | Only the powered plot's structure affects the field; others are built but idle | "Home is a decision": power is the scarce choice, moving is free | rules/settlement/settlement.gd |
| 2026-12-19 | Signal Loft's speaker is triggered from the Signal Box room | Makes the Loft route a real detour, not a free button | test/game/campaign_test.gd |
| 2026-12-19 | Saves only at home; each expedition pays out once, tracked by id | Blocks reload farming and duplicate payouts | test/game/campaign_test.gd |
| 2026-12-19 | Trackers re-aim when the hero moves, and switch to the torso once the aimed limb is crippled, at planning time | Telegraph must show exactly what will happen; limb-only damage could never kill | test/game/campaign_test.gd |
| 2026-12-19 | Save format v2 (hero, settlement, district, campaign); v1 hero saves migrate to a fresh depot | Keep M2 saves loadable | test/game/campaign_test.gd |
