# The loop (M3)

Depot -> prepare -> district -> fights -> home -> build -> go again.

## District (rules/expedition/district.gd)
Hand-built, persistent between expeditions: salvage taken stays taken, cleared rooms stay cleared,
the overpass shortcut stays open once unchained. The objective is the Conservatory Sluice.

Three ways to the sluice:
1. **Signal Loft on power:** detour to the Signal Box, trigger the speaker, and the Maintenance Hall is empty.
2. **Rain Garden on power:** carry a reed bridge across the Flooded Track and the Service Tunnel. No fights.
3. **Neither:** slip through the Bell Orchard and the rail hounds, taking limb wounds.

## Expedition (rules/expedition/expedition.gd)
- Pack: 6 slots shared by supplies (bandage, noisemaker) and salvage.
- Resonance: +1 per room, +1 per fight turn, +3 for breaking away, +1 for the speaker. It raises the value of evidence.
- Wounds persist on the hero's body between fights and expeditions until rest at the depot. Crippled parts heal with a scar.
- Death loses the pack; the hero goes on the memorial and a new survivor arrives.

## Depot (rules/settlement/settlement.gd)
4 plots, plot 1 powered. Build (3 salvage), move (free, swaps), reclaim (refund cost - 1).
The depot shows what the powered structure will do on the next expedition before you leave.
