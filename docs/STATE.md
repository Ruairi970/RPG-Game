# STATE

**Milestone:** Q7 The hub, built 2026-12-23 from docs/plans/q7-hub.md after Ruairi's go-ahead
("Continue", 2026-12-23 21:45). Branch claude/q7-hub, stacked on Q6 (PR 9, claude/q6-bones-4, not yet
merged). Q4 + Q5 (PR 7) and the development rules (PR 8) are merged into main.
**Last verified:** 2026-12-23, `scripts/test.sh` with Godot 4.7.1: 318 tests, 0 failures (scope report
docs/plans/q7-scope-report.md), incl. test/rules/architecture_test.gd.

## New in Q7 (docs/design/qud-parity.md, section "The hub", tracks each against Qud)
- **Building** (`buildings.gd`, `parts/building.gd`, content/buildings): K opens the panel in a zone
  whose heart you claimed. Shelter, stockpile, workbench, forge, infirmary; one tile each; costs come
  from the pack, then stockpiles; the heart's glow (3 tiles) is tinted and bounds the infirmary (in)
  and the forge (out). Striking a building takes it down for half its materials.
- **Salvage:** driftwood, fences, wrecks, a byre and a gate on the island; take them apart from the pack (I) beside them.
- **Stations** (`crafting.gd`): arrows and spear at a workbench, sharp at a forge, the pick at a forge
  beside a workbench.
- **Sleep** (`hub.gd`): click a shelter from beside it from 18:00; sleep to 06:00, +2 a part, every
  part fully within 2 of an infirmary, crippled parts too if someone works it.
- **People:** ask a follower to live here (a free bed) and work a building within 6 steps; their day
  moves to the hub. Each dawn a worker does the job (a torch from a stockpile at the workbench).
- Saves keep buildings, residents and workers; a Q6 save loads.

## Gates
- [x] Q3 to Q6 gates still pass
- [x] Q7 gate as an automated run (test/rules/q7_gate_test.gd): two layouts at Brockley, one with an
      infirmary, a worked workbench and a stockpile near the shelter; next morning one survivor is
      fully healed with a torch made, the other is still hurt with nothing made
- [ ] Ruairi looks at Q6 (PR 9) and Q7 (stills: docs/evidence/q7, /mnt/project-files/evidence/q7/)

## Next action
Ruairi reviews the Q6 and Q7 pull requests. The next milestone (generated histories, or Q8) needs
his go-ahead.
