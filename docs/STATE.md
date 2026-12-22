# STATE

**Milestone:** Q6 Bones 4 (sneaking, archetype kits and Qud's world systems), built 2026-12-20 to
2026-12-22 from docs/plans/q6-bones-4.md after Ruairi's go-ahead (17:39, "Start Q6 now"). Branch
claude/q6-bones-4; Q4 + Q5 (PR 7) and the development rules (PR 8) are merged into main.
**Last verified:** 2026-12-22, `scripts/test.sh` with Godot 4.7.1: 256 tests, 0 failures (incl.
test/rules/architecture_test.gd). Scope report docs/plans/q6-scope-report.md.

## New in Bones 4 (docs/design/qud-parity.md tracks each against Qud)
- **Archetype kits and slots** (`equipment.gd`, `parts/wearable.gd`): Breaker cudgel, buckler, padded
  jacket; Wildcaller short bow, oilskin cloak, arrows, bone whistle; Artificer hatchet, leather
  apron, toolkit, lamp oil, scrap iron. Everyone carries a torch and a waterskin. Worn armour adds AV.
- **Weight and chests:** carry 15 x Strength; chests have owners and taking while they watch is theft.
- **Light and night** (`light.gd`): dusk caps sight at 4, night at 2; a lit torch lights 4 tiles.
- **Sneaking** (`stealth.gd`): C; noticed 2 tiles closer (min 1), steps take twice as long. The bone
  whistle (B) places a noise. Hunters beside you follow you across an edge.
- **Liquids** (`liquids.gd`): water, seawater, lamp oil, blood in drams; pour (P), fill (G); pools
  coat you wet, oily or bloody.
- **Fire** (`fire.gd`): Qud's temperatures and flame points; T lights and applies or throws a torch;
  burning pools spread along oil; oily burns, wet resists, water puts you out.
- **Lightning** (`lightning.gd`): the storm glass (Z), one charge a day; bolts run through joined
  water and wet creatures up to 12 tiles, you included; the preview names everyone it hits.
- **Walls** (`walls.gd`): stone AV 6 / 30 HP, field walls AV 2 / 8; axes and picks +2 PV; rubble.
- **Tinkering** (`crafting.gd`, content/recipes): take apart for fixed yields (+1 with a toolkit),
  recipes from the kit or the salt rite (Cathal: the torch), mods (sharp, reinforced; max 3).
- **Pack panel** (I): wield, wear, light, take apart, mod, chests, drop, make.
- The reserved events fire (heat_applied, entered_cell, coated, discharged). A Q5 save loads.

## Gates
- [x] Q3 to Q5 gates still pass
- [x] Q6 gate as automated runs (test/rules/q6_gate_test.gd): past the seal bull by fire, by
      lightning (then one arrow) and unseen; an opening run with kits, a chest, a rite recipe, a
      crafted torch, a broken wall, night and a hound following across an edge
- [ ] Ruairi looks at Q6 (stills: docs/evidence/q6, /mnt/project-files/evidence/q6/)

## Next action
Ruairi reviews the Q6 pull request. Q7 (the hub) needs his go-ahead.
