# STATE

**Milestone:** Q8 LitRPG depth, part 1 of 3: classes on the grid. Started 2026-12-24 after Ruairi's
"Go ahead" (18:50) and "Continue" (20:33). Plan docs/plans/q8-classes.md, design
docs/superpowers/specs/2026-12-24-q8-classes-design.md. Branch claude/project-thread-ifz6jk.
Generated histories (PR 11 and its fixes, PR 12) are merged into main.
**Last verified:** 2026-12-24, `scripts/test.sh` with Godot 4.7.1: 445 tests, 0 failures, incl.
test/rules/architecture_test.gd.

## New (docs/design/qud-parity.md, row "Classes earned by deeds at level 5")
- **The path fills from the world** (`rules/progression/path_feed.gd`, `content/path`): kills by a
  power or lightning, spoiled attacks, things crafted and mods, each once.
- **Six classes** (`content/classes`): Rootbinder and Stormcaller (Wildcaller), Chain Guard and
  Wake Duelist (Breaker), Lampwright and Glasswright (Artificer). Hidebound is held back.
- **Grid actions** (`rules/world/class_powers.gd`): Root, Detonate, Counter, Flurry, Lamp,
  Burning glass; passives as effect tags.
- **On screen**: the System panel opens at level 5 (and on V), V uses the class action, hover
  shows what it would do, the status line names the class.

## Gates
- [x] Q3 to Q7 and histories gates still pass
- [x] Q8.1 gate (test/rules/q8_gate_test.gd): two Wildcallers from one start are offered different
      classes; a Breaker earns Wake Duelist and an Artificer Glasswright through world actions
- [ ] Ruairi tries the class choice (stills: docs/evidence/q8)

## Next action
Code review and a worker play-through of Q8.1, fix what they find. Then Q8.2 (cultivation at the
heart) once Ruairi has seen it.
