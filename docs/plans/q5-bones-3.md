# Q5 Bones 3: closing the Qud gaps. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan
> task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Bring the systems that are half-built or missing next to Caves of Qud up to Qud's
behaviour. The game should play like Qud in a new world, view and growth model. Also leave clean
hooks for the next milestone (materials, equipment slots, and hostiles following you between
zones), so that milestone adds content to existing seams instead of rewriting the engine.

**Why this order:** Ruairi (2026-12-20 11:23): "Close the gap between this and Qud, but leave a
foundation open for easy additions of the features shown in the recommended option". He chose this
over going straight to materials.

**Architecture:**
- The Brain gains Qud's goal stack as the only decision maker. The fixed priority list goes.
- Combat gains weapon classes, conditional crits, riders, missile weapons and severing. All are
  deterministic and all are shown.
- Talk gains the salt rite (our water ritual), tradeable secrets and gossip.
- The world gains searching, terrain travel time and merchant restock.
- The screen gains Qud's character creation flow, adapted to our growth layers.
- Hooks for Q6 are thin and tested, with no behaviour that Q6 would have to undo.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3, `GODOT_BIN=... scripts/test.sh`.

**Spec:**
- docs/design/qud-parity.md, the Qud baseline rule (Ruairi 2026-12-20 11:19).
- docs/research/caves-of-qud-deep-dive.md, sections 3, 4, 5, 6 and 7.
- Ruairi's go-ahead: 11:19 ("Ok keep going"); scope: 11:23.

## Which Qud gaps this closes, and which wait (told to Ruairi)
| Qud system | Q5 | Why |
| --- | --- | --- |
| Goal stack (Kill, MoveTo, Flee, Wander, Guard, Follow, Stay) | Close | Core of Qud's AI. Q4 has only follow and stay on top of a fixed list. |
| Weapon classes, crits, riders (blade bleeds, axe cleaves, cudgel dazes, long blade pierces) | Close | Qud's combat texture. Our crits are conditions, not rolls. |
| Missile weapons (sling, bow) with an exact path and ammunition | Close | Sling stones already exist and can only be thrown. |
| Dismemberment and severed parts | Close | Qud's anatomy. It is also the base for equipment slots. |
| Water ritual, tradeable secrets, gossip, oathbreaker | Close | Qud's social core. Ours is the salt rite (see call 6). |
| Prices from presence and standing bands; merchants restock | Close | Qud's trade. |
| Hidden things and searching | Close | Qud's lurkers and hidden doors, made deterministic. |
| Travel time by terrain | Close | Qud's world map. |
| Character creation: point-buy and a summary screen | Close | Qud's creation flow, holding our Origins, Aspects and archetypes. |
| Skill trees bought with points, faction trainers | **Ask Ruairi** | It clashes with "skills by use" from his progression brief. |
| Getting lost on the world map | Later | Qud rolls for it. It needs a fair deterministic rule first (weather). |
| Depth and caves, gas, cooking, artifact identification, Glimmer, proselytize and beguile, wander mode | Later | Each is a milestone-sized addition. They stay "Not yet" in qud-parity.md. |
| Liquids, fire, lightning, light, walls, weight, containers, salvage, mods, equipment slots, hostiles following | Q6 | The recommended option. Q5 builds only its hooks (Task 9). |

## Design calls (mine; Ruairi can overrule any of them)
1. **Goal stack.** `Brain.goals` is the decision maker. Each turn the top goal either gives an intent
   or pops itself; an empty stack falls back to the schedule, else to Wander or Guard.
   - Goal kinds: `kill {target}`, `move_to {to}`, `flee {from, until}`, `wander {radius}`,
     `guard {at, radius}`, `follow {leader}`, `stay {at}`.
   - Seeing a hostile pushes `kill`. Fearing one pushes `flee`. A lost target makes `kill` become
     `move_to` its last seen tile for 5 turns, then pop.
   - Every intent is the top goal's next step, so what is shown is still exactly what happens.
   - Q3 and Q4 behaviour must come out the same: the Church Bay replay, the ram's round and
     Cathal's flight. The tests that pin them stay unchanged.
2. **Weapon classes and crits.** Each MeleeWeapon has a class: `blade`, `axe`, `cudgel`,
   `long_blade`, `spear` or `natural`.
   - A crit happens when the target is unaware (it has no hostile goal on you), flanked (an ally of
     yours is next to it on the opposite side), prone, or stuck. A crit adds +1 PV, and the class
     rider fires.
   - Riders: blade bleeds (1 per turn for 3 turns); axe cleaves (-1 AV on that part until healed),
     and severs on a crit that takes a limb to 0; cudgel dazes (the next action costs double; it
     never skips a turn, so there are no stun-locks); long blade and spear pierce (+1 PV on a crit).
   - Hover shows "Crit: they are unaware" before you strike.
   - [diff] Qud's crits are a natural 20 on the roll.
3. **Missile weapons.** A sling (ammo: sling stones, range 8) and a short bow (arrows, range 10).
   - The shot path is Qud's: an exact line, and the first creature or wall on it is hit. It is
     shown before you fire.
   - Penetration works as in melee. Reloading costs a move.
   - Firing makes noise.
   - Beasts tagged `ranged` keep their throws.
4. **Severing.** A limb (arm or leg, never head or torso) brought to 0 by an axe crit comes off.
   - It drops as an item ("Cathal's left arm").
   - The body loses that part: no hand on that side, and half move speed with one leg.
   - Regrowth waits for cultivation (Q8).
   - Severing is shown on hover when it would happen.
5. **Trade.** Qud's rule, on our scale:
   - The price multiplier comes from presence: Ethera (our E) plus standing bands. Liked (250 or
     more) counts +1, loved (600) +3, disliked (-250 or less) -1, hated (-600) -3.
   - Buy price is value / multiplier, sell price is value x multiplier. The multiplier is
     0.05 + 0.03 x presence, capped at 0.95.
   - Q4's feeling-based price goes. Feeling still decides whether they will trade at all.
   - Merchants restock their blueprint goods each dawn, up to what they started with.
6. **The salt rite (Qud's water ritual).** Most named people offer it once you aren't disliked:
   you share salt and water.
   - The first rite moves your standing with their faction by +100, or less if they are wary.
   - It opens a rite balance with that person, up to 150. You spend or earn it:
     - share a secret (+50) or gossip (+100);
     - buy a secret (-50);
     - learn their recipe or skill (Q6);
     - ask them to follow (-100), in place of Q4's feeling-50 gate.
   - Killing someone you shared the rite with makes you an oathbreaker: -150 with every
     reputation faction, and it is recorded in the journal.
   - [diff] The name and the salt: Rathlin has plenty of rain, so water is not scarce. The rest is
     Qud's structure.
7. **Secrets and gossip.**
   - The journal records secrets (places, histories, a recipe) and gossip (who hurt whom, who
     died).
   - Each secret can be shared once per person, and once in all for XP.
   - Gossip is made from the world's deed log, so it is true.
8. **Searching.** Hidden things carry `Hidden {difficulty}`: a cellar hatch, a lurking hound, a cache.
   - You reveal one by standing next to it when Dexterity + Ethera is at least its difficulty, or by
     the Search action (a move), which counts +2.
   - Hover on a tile next to a hidden thing you can't yet find says "You sense something here."
   - [diff] Qud rolls Intelligence.
9. **Terrain travel time.** Each zone has a terrain on the map: road 20, grass 30, moor 40, cliff 60
   turns per crossing. Travel adds up the zones on the route.
10. **Character creation (Qud's flow).** The screens, in order:
    - origin (our genotype and calling layer);
    - aspects and archetype;
    - point-buy attributes: 5 points, each attribute between 2 and 8, with a summary of derived
      values;
    - a name;
    - a summary.
    The rules already exist (`Hero.create`, `Attributes`). This builds the screen and its tests.
11. **Hooks for Q6** (Task 9). Each hook is tested and does nothing visible yet:
    - `Anatomy` body parts declare slots, from body data.
    - `Inventory.worn` exists, saves, and is empty.
    - `Zone.end_turn` sends one `turn_tick` event to parts that want it. No part wants it yet.
    - `World` decides who crosses an edge with you in one function (`companions_for_crossing`),
      which today returns followers. Q6 adds chasing hostiles there.
    - Event names `heat_applied`, `entered_cell`, `coated` and `discharged` are reserved in
      `GameEvent`.
    - CLAUDE.md says to add abstractions only for variation that already exists. Ruairi's 11:23
      message asks for these hooks, and his latest message wins.

## Pre-mortem
- **The goal stack changes Q3 and Q4 behaviour.** Port behind the existing tests; the replay and
  gate tests must stay green without edits.
- **Crits feel random.** Every crit condition is shown on hover before the blow, and the tests pin
  each one.
- **Severing makes the hero's death spiral unfair.** Only axe crits sever, and the hover warns. The
  hero's own limbs are severable too (Qud), but no beast in the current zones carries an axe.
- **The salt rite and Q4's follow gate disagree.** The rite replaces the feeling-50 gate. Maren's
  "freed" permission stays, since a conversation can still allow it.
- **The creation screen is untested UI.** Drive it through view tests and a headless click script.

## Global constraints
- No randomness in rules. Iterate in insertion order, and neighbours in N, E, S, W order.
- Rules objects are never Nodes, and rules/ uses no signals. Every public rules type round-trips
  through `to_dict()`/`from_dict()` byte for byte. Q4 saves still load.
- Content ids are stable snake_case strings, validated on load and in tests.
- Shown intents stay exactly what happens. No percentage bonuses. All characters are invented.
- Update docs/design/qud-parity.md in the same task that changes a Qud system.
- Failing tests: re-run only the failing file while fixing, and the full suite at each task's end.
- Commits use `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, ending with
  the Co-Authored-By and Claude-Session lines.

## Review focus (each has a test in its owning task)
1. **A follower whose leader leaves the zone mid-fight.** Kill keeps priority over follow, and
   catch-up doesn't drop the follow goal. Test: `test_follow_survives_a_fight_and_a_crossing`
   (Task 1).
2. **A crit on an unaware target that a follower flanks.** The bonus is counted once, and the rider
   fires once. Test: `test_crit_conditions_do_not_stack` (Task 2).
3. **A severed arm that held the wielded weapon.** The weapon drops, and wielding refuses. Test:
   `test_severed_arm_drops_weapon` (Task 4).
4. **Oathbreaking through a follower's kill.** A follower's kill doesn't make you an oathbreaker, but
   your own blow that kills does. Test: `test_only_your_kill_breaks_the_oath` (Task 5).
5. **A Q4 save loaded into Q5.** Goals, opinions and prices survive. Test:
   `test_q4_save_loads_into_q5` (Task 9).

---

### Task 1: Qud's goal stack
**Files:** modify `brain.gd` and `zone.gd` (`_plan` reads the top goal); add
`rules/world/goals.gd`.
**Tests:** `test/rules/goals_test.gd`:
- `test_seeing_hostile_pushes_kill`
- `test_lost_target_moves_to_last_seen_then_pops`
- `test_fear_pushes_flee_until_safe`
- `test_wander_and_guard_without_goals`
- `test_follow_survives_a_fight_and_a_crossing`

These must stay green, unedited: church_bay_test, zone_combat_test, followers_test and
q4_gate_test.

### Task 2: Weapon classes, crits and riders
**Files:** modify `melee_weapon.gd` (class), `combat.gd` (crit conditions and riders) and content
(spear long, sling and blunt).
**Tests:** `test/rules/crits_test.gd`:
- `test_unaware_flanked_prone_stuck_each_crit`
- `test_crit_conditions_do_not_stack`
- `test_riders_bleed_cleave_daze_pierce`
- `test_daze_never_skips_a_turn`

### Task 3: Missile weapons
**Files:** add `rules/world/parts/missile_weapon.gd`, sling, short bow and arrow content, and
`fire` and `reload` actions in `zone.gd`.
**Tests:** `test/rules/missile_test.gd`:
- `test_shot_hits_first_in_line`
- `test_shot_preview_matches_result`
- `test_reload_and_ammo`
- `test_firing_makes_noise`

### Task 4: Severing
**Files:** modify `rules/body/body.gd` and `combat.gd`; add severed-limb items.
**Tests:** `test/rules/sever_test.gd`:
- `test_axe_crit_severs_limb_at_zero`
- `test_severed_arm_drops_weapon`
- `test_one_leg_halves_move_speed`
- `test_head_and_torso_never_sever`

### Task 5: The salt rite, secrets and gossip, oathbreaker
**Files:** add `rules/world/rite.gd`; modify `talk.gd` (base choice `base_rite`), `hero.gd` (rite
balances, secrets known) and `journal`.
**Tests:** `test/rules/rite_test.gd`:
- `test_first_rite_moves_standing`
- `test_balance_spent_on_secret_and_follow`
- `test_gossip_comes_from_true_deeds`
- `test_only_your_kill_breaks_the_oath`

### Task 6: Trade by presence and restock
**Files:** modify `trade.gd` and `zone.gd` (dawn restock).
**Tests:** rewrite the price assertions in `trade_test.gd`:
- `test_prices_follow_presence_and_standing_bands`
- `test_merchant_restocks_at_dawn`
- `test_hostile_or_hating_will_not_trade`

### Task 7: Hidden things and searching
**Files:** add `rules/world/parts/hidden.gd`, a search action, and one cellar hatch and one cache in
the existing zones.
**Tests:** `test/rules/search_test.gd`:
- `test_adjacent_reveal_by_threshold`
- `test_search_adds_two`
- `test_hover_senses_unfound`

### Task 8: Terrain travel time
**Files:** modify `zones.gd` (MAP terrain) and `world.gd`.
**Tests:** in `world_travel_test.gd`, `test_travel_time_adds_terrain`.

### Task 9: Hooks for Q6 and save compatibility
**Files:** `anatomy.gd`/`body.gd` (slots), `inventory.gd` (`worn`), `zone.gd` (`turn_tick`),
`world.gd` (`companions_for_crossing`) and `game_event.gd` (reserved names).
**Tests:** `test/rules/hooks_test.gd`:
- `test_body_parts_declare_slots`
- `test_turn_tick_reaches_parts_that_want_it`
- `test_companions_for_crossing_is_followers_today`
- `test_q4_save_loads_into_q5`

### Task 10: Character creation, the view, the gate, docs and review
Screens in `game/iso/`: creation flow; fire and reload; the rite and gossip in the talk panel;
search; crit and sever hints on hover.

**Gate test:** `test/rules/q5_gate_test.gd`, `test_q5_gate_run`, one scripted run:
- create a survivor with point-buy;
- share the salt rite with Siobhán and buy a secret;
- find the hidden cache;
- shoot a rail hound with a sling;
- land an unaware crit;
- see a cleave rider;
- travel by terrain time;
- watch a merchant restock at dawn.

**Then:**
- Run the full suite; make captures and phone clips.
- Update STATE.md, decisions.md, milestones.md (renumbered) and qud-parity.md.
- Get one whole-branch review; fix its Critical and Important findings test-first.
- Write the scope report and open the PR.
