# STATE

**Milestone:** Q7 The hub, built 2026-12-23 from docs/plans/q7-hub.md after Ruairi's go-ahead
("Continue", 2026-12-23 21:45). Branch claude/q7-hub, stacked on Q6 (PR 9, claude/q6-bones-4, not yet
merged). Q4 + Q5 (PR 7) and the development rules (PR 8) are merged into main.
**Reworked 2026-12-24** after Ruairi overruled the Q7 calls (00:19): Qud healing, sleep anywhere,
buildings to scale; and his card (00:23): tinker anywhere. Plan docs/plans/q7-rework.md.
**Last verified:** 2026-12-24, `scripts/test.sh` with Godot 4.7.1: 351 tests, 0 failures, incl.
test/rules/architecture_test.gd.

## New in Q7 (docs/design/qud-parity.md, section "The hub", tracks each against Qud)
- **Building** (`buildings.gd`, `parts/building.gd`, `parts/building_piece.gd`, content/buildings): K
  opens the panel in a zone whose heart you claimed. Buildings to scale with timber walls, a doorway
  and furniture: shelter 4x4 (two bunks), stockpile 2x2, workbench and forge 3x2, infirmary 4x3 (two
  cots). Pointing shows the footprint green or red; R turns it. The glow (4 tiles) bounds the
  infirmary (in) and the forge (out). Striking any tile takes it down for half its materials.
- **Healing** (`healing.gd`): Qud's regeneration, (20 + 2 x (Con-4 + Reg-4)) hundredths a turn, paused
  5 turns after a hurt and while anything hostile is in sight; twice as fast within 2 of an infirmary;
  a crippled part takes about a day (Ruairi's card) and heals with a scar.
- **Sleep** (`rest.gd`): Ctrl+Space anywhere, until healed or dawn, woken by a hurt or a hostile.
- **Tinker anywhere:** no crafting stations. Workers make a torch (workbench) or 6 arrows (forge) at dawn.
- **Salvage:** 19 timber, 6 cloth, 4 scrap iron, 1 leather on the island; take apart from the pack (I).
- **People:** ask a follower to live here (a free bunk) and work a building within 6 steps; their
  day moves to the hub; asked to come along, or if their shelter comes down, they follow you again. An infirmary worker mends crippled parts at dawn.
- Saves keep buildings, walls, residents and workers; a Q6 save loads.

## Gates
- [x] Q3 to Q6 gates still pass
- [x] Q7 gate as an automated run (test/rules/q7_gate_test.gd): two layouts at Brockley; the one
      with an infirmary and a workbench near Cathal's bunk heals the survivor in half the time and has
      a torch at dawn; the other has none
- [ ] Ruairi looks at Q6 (PR 9) and Q7 (stills: docs/evidence/q7, /mnt/project-files/evidence/q7/)

## Next action
Ruairi reviews the Q6 and Q7 pull requests. The next milestone (generated histories, or Q8) needs
his go-ahead.
