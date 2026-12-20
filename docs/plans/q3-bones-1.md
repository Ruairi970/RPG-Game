# Q3 Bones 1: entities and one living zone. Implementation plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or
> superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Replace the Q1 fight core with a Qud-style entity, part, blueprint and event engine. Run it
in one living zone, Church Bay on Rathlin: an islander keeps a schedule, a beast roams, and every
number explains itself.

**Architecture:**
- Rules objects are `Entity` (RefCounted) bags of `Part`s, built from `BlueprintDef` Resources with
  inheritance. They talk through `GameEvent`s dispatched in a fixed order, and any part can veto.
- A `Zone` owns the grid, the entities in its cells, the world clock and an energy timeline (Qud's
  quickness and move speed, with no jitter).
- The Q1 grid, line of sight and paths are kept. TacticsFight, TacticsActor and Sites are ported onto
  the new core, then deleted. The isometric view reads a Zone.

**Tech stack:** Godot 4.7.1, typed GDScript, GdUnit4 6.2.3 (vendored), headless tests through
`GODOT_BIN=/tmp/godot/Godot_v4.7.1-stable_linux.x86_64 scripts/test.sh`.

**Spec:** docs/superpowers/specs/2026-12-20-qud-bones-design.md (approved by Ruairi 2026-12-20 03:14,
"Approve, with Qud's mix"). Research: docs/research/caves-of-qud-deep-dive.md (sections 2, 3, 4, 6, 10).

## Global constraints
- No randomness in rules. Where order matters, iterate dictionaries in insertion order. The hero wins
  ties, then arrival order.
- Rules objects are never Nodes, and no Godot signals are used in rules/.
- Every public rules type has `to_dict()` and `static from_dict()`. `JSON.stringify(x.to_dict())` must
  be byte-identical after a round trip.
- Content ids are stable lowercase snake_case strings, validated on load. Unknown ids fail tests.
- No dice-roll hits. Every enemy shows its next action, and the shown action is exactly what happens.
- No percentage bonuses. No Darkest Dungeon or macabre names. All characters are invented.
- Run one test file while fixing a failure. Run the full suite at the end of each task.
- Commits use `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit` and end with
  the Co-Authored-By and Claude-Session lines.

## Review focus (the failure modes no task's happy path covers; each has a test in its owning task)
1. **Saving mid-turn.** A zone saved while an enemy intent is shown must reload with the same intent and
   the same next actor. Test: `test_saved_zone_resumes_with_same_intents_and_order` (Task 4).
2. **Blueprint inheritance problems.** A cycle, a missing parent or an unknown part type must be a load
   error, not a crash. Test: `test_bad_blueprints_are_reported_not_crashed` (Task 2).
3. **A vetoed action costs nothing.** If a part vetoes an action (a crippled body can't walk), the
   timeline must not advance and no deed is recorded. Test: `test_vetoed_action_costs_no_time` (Task 4).
4. **Throwing at an empty or blocked tile.** The item must land on the last open tile of the line, not
   vanish. Test: `test_thrown_item_lands_before_a_wall` (Task 6).
5. **An islander whose scheduled tile is occupied or unreachable.** They wait one action and show
   "Waits", instead of freezing the timeline. Test: `test_blocked_schedule_waits_and_shows_it` (Task 8).

---

### Task 1: Entity, Part and GameEvent core

**Files:**
- Create: `rules/world/entity.gd`, `rules/world/part.gd`, `rules/world/game_event.gd`,
  `rules/world/part_registry.gd`
- Test: `test/rules/entity_test.gd`

**Interfaces (produces):**
- `class_name GameEvent extends RefCounted`:
  - `var id: StringName`;
  - `var data: Dictionary`;
  - `var vetoed := false`;
  - `var reason := ""`;
  - `func veto(why: String) -> void`.
- `class_name Part extends RefCounted`:
  - `var entity: Entity`;
  - `const TYPE := ""` (each subclass sets its registry name);
  - `func wants(event_id: StringName) -> bool` (default false);
  - `func handle(ev: GameEvent) -> void` (call `ev.veto()` to stop);
  - `func to_dict() -> Dictionary`;
  - `func load_dict(d: Dictionary) -> void`;
  - `func apply_params(params: Dictionary) -> void` (fills fields from blueprint params; the default
    sets matching vars).
- `class_name Entity extends RefCounted`:
  - `var id: String`;
  - `var blueprint: String`;
  - `var pos := Vector2i(-1, -1)`;
  - `var parts: Array[Part]`;
  - `func add_part(p: Part) -> Part`;
  - `func get_part(type: String) -> Part` (null if absent);
  - `func has_part(type: String) -> bool`;
  - `func fire(ev: GameEvent) -> GameEvent`: parts in insertion order, and it stops at the first veto;
  - `func to_dict() -> Dictionary`;
  - `static func from_dict(d: Dictionary) -> Entity`.
- `class_name PartRegistry extends RefCounted`:
  - `static func create(type: String) -> Part` (null if unknown);
  - `static func types() -> PackedStringArray`.
  - The registry is a const Dictionary of type name to script, extended by each later task.

- [ ] **Step 1: Write the failing tests** in `test/rules/entity_test.gd`. Use two test-only parts
  defined in the test file as inner classes: `Counter`, which counts the `ping` events it handles, and
  `Gate`, which vetoes `ping` when `closed`.
  - `test_fire_visits_parts_in_insertion_order`: two Counters both see one `ping`. The order is recorded
    in `ev.data["seen"]` as `["a", "b"]`.
  - `test_a_veto_stops_later_parts`: with Gate (closed) before a Counter, the Counter's count stays 0,
    `ev.vetoed` is true and `ev.reason == "closed"`.
  - `test_entity_round_trips_byte_for_byte`: an entity with a registered part survives `to_dict`,
    then `from_dict`, then `to_dict` with an identical `JSON.stringify` result.
- [ ] **Step 2: Run** `./addons/gdUnit4/runtest.sh --godot_binary $G --headless --ignoreHeadlessMode -a res://test/rules/entity_test.gd`.
  Expected: FAIL (`Entity` not found).
- [ ] **Step 3: Implement** the four files. `Entity.from_dict` rebuilds parts through
  `PartRegistry.create(d["parts"][i]["type"])` and then `load_dict`. Run `$G --headless --path . --import`.
- [ ] **Step 4: Run the test file.** Expected: 3 passed.
- [ ] **Step 5: Commit** "Entity, part and event core".

### Task 2: Blueprints with inheritance

**Files:**
- Create: `rules/world/blueprint_def.gd`, `rules/world/blueprints.gd`
- Create: `content/blueprints/` (base_object.tres, base_creature.tres, base_item.tres, then one per
  concrete thing as tasks add them)
- Modify: `rules/content/content_db.gd` (load blueprints in `load_default()`, append their errors)
- Test: `test/rules/blueprint_test.gd`

**Interfaces:**
- `class_name BlueprintDef extends Resource`, with these exports:
  - `id: String`;
  - `inherits: String` (empty for a root);
  - `abstract: bool`;
  - `display_name: String`;
  - `parts: Array[Dictionary]`, each `{"type": String, "params": Dictionary}`;
  - `tags: PackedStringArray`.
- `class_name Blueprints extends RefCounted`:
  - `var defs: Dictionary` (id to BlueprintDef);
  - `var errors: PackedStringArray`;
  - `func load_dir(path: String) -> void`;
  - `func resolved(id: String) -> Dictionary` (returns `{"parts": {type: params}, "tags": [...], "display_name": ...}`
    after merging parents first, with a child's params overriding the parent's per key);
  - `func spawn(id: String, entity_id: String) -> Entity`.
- `ContentDB.blueprints: Blueprints`.

- [ ] **Step 1: Write the failing tests:**
  - `test_child_inherits_and_overrides_params`: with `rail_hound` inheriting `base_creature`,
    `resolved("rail_hound")["parts"]["Physics"]["solid"] == true` (inherited), and the hound's own
    `Speed` params win.
  - `test_abstract_blueprints_cannot_spawn`: `spawn("base_creature", "x") == null`, and an error is
    recorded.
  - `test_bad_blueprints_are_reported_not_crashed`: an in-memory def with `inherits = "missing"`, a
    two-def cycle and a part type `"Nope"` each add one line to `errors`, and `resolved()` returns `{}`
    for them.
  - `test_shipped_blueprints_are_valid`: `ContentDB.load_default().blueprints.errors` is empty.
- [ ] **Step 2: Run** the file. Expected: FAIL.
- [ ] **Step 3: Implement.** Resolve depth-first with a visiting set to catch cycles. Validate part types
  against `PartRegistry.types()`. Ship `base_object`, `base_creature` and `base_item` (abstract);
  their parts come in Task 3.
- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit** "Blueprints with inheritance and validation".

### Task 3: First parts: what a thing is, its body, its armour and weapon

**Files:**
- Create in `rules/world/parts/`:
  - `render.gd` (`Render`: `sprite: String`, `name: String`);
  - `description.gd` (`Description`: `text: String`);
  - `physics.gd` (`Physics`: `solid: bool`, `weight: int`, `throw_damage: int = 0`,
    `noisy_on_land: bool = false`);
  - `anatomy.gd` (`Anatomy`: `shape: String`, `sizes: Dictionary`, `body: Body`, built from
    shape and sizes);
  - `armor.gd` (`Armor`: `av: Dictionary` part id to int, and `"*"` as the default);
  - `melee_weapon.gd` (`MeleeWeapon`: `damage: int`, `pv: int`, `max_pv: int`, `rider: String`,
    where rider is one of `"" | "bleed" | "sever" | "daze"` and is stored only in Bones 1);
  - `speed.gd` (`Speed`: `quickness: int = 100`, `move_speed: int = 100`);
  - `inventory.gd` (`Inventory`: `items: Array[String]`, entity ids).
- Modify: `rules/body/body.gd`. Add `static func from_shape(shape: String, sizes: Dictionary) -> Body`
  with these shapes:
  - `humanoid`: existing parts;
  - `quadruped`: `head`, `torso`, `leg_fl`, `leg_fr`, `leg_bl`, `leg_br`;
  - `pinniped`: `head`, `torso`, `flipper_l`, `flipper_r`, `tail`.

  Sizes keys are `torso`, `head` and `limb`. `can_walk()` counts parts whose id starts with `leg` or
  `flipper` as mobility parts.
- Modify: `rules/world/part_registry.gd` (register all of the above).
- Create blueprints:
  - `survivor`;
  - `rail_hound`: quadruped 4/3/3, Speed quickness 150, MeleeWeapon damage 1 pv 1;
  - `seal_bull`: pinniped 6/4/4, quickness 50, damage 3 pv 2, Armor `{"*": 1}`;
  - `rock`: Physics weight 1, throw_damage 1;
  - `noisemaker`: Physics weight 1, noisy_on_land;
  - `foghorn`: Physics solid, weight 50;
  - `islander`: humanoid 8/4/4;
  - `system_ram`: quadruped 6/4/4, quickness 100, damage 2 pv 2, Armor `{"head": 2}`.
- Test: `test/rules/parts_test.gd`

- [ ] **Step 1: Write the failing tests:**
  - `test_shapes_build_the_right_parts`: quadruped has 6 parts and pinniped 5, with ids as listed.
  - `test_a_seal_with_crippled_flippers_cannot_move`.
  - `test_armor_answers_per_part_with_a_default`: `Armor.av_for("head") == 2`, and
    `av_for("torso") == 0` for the ram.
  - `test_spawned_hound_has_body_speed_and_weapon`: QN 150, `MeleeWeapon.damage == 1`, 6 parts.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement.** `Anatomy.load_dict` restores `body` with `Body.from_dict`.
  `Armor.av_for(part_id: String) -> int`.
- [ ] **Step 4: Run** this file and `test/rules/blueprint_test.gd`. Expected: pass.
- [ ] **Step 5: Commit** "Parts for bodies, armour, weapons, speed and items".

### Task 4: Zone, clock and the energy timeline

**Files:**
- Create: `rules/world/zone.gd`
- Modify: `rules/tactics/tile_grid.gd`. Add `"%": DEEP_WATER` (`"deep_water"`), which blocks movement
  but not sight.
- Test: `test/rules/zone_test.gd`

**Interfaces:**
- `class_name Zone extends RefCounted`.
- Constants:
  - `TICKS_PER_TURN := 1000`;
  - `TURNS_PER_DAY := 1440`;
  - `ACTION_COST := 1000`;
  - `STEP_COST_BASE := 100000` (a step costs `STEP_COST_BASE / move_speed`, then times the terrain's
    `enter_cost`, then times 2 if any mobility part is crippled).
- State:
  - `var id: String`;
  - `var grid: TileGrid`;
  - `var entities: Dictionary` (id to Entity, in insertion order);
  - `var hero_id: String`;
  - `var now := 0` (ticks);
  - `var next_at: Dictionary` (entity id to ticks);
  - `var arrival: Dictionary` (entity id to int);
  - `var deeds: DeedLog`.
- Methods:
  - `func add(e: Entity, at: Vector2i, is_hero := false) -> bool`;
  - `func at(p: Vector2i) -> PackedStringArray` (ids on a tile, in insertion order);
  - `func blocker(p: Vector2i) -> String` (the first solid entity id, or "");
  - `func actors() -> PackedStringArray` (alive entities with Anatomy and Speed);
  - `func delay(e: Entity, cost: int) -> int`, which is `ceil(cost * 100 / quickness)` ticks;
  - `func current() -> String`;
  - `func timeline(count := 6) -> PackedStringArray`;
  - `func minute_of_day() -> int`, which is `(now / TICKS_PER_TURN) % TURNS_PER_DAY`;
  - `func act(action: Dictionary) -> Dictionary` (hero only; this task handles `step` and `wait`);
  - `func to_dict() -> Dictionary`;
  - `static func from_dict(d: Dictionary, db: ContentDB) -> Zone`.
- Before a hero action, `act` fires `GameEvent(&"before_action", {"action": ...})` on the hero. A veto
  returns `{"ok": false, "reason": ev.reason}`, spends no time and records no deed. Anatomy vetoes
  `step` with `"cannot_walk"`.

- [ ] **Step 1: Write the failing tests:**
  - `test_quicker_creatures_act_more_often`: QN 150 against the hero's 100 over 6 entries of
    `timeline()` gives 3 for the hound and 3 for the hero, in a fixed order. Write the exact expected
    array in the test, computed by hand.
  - `test_step_costs_follow_move_speed_and_terrain`: rubble doubles `next_at`.
  - `test_a_crippled_leg_makes_every_step_slower`: ported from tactics_test.
  - `test_vetoed_action_costs_no_time`: with legs crippled, `act(step)` gives `ok == false`,
    `reason == "cannot_walk"`, an unchanged `next_at`, and a deeds count of 0.
  - `test_clock_counts_turns_into_minutes_of_the_day`: a zone created at minute 360 reads 361 after
    one hero wait.
  - `test_saved_zone_resumes_with_same_intents_and_order`: save after two actions. The reloaded
    `timeline()` and `to_dict()` stringify identically. (Intents join this test in Task 5; for now
    compare the timeline and `to_dict`.)
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** `zone.gd`. `quickness` is read from the `Speed` part. A Q1 hero speed of
  `s` maps to `quickness = 25 * s`, so the default derived speed 4 gives QN 100. Log this mapping in
  docs/decisions.md.
- [ ] **Step 4: Run** the zone tests and `test/rules/tactics_test.gd`, which is still on TacticsFight.
  Expected: pass.
- [ ] **Step 5: Commit** "Zone with a Qud-style energy timeline and world clock".

### Task 5: Brains, factions, intents and melee with armour

**Files:**
- Create in `rules/world/parts/`:
  - `brain.gd` (`Brain`: `faction: String`, `temperament: String` of
    `"aggressive" | "neutral" | "docile"`, `tags: PackedStringArray`, `aim_parts: PackedStringArray`,
    `feelings: Dictionary` entity id to int from -100 to 100, `intent: Dictionary`, `attacks_made: int`);
  - `critical_condition.gd` (`CriticalCondition`, on the hero only: it turns a killing blow to a vital
    part into hp 1 plus the `critical` wound, once).
- Create: `rules/world/factions.gd`:
  - `const RELATIONS := {"beasts": {"player": -100, "islanders": -100}, "islanders": {"player": 0}}`;
  - `static func hostile(zone: Zone, a: Entity, b: Entity) -> bool`. Feelings override the faction
    relation. An aggressive temperament makes a relation of 0 or less hostile; neutral makes only
    -50 or less hostile; docile is never hostile.
- Create: `rules/world/combat.gd`:
  - `static func penetrations(pv: int, av: int) -> int`, which is
    `clampi(1 + floori((pv - av) / 3.0), 0, 3)`;
  - `static func strike(zone: Zone, attacker: Entity, victim: Entity, part: String, bonus: int) -> Dictionary`,
    returning `{"part", "pens", "damage"}`. Damage is `pens * weapon.damage`, plus `bonus` if pens
    is above 0.
  - The weapon is the attacker's MeleeWeapon, or the fists from `Hero.derived()`: damage `strike`,
    pv 1, max_pv 3.
  - `static func explain(zone: Zone, attacker: Entity, victim: Entity, part: String) -> String`, for
    example `"Spring-steel blade: PV 4 against head AV 2: 1 hit of 3 damage"`.
- Modify `zone.gd`:
  - plan intents for every non-hero actor after it acts, and after each hero action re-plan move
    intents, as in Q1;
  - the intent kinds are `melee {target, part, damage}`, `move {goal, step, lured}`, `flee {step}`
    and `wait`;
  - add `func intent_of(id) -> Dictionary` and `func describe_intent(id) -> String`, keeping the Q1
    wording and adding `"Flees toward home."`;
  - add hero `strike {target, part}`;
  - deeds as in Q1: `hero_struck`, `enemy_struck`, `killed` and `critical`;
  - death drops the entity's inventory items onto its tile.
- Modify `zone.gd` `to_dict`: include intents (inside Brain) and marks. Then extend
  `test_saved_zone_resumes_with_same_intents_and_order` to compare intents.
- Test: `test/rules/zone_combat_test.gd`. It ports these Q1 tests under the same names:
  - `test_every_enemy_shows_its_next_action`;
  - `test_shown_melee_lands_if_you_stay`;
  - `test_stepping_away_turns_the_blow_into_a_follow`;
  - `test_critical_condition_then_death`;
  - `test_strength_sets_the_strike`.

  New tests:
  - `test_penetrations_by_band`: `penetrations(1,0)==1`, `(0,0)==1`, `(-1,0)==0`, `(3,0)==2`,
    `(6,0)==3` and `(9,0)==3`.
  - `test_armor_turns_a_blow_aside`: striking the ram's head (AV 2) with fists (PV 1) gives 0 damage,
    and the deed records `pens: 0`.
  - `test_islanders_are_not_hostile_until_you_hurt_one`: striking an islander drops their feeling
    for the hero to -100, and they turn hostile.
  - `test_beasts_attack_islanders_too`: a ram next to an islander shows a melee intent at the
    islander.

- [ ] **Step 1: Write the failing tests** (above).
- [ ] **Step 2: Run** `test/rules/zone_combat_test.gd`. Expected: FAIL.
- [ ] **Step 3: Implement.** Choose a target as the nearest hostile actor in sight (by distance, then
  insertion order). With no hostile in sight, the intent comes from the schedule (Task 8) or is `wait`.
- [ ] **Step 4: Run** the zone tests and the entity, blueprint and parts tests. Expected: pass.
- [ ] **Step 5: Commit** "Brains, factions, intents and armour that turns blows".

### Task 6: Throw anything, noise and ranged attacks

**Files:**
- Modify `zone.gd`:
  - hero `throw {item, to}`: the item is an entity id from the hero's Inventory, and anything with
    Physics, `weight <= 5` and not solid can be thrown;
  - range is 5 (`THROW_RANGE`), along `grid.line_between`; it lands on the target tile, or on the last
    open tile before a wall or a solid blocker;
  - an actor on the landing tile takes `throw_damage` on its head;
  - `noisy_on_land` calls `_noise(tile)` (Q1 lure rules); the item stays on the tile.
- Modify `zone.gd`: add hero `pick_up {item}` from the hero's tile or an adjacent tile, costing
  ACTION_COST.
- Add the `ranged` intent for Brains with the tag `ranged`, as in Q1.
- Test: `test/rules/zone_items_test.gd`. It ports these Q1 tests under the same names:
  - `test_a_noisemaker_draws_a_sound_hunter_away`;
  - `test_throws_need_a_clear_line`;
  - `test_ranged_attacks_hit_the_shown_tile_only`.

  New tests:
  - `test_thrown_item_lands_before_a_wall`;
  - `test_thrown_rock_can_be_picked_up_again`;
  - `test_anything_light_can_be_thrown_heavy_things_cannot` (the foghorn is refused with
    `"too_heavy"`).
- Steps 1-5 as above. Commit "Throw anything; noise and ranged intents on the new core".

### Task 7: System powers (Mark, Hold, Salvage) as a part

**Files:**
- Create `rules/world/parts/system_powers.gd`. `SystemPowers` holds:
  - `energy`, `max_energy`, `restored`, `max_cast` and `hold_value`, from `Hero.derived()`;
  - `verbs: PackedStringArray`, from `Hero.effects()` entries `verb:*`;
  - `marks: Dictionary`, `scrap: int`, `salvaged: Dictionary` and `hold: int`.

  It handles the `before_action` event for `mark`, `hold` and `salvage`, vetoing with the Q1 reasons:
  `not_learned`, `not_in_sight`, `not_enough_energy`, `too_costly_for_your_soul`, `out_of_reach`,
  `already_salvaged` and `nothing_to_salvage`. Costs stay `{"mark": 4, "hold": 3, "salvage": 2}`.
  Energy restores when the hero's turn comes round, as in Q1.
- Modify `zone.gd`. It asks the hero's SystemPowers for strike `bonus` (a mark gives +2, scrap gives
  +2) and for the hold reduction when hit.
- Test: `test/rules/zone_powers_test.gd`. It ports these Q1 tests under the same names:
  - `test_mark_costs_energy_hits_in_sight_and_adds_to_the_next_hit`;
  - `test_mark_needs_sight_and_energy`;
  - `test_hold_takes_the_edge_off_the_next_blow`;
  - `test_salvage_needs_a_wounded_enemy_and_adds_to_the_next_strike`;
  - `test_archetype_actions_need_the_archetype`.
- Steps 1-5. Commit "System powers as a part".

### Task 8: Schedules, fleeing and Church Bay

**Files:**
- Create `rules/world/parts/schedule.gd`. `Schedule` holds:
  - `home: Vector2i`;
  - `entries: Array[Dictionary]`, each `{"from": minute, "at": Vector2i, "activity": String}` and
    sorted by `from`;
  - `func entry_at(minute: int) -> Dictionary`, the last entry at or before that minute, wrapping
    round midnight.
- Modify the Brain planning in `zone.gd`:
  - With a hostile in sight, a Brain tagged `flees` gets a `flee` intent: one step along the path to
    `home`, or away from the threat if already home.
  - Otherwise, the intent is a `move` toward the schedule's `at`. Once there, the intent is `wait`
    with `activity` stored for hover.
  - If the step is blocked, the intent is `wait` and `describe_intent` says
    `"Waits: the way is blocked."`.
- Create `rules/world/zones.gd`: `class_name Zones` with
  `const LAYOUTS := {"church_bay": [...], "platform": [...], "east_light": [...]}` and
  `const MARKERS := {"H": "survivor", "h": "rail_hound", "s": "seal_bull", "f": "foghorn", "i": "islander", "r": "system_ram", "o": "rock"}`.
  Add `static func build(zone_id: String, hero: Hero, db: ContentDB, start_minute := 480) -> Zone`.
  Port the platform and east_light layouts unchanged from `rules/tactics/sites.gd`.
- Church Bay layout: 32 by 20. Sea (`%`) runs along the south and west edges, with a slip of `.`
  running into it. Six cottage blocks (`#`) with doorways. A low harbour wall (`=`) and rubble.
- Cathal, the islander, lives at a cottage doorway and keeps this schedule:
  - 06:00, the slip, "mending nets";
  - 12:00, the low wall, "eating";
  - 18:00, home, "resting".
- One `system_ram` starts at the north-east field, with temperament aggressive, faction beasts and
  the tag `wanders` (no movement until something hostile is in sight). The hero starts at the slip.
- Every person and creature in the zone is invented.
- Test: `test/rules/church_bay_test.gd`:
  - `test_cathal_walks_to_the_slip_in_the_morning`: from 05:58, after 30 hero waits he is on the slip
    tile and his intent `activity == "mending nets"`.
  - `test_cathal_flees_home_when_the_ram_sees_him`: place the ram 3 tiles from Cathal with a clear
    line. His intent is `flee`, and it shows `"Flees toward home."`.
  - `test_blocked_schedule_waits_and_shows_it`.
  - `test_church_bay_layout_is_valid`: 32x20; every marker is known; the hero, Cathal and the ram are
    placed.
  - `test_the_same_actions_replay_identically`: two zones built the same way and given the same 40
    actions produce equal `JSON.stringify(to_dict())`.
- Steps 1-5. Commit "Schedules, fleeing and a living Church Bay".

### Task 9: Experience from Qud's mix (creatures and first visits)

**Files:**
- Modify `rules/hero/hero.gd`:
  - `const KILL_XP_PER_LEVEL := 5`;
  - `const FIRST_VISIT_XP := 25`;
  - `func kill_xp(creature_level: int) -> int`, which is
    `KILL_XP_PER_LEVEL * maxi(0, creature_level - level + 3)`;
  - `var visited: PackedStringArray`;
  - `func visit(zone_id: String) -> int`, which pays once per zone and returns the XP gained.
- Modify `Brain`: add `level: int = 1` (from blueprint params). The `killed` deed with
  `credit == player` calls `hero.gain_xp(hero.kill_xp(level), db)`.
- Modify `Zones.build`: call `hero.visit(zone_id)`.
- Save: `visited` goes into `Hero.to_dict` and `from_dict` (default `[]`).
- Modify `docs/design/progression.md` and the CLAUDE.md "Growth layers" sentence: levels come from
  Qud's mix (creatures by level gap, quests, first visits and secrets), 100 XP a level, cap 12. Quests
  and secrets arrive in Bones 2.
- Test: add to `test/rules/progression_test.gd`:
  - `test_creatures_far_below_you_pay_nothing`: at hero level 5, `kill_xp(2) == 0` and
    `kill_xp(5) == 15`.
  - `test_first_visit_pays_once_even_after_reload`: visit, then save the hero and reload, then visit
    again gives 0.
- Steps 1-5. Commit "Experience from creatures and first visits".

### Task 10: The isometric view reads a Zone, then the Q1 core is removed

**Files:**
- Modify `game/iso/iso_fight_view.gd`, renamed with `git mv` to `game/iso/iso_zone_view.gd`, and
  `scenes/iso_fight.tscn`, renamed to `scenes/iso_zone.tscn`. Update `run/main_scene` in
  project.godot.
  - `var zone: Zone` replaces `fight`.
  - Entities are drawn by their `Render.sprite`. Add placeholder sprites `islander` and `system_ram`
    to `pixel_sprites.gd`, grounded and not cartoony.
  - Aim keys 1-6 index the target's own part list (`Anatomy.body.parts.keys()`). The aim label names
    the part.
  - Hover text adds: QN and MS; the faction and attitude toward you ("Islander: wary"); the current
    activity; the combat line from `Combat.explain` for the aimed part; and the item list on a tile.
  - Remove the "A fight starts" line. Show the clock ("06:12") in the status block.
  - Default `--zone=church_bay`. `--zone=platform` and `--zone=east_light` still work.
    `--site=` stays as an alias.
- Modify `test/game/iso_view_test.gd`:
  - port the 4 tests to the zone view;
  - add `test_hover_explains_armour_and_hits` (hovering the ram includes "AV" and "hit");
  - add `test_hover_names_an_islanders_activity`.
- Delete `rules/tactics/tactics_fight.gd`, `tactics_actor.gd`, `sites.gd` (with their .uid files) and
  `test/rules/tactics_test.gd`, once every ported test passes. The grid tests
  (`test_walls_block_sight_low_walls_do_not`, `test_line_of_sight_is_symmetric`,
  `test_paths_go_round_walls_without_cutting_corners` and
  `test_rubble_and_water_cost_more_so_paths_avoid_them`) move to `test/rules/tile_grid_test.gd`.
  `test_a_breaker_wins_the_platform_by_standing_and_fighting` moves to `zone_combat_test.gd`.
- Evidence: capture `docs/evidence/q3/church_bay_morning.png` (Cathal at the slip) and
  `church_bay_ram.png` (the ram's intent and Cathal fleeing). Use the xvfb command in
  docs/evidence/q2/notes.md, and write notes.md labelling them as automated captures.
- [ ] Run the full suite: `GODOT_BIN=$G scripts/test.sh`. Expected: 0 failures, and the count is
  written into STATE.md.
- [ ] Update `docs/STATE.md`, `docs/design/milestones.md` (the Q3 to Q8 table from the spec) and
  `docs/decisions.md`.
- [ ] Commit "The isometric view runs on the zone; the Q1 fight core is removed".

### Task 11: Review and verification
- [ ] Run the `/engineering-code-review` command inline on the branch diff and fix what it finds.
- [ ] Dispatch the `engineering-verify-implementation` agent once (the third of four consults this
  milestone), giving it the spec path, this plan and the pillars, and asking for a verdict plus at
  most 5 recommendations. Fix what is real.
- [ ] Run `/scope-guardian-scope-report` inline and save the output to `docs/plans/q3-scope-report.md`.
- [ ] Push. Open the PR, or add to the open one if it is still unmerged, and post the result to Ruairi
  with the captures. Ruairi walks Church Bay and judges it; agents can't judge fun.
