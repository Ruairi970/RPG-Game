# Q5 Bones 3: materials and interactions. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan
> task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Make the physical world behave like Caves of Qud's. Liquids pool, coat and conduct. Things
have a temperature and burn. Lightning magic arcs through water. Walls can be broken. Light and night
decide what you see. Bodies have equipment slots and a carry limit. Containers hold things. Salvage
gives materials, one recipe can be learned, and items take mods. Hostiles that are chasing you follow
you into the next zone. Nothing in the gate is scripted: every way past the seal bull comes from parts
and events.

**Architecture:**
- New Parts: `LiquidVolume` (a pool on a tile or the contents of a container), `Temperature`
  (degrees, flame point, burning), `Conductor`, `LightSource`, `Container`, `Wall` (AV and HP for a
  breakable tile), `Mods` (up to 3 on an item) and `Equipment` (slots on a body).
- `Zone.end_turn` gains a deterministic physics pass, run in fixed order once per world turn: liquids
  spread, heat moves and decays, things burn, fire spreads. No randomness anywhere.
- New events: `heat_applied`, `entered_cell`, `coated`, `discharged`. Interactions compose through
  them with no special cases ("pour oil, throw the torch").
- Light: `Zone.lit(p)` from the clock and from light sources; `can_see` needs a lit tile or a tile
  next to you.
- The iso view draws pools, fire, darkness and the equipment panel, and its hover explains each one.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3, `GODOT_BIN=... scripts/test.sh`.

**Spec:**
- docs/superpowers/specs/2026-12-20-qud-bones-design.md, section 6 (Q5 row).
- docs/research/caves-of-qud-deep-dive.md, sections 4, 8 and 9.
- docs/design/qud-parity.md: the Qud baseline rule, Ruairi 2026-12-20 11:19.

Ruairi gave the go-ahead on 2026-12-20 at 11:19 ("Ok keep going"). The two Qud basics added here
(equipment slots, and hostiles following you between zones) are on a decision card; this plan
assumes the recommended option.

## Design calls for Q5 (mine; Ruairi can overrule any of them)
Qud features added in this milestone are marked [Qud]. Deliberate differences are marked [diff].

1. **[Qud] Equipment slots.** A body's parts carry slots: `hand` on each arm, `body` on the torso,
   `head` on the head.
   - A held item fills one hand; a two-handed item fills both.
   - `Inventory.wielded` becomes `Equipment.slots` ({slot: item id}). Old saves map wielded to the
     right hand.
   - Armour adds its AV to the part its slot belongs to.
   - A torch in hand is a light source and a heat source.
   - A severed or crippled arm can't hold anything; severing itself stays out of scope.
2. **[Qud] Carry limit.** Capacity is 25 + 10 x Strength weight units.
   - Over it you are overburdened and can't move, but can still act. As in Qud.
   - Weight is shown in the status block.
   - [diff] The formula is ours because our attributes run small (start 4); Qud uses 15 x Strength.
3. **[Qud] Containers.** A `Container` part holds items: a chest, a crate, the currach's locker.
   - Take and put cost a move.
   - A liquid container (a waterskin, an oil flask) holds one liquid, in drams.
4. **[Qud] Liquids.** The set is water, seawater, oil, blood and lamp oil. A pool is an entity on a
   tile with a `LiquidVolume` {liquid: drams}.
   - Pools spread by a fixed rule: once per turn, a pool over 100 drams gives 1/4 of the excess to
     each open neighbour with less, in N, E, S, W order. [diff] Qud does this by chance.
   - Mixing keeps the proportions. The name lists liquids by share ("oily seawater").
   - Anything entering or standing in a pool is coated: Coating {liquid, turns 10}.
   - Oil is slippery. [diff] Instead of a roll, a step out of an oil tile costs double move time.
   - Pour (from a container onto a tile, or into another container) and fill (from a pool).
   - Deep water stays impassable as now. Wading and swimming are left for later.
5. **[Qud] Temperature and fire.** Every object with `Temperature` has degrees.
   - Ambient is 25.
   - Each turn an object moves toward ambient by max(difference / 50, 5), the same as Qud.
   - It burns at its flame point: wood 300, oil and lamp oil 250, cloth 280, flesh 600 (beasts and
     people), stone never.
   - Burning damage is 1 + (degrees over the flame point) / 100, capped at 6. It lands on the torso,
     or on the part that is burning.
   - A burning object adds 60 degrees to each adjacent object with Temperature every turn. That is
     how fire spreads, deterministically. [diff] Qud's spread rule is unconfirmed.
   - Water or seawater on a burning thing puts it out and cools it by 100.
   - A torch is a heat source at 400. Throwing a lit torch onto an oil pool sets the pool alight.
   - Cold, freezing and brittleness are left for later.
6. **[Qud] [diff] Electricity is lightning magic.**
   - A *storm shard* (a System item, 3 charges, re-attuned at the claimed heart) discharges one arc
     at a target in line of sight within 6 tiles.
   - The arc goes to the target, then jumps along conductive tiles: liquid pools of water,
     seawater or blood, and anything coated in them. It jumps at most 8 times, in N, E, S, W order
     from each tile.
   - Every creature on those tiles takes 4 damage to the torso, friends included.
   - Metal (the spear) conducts. Mundane batteries stay dead (failing technology, Ruairi).
7. **[Qud] Light and darkness.**
   - The sky is lit from 07:00 to 19:00, with dusk and dawn one hour either side. After dark,
     outdoor light is 0, and indoor tiles (under a roof marker) are always dark.
   - Light sources: torch 4, lantern 6, the lighthouse lamp 10 (dead until relit: a Q5 secret), fire
     3 while it burns.
   - You see a tile if it is in line of sight, in your sight radius, and either lit or next to you.
   - Intents are shown only for creatures you can see. [diff] Unseen enemies still keep the
     "shown a turn before it lands" rule, because the warning is shown once they step into view.
8. **[Qud] Destructible walls.** `#` walls have AV 6 and 20 HP per tile. Doors have AV 2 and 8 HP.
   - Strike a wall like a body part. Penetration uses the same formula.
   - A pick (new item) has PV 6 against walls only.
   - A broken wall becomes rubble: passable at double move time.
   - Fire damages wooden doors but not stone.
9. **[Qud] Salvage, materials, one recipe, item mods.**
   - Salvaging an item (the Artificer's salvage power, or the new *take apart* action, which costs
     the item) gives fixed materials from its blueprint: scrap iron, timber, cloth or a System shard.
     [diff] Qud rolls for the extra bits.
   - Recipes are learned from people. Niamh teaches *lamp oil from blubber* once she trusts you
     (feeling 25 or more), or after you free her.
   - Mods: up to 3 per item. *Sharpened* gives +1 PV and costs 1 scrap iron. *Reinforced* gives +1
     AV and costs 1 scrap iron and 1 cloth. *Runed* lets the item hold one charge from a storm shard.
   - [diff] There is no tinkering skill tree yet. Anyone can apply a mod at the claimed heart.
10. **[Qud] Hostiles follow you.** A hostile within 2 tiles that is chasing you (melee or move intent
    at you) crosses an edge with you and arrives next to you. Rowing the Sound leaves them behind.
11. **The seal bull gate.** Three ways past the bull at the East Lighthouse, none scripted:
    - fire: pour oil from a flask in its path and throw a lit torch;
    - lightning: get it wet (lure it through the tide pools, or pour seawater) and arc a storm
      shard through the water;
    - luring: the noisemaker and the foghorn already exist.
    The talk route is left out: no one can talk to a beast. Niamh can tell you its habits; that is
    talk as information only.

## Pre-mortem (it is two weeks on and Q5 failed: why?)
- **The physics pass is slow on a 32x20 zone.** Run it only over entities that have the parts, and
  keep a list of active pools and hot things. The test caps one turn at under 5 ms headless.
- **Determinism breaks through dictionary order.** Always iterate in insertion order and in N, E, S,
  W order. A replay test runs the same 60 actions twice and compares the saves byte for byte.
- **Fire burns the whole map.** Stone, sand and seawater don't burn, and heat decays toward ambient.
  A test lights a cottage and checks the fire stops at the stone walls.
- **The view lies about what's dark.** Hover reads the same `lit()` as the rules. A test checks that
  hover on a dark tile says "too dark to see".
- **Equipment breaks Q4 saves.** `wielded` maps to the right hand. A test loads the Q4 gate save.
- **Too much at once.** Ten tasks, each with its own test; the view comes last.

## Scope check (against the pillars and non-goals)
- Pillar 3 (deterministic, shown): every physics rule is a fixed formula. Hover shows a pool's
  drams, coating, temperature, flame point and what fire will do next turn.
- Pillar 5 (readable): every new status and refusal has plain words. The refusal test covers them.
- Non-goals kept out:
  - Temperature *upkeep* (being cold or hot as a survival meter). Temperature is only a physical
    property.
  - Hunger and thirst.
  - Explosions and engines (failing technology).
  - Procedural maps.
- Left out, for later: gas, cold and freezing, wading and swimming, artifact identification,
  cooking, severing, getting lost, tinkering skills, merchant restock. Each one stays "Not yet" in
  qud-parity.md.

## Global constraints
- No randomness in rules. Insertion order everywhere; N, E, S, W for neighbours.
- Rules objects are never Nodes, and rules/ uses no signals. Every public rules type round-trips
  through `to_dict()`/`from_dict()` byte for byte.
- Content ids are stable snake_case strings, validated on load and in tests.
- Shown intents stay exactly what happens. No percentage bonuses. All characters are invented.
- Update docs/design/qud-parity.md in the same task that changes a Qud system.
- Failing tests: re-run only the failing file while fixing, and the full suite at each task's end.
- Commits use `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, ending with
  the Co-Authored-By and Claude-Session lines.

## Review focus (each has a test in its owning task)
1. **Fire next to water and stone.** It must stop, and the burning item must go out. Test:
   `test_fire_stops_at_stone_and_water` (Task 4).
2. **Lightning with a friend standing in the puddle.** The friend is hit too, and their opinion of
   you drops. Test: `test_arc_hits_everyone_in_the_pool` (Task 5).
3. **Overburdened while a hostile approaches.** You can't move, but you can still drop things and
   fight. Test: `test_overburdened_can_drop_and_strike` (Task 1).
4. **A save mid-fire, or with pools spreading.** Load it and the next turns match the run without the
   save. Test: `test_save_mid_fire_replays_identically` (Task 4).
5. **Breaking the wall a follower or a schedule depends on.** Paths are re-planned, and no one is
   left inside rubble. Test: `test_broken_wall_replans_paths` (Task 7).

---

### Task 1: Equipment slots, carry limit and containers
**Files:**
- Create `rules/world/parts/equipment.gd` and `container.gd`.
- Modify `inventory.gd`, `combat.gd`, `zone.gd` and `save_store.gd` (map wielded to the right hand).
- Add content: torch, pick, chest, waterskin and oil flask.

**Tests:** `test/rules/equipment_test.gd`:
- `test_slots_follow_the_body`
- `test_armour_adds_av_to_its_part`
- `test_overburdened_can_drop_and_strike`
- `test_q4_wielded_maps_to_right_hand`
- `test_take_and_put_cost_a_move`

### Task 2: Liquids, pools, pour, fill and coating
**Files:** create `rules/world/parts/liquid_volume.gd`, `coating.gd` and `rules/world/liquids.gd`
(table and spread). Modify `zone.gd` (physics pass, `pour`, `fill`).
**Tests:** `test/rules/liquids_test.gd`:
- `test_pool_spreads_by_fixed_rule`
- `test_mixing_keeps_proportions_and_names`
- `test_entering_coats`
- `test_oil_doubles_move_out`
- `test_pour_and_fill`

### Task 3: Light and darkness
**Files:** create `rules/world/parts/light_source.gd`. Modify `zone.gd` (`lit`, `can_see` uses light)
and `zones.gd` (roof marker).
**Tests:** `test/rules/light_test.gd`:
- `test_day_night_and_dusk`
- `test_torch_lights_radius_4`
- `test_dark_tile_hides_intent`
- `test_indoors_is_dark`

### Task 4: Temperature and fire
**Files:** create `rules/world/parts/temperature.gd`. Add the heat pass to `zone.gd`; content flame
points.
**Tests:** `test/rules/fire_test.gd`:
- `test_heat_decays_toward_ambient`
- `test_oil_and_torch_ignite`
- `test_burning_damage_bands`
- `test_fire_stops_at_stone_and_water`
- `test_save_mid_fire_replays_identically`

### Task 5: Lightning magic and conduction
**Files:** create `rules/world/parts/conductor.gd`, a `storm_shard` blueprint and
`rules/world/lightning.gd`. Add a discharge action to `zone.gd`.
**Tests:** `test/rules/lightning_test.gd`:
- `test_arc_follows_wet_tiles_in_fixed_order`
- `test_arc_hits_everyone_in_the_pool`
- `test_shard_recharges_at_claimed_heart`

### Task 6: Hostiles follow across edges
**Files:** modify `world.gd`.
**Tests:** add to `world_test.gd`:
- `test_chasing_hostile_follows_through_edge`
- `test_rowing_leaves_hostiles_behind`

### Task 7: Destructible walls and doors
**Files:** create `rules/world/parts/wall.gd`. Modify `tile_grid.gd` (rubble) and `zone.gd` (strike
a tile).
**Tests:** `test/rules/walls_test.gd`:
- `test_wall_breaks_by_penetration`
- `test_pick_digs_faster`
- `test_broken_wall_replans_paths`
- `test_fire_burns_doors_not_stone`

### Task 8: Salvage, materials, a recipe and mods
**Files:** create `rules/world/parts/mods.gd` and `rules/world/crafting.gd`. Add material blueprints,
Niamh's recipe line and `system_powers.gd` salvage yields.
**Tests:** `test/rules/crafting_test.gd`:
- `test_take_apart_gives_fixed_materials`
- `test_niamh_teaches_lamp_oil`
- `test_mods_cap_at_three_and_apply`

### Task 9: The iso view
Draw pools, fire, darkness and light, and add the equipment and container panels.
- Actions: pour (P), take apart, discharge (Z), break a wall (X on a wall).
- Hover explains drams, coating, temperature, flame point, light and weight.
- The new refusals get plain words.

**Tests:** in `iso_view_test.gd`:
- `test_hover_explains_pools_heat_and_dark`
- `test_equipment_panel_lists_slots`
- the refusal-words test extended to the new files

### Task 10: The gate run, evidence and docs
**Test:** `test/rules/q5_gate_test.gd`, `test_three_ways_past_the_seal_bull`. One world, three runs,
each from the same save at the East Lighthouse: fire, lightning and the lure. Each gets the hero to
Niamh's door. Every effect goes through the rules.

**Then:**
- Run the 60-action replay test.
- Run the full suite and make the captures and phone clips.
- Update STATE.md, decisions.md, milestones.md and qud-parity.md.
- Get one whole-branch review (verify-implementation), and fix its Critical and Important findings
  test-first.
- Write the scope report and open the PR.
