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
