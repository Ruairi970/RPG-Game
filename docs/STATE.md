# STATE

**Milestone:** Q5 Bones 3 (closing the Caves of Qud gaps), built 2026-12-20 from
docs/plans/q5-bones-3.md after Ruairi's go-ahead (11:19) and scope call (11:23). Q4 Bones 2 and Q5
are both on PR 7 (not merged). Waiting for Ruairi to look at Q5.
**Last verified:** 2026-12-20, `scripts/test.sh` with Godot 4.7.1: 195 tests, 0 failures (after the review fixes). Scope report docs/plans/q5-scope-report.md.

## New in Bones 3 (docs/design/qud-parity.md tracks each against Qud)
- **Goal stack** (`zone.gd` `_perceive`, `_goal_intent`): standing goals (follow, stay, guard,
  wander, hunt) under reactive ones (flee, kill, investigate); a lost target is hunted for 5 turns;
  a creature you hurt hunts you.
- **Crits and riders** (`combat.gd`, `parts/effects.gd`): a blow on an unaware or flanked creature
  crits (+1 PV, shown before you strike); weapon classes add bleed, cleave, daze or pierce.
- **Slings and bows** (`parts/missile_weapon.gd`): F takes up and aims, L loads; the first creature
  or wall on the line takes it; the hover says what it would hit. Every survivor starts with a sling.
- **Severing:** a cleave on a ruined limb takes it off; no hand, no wielding; one leg, half speed.
- **Salt rite** (`rite.gd`): Qud's water ritual. Rite balance buys secrets, skills and company;
  true gossip from the world's dead; killing someone you shared salt with makes you an oathbreaker.
- **Trade** (`trade.gd`): price multiplier from presence (Ethera plus standing bands),
  0.20 + 0.04 x presence; feeling only gates trade; merchants restock at dawn. Start purse 20.
- **Hidden things** (`parts/hidden.gd`): found by walking past (Dexterity + Ethera), Search (S, +2) or a
  secret; Siobhán's Boathouse cache and a seafront cellar hatch.
- **Travel by terrain:** road 20, grass 30, moor 40, cliff 60 turns per place passed into.
- **Creation** (`rules/hero/creation_draft.gd`, `scenes/creation.tscn`, now the main scene): Qud's
  order with point-buy (2 to 8).
- **Hooks for Q6:** body slots, `Inventory.worn`, `turn_tick`, `World.companions_for_crossing`,
  reserved event names. A real Q4 save loads (test/fixtures/q4_save).

## Gates
- [x] Q3 and Q4 gates (test/rules/q4_gate_test.gd still passes)
- [x] Q5 gate run as an automated test (test/rules/q5_gate_test.gd): creation with point-buy, a sling
      shot, the rite and a bought secret finding the cache, an unaware cleave severing a leg, an
      unaware sling crit, terrain travel, a dawn restock
- [ ] Ruairi looks at Q5 (stills and clip: docs/evidence/q5, /mnt/project-files/evidence/q5/)

## Next action
Ruairi answered the open Qud questions (17:29): sneaking yes (Q6), getting lost out of scope, and a
starting kit per archetype like Qud's callings (Q6). With his go-ahead, plan Q6 Bones 4 (materials,
equipment slots, hostiles following you, sneaking, archetype kits).
