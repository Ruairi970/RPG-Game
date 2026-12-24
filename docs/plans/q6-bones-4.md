# Q6 Bones 4: kits, sneaking and materials. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan
> task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Give each archetype its own starting kit worn on a real body, let the survivor sneak by
day and night, and make the world's materials act on each other the way Qud's do: liquids pool and
coat, fire burns what is flammable, lightning runs through water, walls break, and things come apart
into materials that a learned recipe or a mod turns into something new.

**Why now:** Ruairi, 2026-12-20:
- 17:29: "Sneaking should definitely be a mechanic"; getting lost is out of scope; "Different
  classes should start with different items ... the same way caves Of Qud does it".
- 17:39: chose "Start Q6 now" on the card that named sneaking, archetype kits, materials, fire,
  equipment slots and hostiles following you.
- 11:23: the Q5 hooks were left for exactly this milestone.

**Architecture:**
- Each system gets its own file under `rules/world/` (zone.gd is already 1,283 lines). Zone calls
  them at three seams Q5 left: `turn_tick`, the reserved events, and `companions_for_crossing`.
- Everything stays deterministic and shown. Hover tells you what a pool, a flame, a bolt or a blow
  on a wall will do before you commit.
- Content stays Resources: liquids, materials, recipes and mods get ids that are validated on load.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3, `GODOT_BIN=... scripts/test.sh`.

**Spec:**
- docs/design/qud-parity.md and the Qud baseline rule (Ruairi 2026-12-20 11:19).
- docs/research/caves-of-qud-deep-dive.md, sections 4, 5, 8 and 9 (Bones 3 in its build order).
- docs/design/milestones.md, the Q6 row, and its gate: three unscripted ways past the seal bull.

## Which Qud systems this brings in (told to Ruairi)
| Qud system | Q6 | Note |
| --- | --- | --- |
| Starting equipment by calling or caste | In | Each archetype has an "Equipped" and an "In inventory" list, as Qud's callings do. |
| Equipment slots, worn armour | In | Body parts hold one item each, armour protects the part it covers. |
| Carry capacity and overburdened | In | Qud's 15 x Strength. Overburdened means you can't move. |
| Containers and ownership | In | Chests hold things. Taking from someone's chest while they see you is theft. |
| Light sources and darkness | In | Torch radius 4 (Qud). Night cuts how far everyone sees outside light. |
| Stealth | Different on purpose | Qud has none; borrowed from Cataclysm (Ruairi wants sneaking). |
| Hostiles following you across an edge | In | Qud: monsters that are very close come with you. |
| Liquids: pools, pour, fill, coat, mix | In, small set | Water, seawater, lamp oil, blood. |
| Temperature and fire | In | Qud's model: temperature, flame point, decay toward 25. |
| Electricity | Different on purpose | Lightning is System magic and works; it prefers water, as Qud's arcs do. |
| Destructible walls | In | Field walls and stone walls with AV and HP. |
| Disassembly, recipes, mods | In, deterministic | Fixed yields, no 25% learn chance; recipes come from people and kits. |
| Getting lost | Out of scope | Ruairi 17:29; a CLAUDE.md non-goal. |
| Gas, cooking, identification, depth | Not yet | Each is a milestone of its own. |

## Design calls (mine; Ruairi can overrule any of them)
1. **Archetype kits (Qud's callings).** `CreationOption` gains `equipped` and `inventory` lists. A
   shared base kit stays small: worn clothes, one torch and a waterskin of water.
   - Breaker: a cudgel and a buckler held, a padded jacket worn; in the pack, a whetstone.
   - Wildcaller: a short bow held and a quiver of 12 arrows; an oilskin cloak worn; in the pack, a
     bone whistle (a noise you can place) and a snare.
   - Artificer: a hatchet held; a leather apron worn; in the pack, a toolkit, a flask of lamp oil
     and two scrap iron. Artificers know the "sharp" mod and the torch recipe.
   - Origins keep their verbs; they gain no items in Q6.
   - The Q5 sling kit goes. Tests that need a sling give one by hand.
   - Creation's summary page lists the kit, as Qud's does.
2. **Equipment slots.** `Body.SLOTS` (from Q5) decides where an item can go. Worn items live in
   `Inventory.worn` (part -> item id). Wear and take off each cost one action.
   - An `Armor` part on a wearable gives AV to the parts it covers: a jacket covers the torso and
     both arms; a cloak the torso and back; a buckler the arm it is strapped to.
   - Our wounds are per part, so armour is too. [diff] Qud averages AV over a shared pool.
   - A severed limb drops what it wore.
3. **Weight.** Capacity is 15 x Strength, plus 15 for Pack mule. Worn and held items count.
   Over capacity you can't move but can still act, drop and fight (Qud). The status line shows
   "Carrying 34 / 60".
4. **Containers.** A `Container` part holds an inventory. Open, take and put each cost one action.
   A container can have an owner. Taking from it while the owner sees you is theft: the same
   opinion and standing hit Q4 gives an unprovoked blow, without making them hostile.
5. **Light and night.** Daylight runs 06:00 to 20:59, dusk 21:00 to 21:59, night 22:00 to 05:59.
   - Outside light, sight is capped at 4 tiles at dusk and 2 at night.
   - A lit torch lights radius 4 around whoever holds it, or around the tile it lies on. Lighting
     one takes an action, and it burns 300 turns. A lit tile is seen at full sight.
   - Night-eyed adds 2 to the cap; Night-blind takes 1 off (these Q1 traits come alive).
   - The game still starts at 07:50 in daylight, so the first hour is unchanged.
6. **Sneaking.** Borrowed from Cataclysm, without dice.
   - Sneak (C) toggles a mode in which each step takes twice as long.
   - A creature notices you only within its notice range and line of sight. That range is its sight,
     capped by the light where you stand, minus 2 while you sneak (never below 1).
   - Loud makes the sneak cut 1, not 2. A lit torch in your hand lights your own tile.
   - Attacking, firing, throwing a noise and breaking walls make noise and reveal you, as now.
   - Hover on a creature says "Notices you within 6 tiles (4 while you sneak)", and an unaware
     creature carries a "?" marker. The crit rule from Q5 ("unaware") is unchanged.
7. **Hostiles follow you.** A creature that is hunting you and stands next to you when you step off
   an edge crosses with you. It arrives next to you and acts after you.
   - Before you step, the edge hover says "The rail hound is next to you and will follow."
   - This lives in `World.companions_for_crossing` (Q5's hook).
   - World-map travel stays barred while a hostile is in sight.
8. **Liquids.** Measured in drams. Pools hold several liquids at once; a pool's properties come from
   what makes up a third or more of it.
   - Water and seawater are conductive and put out fire. Lamp oil is flammable. Blood is neither.
   - Sea and water tiles count as an endless seawater (or water) pool.
   - A tile holds 100 drams. More spills to its four neighbours in N, E, S, W order.
   - Pour (some or all of a container onto a tile you stand on or next to) and fill (from a pool or
     the sea) each cost one action. A thrown flask breaks and spills where it lands.
   - Entering a pool coats you: "wet" or "oily" for 10 turns, refreshed while you stand in it.
   - Severe bleeding leaves blood on the tile.
   - Waterskin 64 drams, flask 32 (Qud's canteen).
9. **Temperature and fire (Qud's model).**
   - Each object has a temperature, 25 by default, and a flame point: lamp oil 250, cloth and wood
     300, flesh 400, stone never.
   - Each turn an object's temperature moves toward 25 by the larger of (difference / 50) and 5.
   - A lit torch applied to a tile (an action) or thrown onto it adds 400 to what is there.
   - At or above its flame point a thing burns. A burning pool adds 150 to everything on it and to
     neighbouring flammable pools each turn, and uses 4 drams of oil a turn.
   - A burning creature takes 1 + (temperature - flame point) / 200 damage to its torso each turn,
     and 1 to each leg while it stands in a burning pool.
   - Oily raises how much heat you take by half; wet lowers it by half. Entering water puts you
     out.
   - Hover shows "Burning: 2 a turn" and a pool's "Lamp oil (24 drams): it will burn."
10. **Lightning.** A storm glass (a System relic, one charge, recharged each dawn) fires a bolt at a
    tile in sight within 6.
    - On a dry tile the bolt hits whoever stands there for 5.
    - On a conductive tile (water, seawater, the sea, or a wet creature) it runs through every
      connected conductive tile up to 12 away, hitting every creature there for 4, the user
      included. Arcs prefer liquid, as in Qud.
    - The preview lists everyone it would hit before you fire.
    - [diff] Qud's arcs come from charge and can jump at random.
11. **Walls.** Stone walls have AV 6 and 30 HP; field walls (low walls) AV 2 and 8 HP.
    - Striking a wall uses the normal penetration rule. Axes and the pick add 2 PV against walls.
    - A broken wall becomes rubble. Each blow makes noise. The grid saves its rows, so a broken wall
      stays broken.
12. **Materials, recipes and mods.** Materials are stacking items: scrap iron, timber, cloth,
    leather, System shard.
    - Take apart: each item lists its fixed yield, and the toolkit adds one of its first material.
      It is one action and the item is gone. Hover shows the yield.
    - Recipes are known by the hero: from the archetype kit, or learned in the salt rite from people
      who teach one (Cathal teaches the torch; rite cost 50). Craft is one action.
    - Mods: at most 3 on an item, each once. Sharp: +1 PV, costs 1 scrap iron, blades, axes and
      spears. Reinforced: +1 AV, costs 1 leather, armour. Both are known recipes. Hover lists mods.
    - [diff] Qud's disassembly has a 50% chance at each extra bit and a 25% chance to learn.
13. **The seal bull gate.** The East Lighthouse gains tide pools (shallow water) beside the bull's
    rocks. With no special case for the bull, it can be passed by:
    - fire: pour lamp oil where it stands or will step, and throw or apply a lit torch;
    - lightning: wait for it to stand in the pools and fire the storm glass into the water;
    - sneaking or luring: sneak past outside its notice range, or blow the whistle across the yard.
    The storm glass lies, hidden, in the lighthouse store.

## Pre-mortem
- **Night changes Q3 to Q5 behaviour.** Some tests run past 21:00 (the Q5 gate waits for dawn in
  Brockley). Night only changes who notices whom; assert that each such test still passes unedited,
  or ledger a ruling where it can't.
- **Awareness changes everywhere.** Today, in sight means aware. Keep daylight without sneaking
  exactly as now: notice range equals sight. The Q3 Church Bay replay and both gates are the proof.
- **Fire runs away.** It only spreads through flammable pools and creatures, never terrain in Q6, and
  temperature always decays. Test a pool that burns out.
- **The kit change breaks old tests.** Many tests assume rocks and a sling. Give tests what they need
  by hand through one helper; never weaken an assertion.
- **The milestone is large (13 calls).** Each task ends playable and green. The first five tasks
  (kits, weight, light, sneaking, following) are worth shipping alone if the rest slips.
- **zone.gd grows further.** New rules go in their own files; Zone only routes.
- **Old saves.** A Q5 save must load: no worn items, no temperatures, no pools. Build a Q5 fixture
  with the Q5 build itself, as Q5 did for Q4.

## Global constraints
- No randomness in rules. Iterate in insertion order, and neighbours in N, E, S, W order.
- Rules objects are never Nodes, and rules/ uses no signals. Every public rules type round-trips
  through `to_dict()`/`from_dict()` byte for byte. Q4 and Q5 saves still load.
- Content ids are stable snake_case strings, validated on load and in tests.
- Shown intents stay exactly what happens. No percentage bonuses. All characters are invented.
- Update docs/design/qud-parity.md in the same task that changes a Qud system.
- Failing tests: re-run only the failing file while fixing, and the full suite at each task's end.
- Commits use `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit`, ending with
  the Co-Authored-By and Claude-Session lines.

## Review focus (each has a test in its owning task)
1. **A burning creature walks into the sea.** It stops burning that turn and is wet. Test:
   `test_water_puts_out_fire` (Task 7).
2. **A bolt into water you stand in.** You are hit too, and the preview said so. Test:
   `test_bolt_hits_the_user_in_connected_water` (Task 8).
3. **Sneaking at night with a lit torch.** The torch lights your tile, so the sneak still cuts 2 from
   full sight, not from the night cap. Test: `test_torch_light_beats_the_night_cap` (Task 4).
4. **A follower and a chasing hound cross together.** Both arrive, no one shares a tile, and the
   hound acts after you. Test: `test_hunter_and_follower_cross_together` (Task 5).
5. **Severing an arm that wears a buckler.** The buckler drops; the arm's AV is gone. Test:
   `test_severed_arm_drops_what_it_wore` (Task 1).

---

### Task 1: Archetype kits and equipment slots
**Files:** `rules/content/creation_option.gd` (`equipped`, `inventory`); new
`rules/world/equipment.gd` (wear, take off, AV by part); `armor.gd`; `zones.gd` (base kit plus
archetype kit; KIT goes); new content (cudgel and spear already exist; add buckler, padded jacket,
oilskin cloak, leather apron, clothes, torch, waterskin, whetstone, bone whistle, snare, quiver of
arrows, toolkit); creation summary.
**Tests:** `test/rules/equipment_test.gd`:
- `test_each_archetype_starts_with_its_kit`
- `test_wear_and_take_off_use_slots`
- `test_armour_protects_the_parts_it_covers`
- `test_severed_arm_drops_what_it_wore`

### Task 2: Weight and containers
**Files:** new `rules/world/parts/container.gd`; `inventory.gd` (weight carried); `zone.gd` (open,
take, put; overburdened blocks moves); a chest in Siobhán's Boathouse and one in the lighthouse store.
**Tests:** `test/rules/carry_test.gd`:
- `test_capacity_is_fifteen_per_strength`
- `test_overburdened_cannot_move_but_can_drop`
- `test_take_and_put_in_a_chest`
- `test_taking_from_an_owned_chest_in_sight_is_theft`

### Task 3: Light and night
**Files:** new `rules/world/light.gd` (ambient by minute, lit tiles, sight caps); torch content and a
light action; traits Night-eyed and Night-blind; the view darkens unlit tiles.
**Tests:** `test/rules/light_test.gd`:
- `test_daylight_dusk_and_night_caps`
- `test_torch_lights_radius_four_and_burns_down`
- `test_night_traits_change_the_cap`

### Task 4: Sneaking
**Files:** new `rules/world/stealth.gd` (notice range); `zone.gd` (`_perceive` uses it; sneak
toggles; sneaking steps cost double); view: C key, "?" marker, hover line.
**Tests:** `test/rules/stealth_test.gd`:
- `test_daylight_without_sneaking_is_unchanged`
- `test_sneaking_cuts_notice_by_two`
- `test_loud_sneaks_worse`
- `test_torch_light_beats_the_night_cap`
- `test_sneak_past_the_seal_bull`

These must stay green, unedited: church_bay_test, q4_gate_test, q5_gate_test.

### Task 5: Hostiles follow you across edges
**Files:** `world.gd` (`companions_for_crossing` adds adjacent hunters); `zone.gd` (arrival order);
view edge hover.
**Tests:** in `test/rules/world_test.gd`:
- `test_adjacent_hunter_follows_you`
- `test_hunter_two_tiles_away_stays`
- `test_hunter_and_follower_cross_together`

### Task 6: Liquids
**Files:** new `rules/world/liquids.gd` (pools on tiles, spill, mix, properties) and
`rules/world/parts/liquid_container.gd`; liquid content (water, seawater, lamp_oil, blood);
`zone.gd` (pour, fill, entered_cell coats, thrown flask spills); bleeding leaves blood; view shows
pools and the hover line.
**Tests:** `test/rules/liquids_test.gd`:
- `test_pour_spills_past_one_hundred_drams`
- `test_fill_from_the_sea`
- `test_entering_a_pool_coats_you`
- `test_thrown_flask_spills_where_it_lands`
- `test_pool_properties_from_its_thirds`

### Task 7: Temperature and fire
**Files:** new `rules/world/parts/temperature.gd` and `rules/world/fire.gd`; torch apply and throw
lit; `turn_tick` runs heat decay and burning.
**Tests:** `test/rules/fire_test.gd`:
- `test_torch_ignites_lamp_oil`
- `test_fire_spreads_along_oil_and_burns_out`
- `test_burning_damage_by_degrees_over`
- `test_oily_catches_wet_resists`
- `test_water_puts_out_fire`

### Task 8: Lightning
**Files:** new `rules/world/lightning.gd`; storm glass content (one charge, dawn recharge); bolt
preview and action.
**Tests:** `test/rules/lightning_test.gd`:
- `test_dry_bolt_hits_one`
- `test_bolt_runs_through_connected_water`
- `test_bolt_hits_the_user_in_connected_water`
- `test_storm_glass_recharges_at_dawn`

### Task 9: Walls that break
**Files:** `tile_grid.gd` (wall HP), `combat.gd` (blows on walls), `zone.gd` (strike a wall), pick
content.
**Tests:** `test/rules/walls_test.gd`:
- `test_blows_wear_a_field_wall_to_rubble`
- `test_axes_and_picks_add_two_against_walls`
- `test_a_broken_wall_stays_broken_after_save`

### Task 10: Materials, recipes and mods
**Files:** new `rules/world/crafting.gd` and material content; `Salvage` yields on item blueprints;
`hero.gd` (known recipes); `rite.gd` (`rite_learn` teaches recipes too); take apart, craft and mod
actions; view panel.
**Tests:** `test/rules/crafting_test.gd`:
- `test_take_apart_gives_fixed_yield`
- `test_toolkit_adds_one`
- `test_learn_torch_recipe_in_the_rite_and_craft_it`
- `test_sharp_mod_adds_pv_and_caps_at_three`

### Task 11: Hooks used, Q5 saves, the East Lighthouse
**Files:** the reserved events (`heat_applied`, `entered_cell`, `coated`, `discharged`) now carry the
new systems; new fixture `test/fixtures/q5_save/` written by the Q5 build; tide pools and the
hidden storm glass at the East Lighthouse.
**Tests:** `test/rules/hooks_test.gd`, `test_q5_save_loads_into_q6`; the Q4 fixture test stays.

### Task 12: The view, the gate, docs and review
Keys and hover for wear, sneak, light, pour, fill, ignite, bolt, strike a wall, take apart, craft and
mod, and a carried-weight line.

**Gate test:** `test/rules/q6_gate_test.gd`, three runs from the same start at the East Lighthouse,
none with a rule that names the bull:
- `test_past_the_bull_by_fire` (an Artificer: lamp oil and a torch);
- `test_past_the_bull_by_lightning` (the storm glass into the tide pools);
- `test_past_the_bull_unseen` (a Wildcaller sneaking, then luring with the whistle).
The same file plays one opening run: each archetype's kit, a chest, night falling, a hound following
you across an edge, a wall broken, a torch crafted from the rite.

**Then:**
- Run the full suite; make captures and a phone clip.
- Update STATE.md, decisions.md, milestones.md and qud-parity.md.
- Get one whole-branch review; fix its Critical and Important findings test-first.
- Write the scope report and open the pull request.
