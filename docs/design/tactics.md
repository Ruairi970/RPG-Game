# Tactics on the grid (Q1)

Caves of Qud and Cataclysm structure, made readable. Deterministic: no hit rolls.

- **Grid.** Hand-built sites from text layouts. Tiles: floor, wall (blocks sight and movement), low
  wall (blocks movement, not sight), water (2 to enter; carries current), rubble (2 to enter).
  Moving diagonally cannot cut a wall corner.
- **Line of sight.** A straight line between tile centres; any sight-blocking tile strictly between
  them blocks it. Symmetric: if you can see it, it can see you.
- **Timeline.** Every action costs time: 400 / speed ticks (speed 4 is 100). The lowest next tick acts
  next; ties go to the hero, then by order of arrival. The order for the next few actions is shown.
- **Shown intent.** Every enemy always shows its next action and target. Melee intents name the actor
  and a body part and land only if the target is still adjacent when the enemy acts; otherwise the
  enemy moves toward it instead. Ranged and area intents name tiles, locked when shown: step out of them.
  An enemy plans its next action right after acting.
- **Actions** (one per turn): step to an adjacent tile, strike an adjacent enemy's part, throw an item
  along a clear line, wait, and the archetype action (Mark, Hold, Salvage) for energy.
- **Body parts.** The Body and BodyPart rules from M1 carry over: aimed parts, crippled limbs (a crippled
  leg doubles step cost), critical condition on vital parts.
- **Attributes.** Strike, speed, part hp and energy come from docs/design/progression.md.
