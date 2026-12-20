# The loop (M3, reworked 2026-12-19)

Depot -> provision -> district -> curios and fights -> home -> build -> go again.

## Depot (rules/settlement/settlement.gd)
- Start with 4 salvage. Salvage pays for buildings (3) and provisions, so every trip is a trade-off.
- Provisioner prices: torch 1, bandage 1, noisemaker 1, crowbar 2, static tonic 2. Returnable before
  you leave; unused provisions are lost on return (Darkest Dungeon rule).
- 4 plots, plot 1 powered. Only the powered building changes the next expedition.

## Pack (rules/expedition/inventory.gd)
8 slots. Each holds one stack: salvage 5, torch 4, bandage 3, noisemaker 3, crowbar 2, tonic 2.
Loot that does not fit stays on that room's floor. Drop a stack to make room.

## District (rules/expedition/district.gd)
Hand-built and persistent: loot taken, curios searched, rooms cleared, the shortcut. Three ways to the
sluice: Signal Loft (empties the hound hall from the Signal Box), Rain Garden (reed bridge, no fights),
or fight through both rooms.

## Light, curios, Resonance (rules/expedition/expedition.gd)
- Light 4, -1 per room, torch +2. At 0, every fight is an ambush, and curios give 1 extra salvage.
- Curios react to one provision: crowbar on the vending machine or cash office, torch on live cables,
  tonic at the humming relay. Bare hands may cost a wound, or not work.
- Resonance: +1 per room and fight round, +3 for breaking away. 8+ sharpens enemy attacks. Tonic -3.
- Death loses the pack; the hero goes on the memorial and a new survivor arrives at level 1.
