extends GdUnitTestSuite
## Q1 gate: the grid rules core (docs/design/tactics.md).

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(archetype: String = "breaker", origin: String = "butcher") -> Hero:
	var made := Hero.create(db, "h", "T", origin, "ordinary", PackedStringArray(), "coppervein", archetype)
	assert_bool(made["ok"]).override_failure_message(str(made["error"])).is_true()
	return made["hero"]


## A small arena: hero at H, one enemy of the given kind at e.
func _arena(layout: Array, enemy: TacticsActor, hero: Hero = null, effects: PackedStringArray = []) -> TacticsFight:
	var grid := TileGrid.from_layout(PackedStringArray(layout))
	var fight := TacticsFight.new("arena", grid)
	var who := hero if hero != null else _hero()
	var d := who.derived(db)
	var h := TacticsActor.new("hero", "survivor", TacticsActor.TEAM_PLAYER, who.body)
	h.speed = int(d["speed"])
	h.strike = int(d["strike"])
	fight.max_energy = int(d["max_energy"])
	fight.energy_restored = int(d["restored"])
	fight.hold_value = int(d["hold"])
	fight.hero_effects = effects if not effects.is_empty() else who.effects(db)
	fight.items = {"rock": 2, "noisemaker": 1}
	fight.add_actor(h, grid.markers["H"][0])
	if enemy != null:
		fight.add_actor(enemy, grid.markers["e"][0])
	fight.start()
	return fight


func _enemy(speed: int = 4, strike: int = 2, tags: PackedStringArray = []) -> TacticsActor:
	var e := TacticsActor.new("foe", "test_foe", TacticsActor.TEAM_ENEMY, Body.humanoid(6, 3, 3))
	e.speed = speed
	e.strike = strike
	e.tags = tags
	return e


func _ok(fight: TacticsFight, action: Dictionary) -> void:
	var result := fight.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


## Stand and fight: strike the nearest adjacent enemy, else step toward it.
func _brawl(fight: TacticsFight, limit: int = 60) -> void:
	var n := 0
	while fight.outcome == TacticsFight.OUTCOME_ONGOING and n < limit:
		n += 1
		var target: TacticsActor = null
		for actor_id: String in fight.actors:
			var a: TacticsActor = fight.actors[actor_id]
			if a.team == TacticsActor.TEAM_ENEMY and a.is_alive() and (target == null or TileGrid.distance(a.pos, fight.hero().pos) < TileGrid.distance(target.pos, fight.hero().pos)):
				target = a
		if TileGrid.is_adjacent(target.pos, fight.hero().pos):
			_ok(fight, {"type": "strike", "target": target.id, "part": "torso"})
		else:
			_ok(fight, {"type": "wait"})


# --- grid ------------------------------------------------------------------------------

func test_walls_block_sight_low_walls_do_not() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["a.#.b", "a.=.b"]))
	assert_bool(grid.can_see(Vector2i(0, 0), Vector2i(4, 0))).is_false()
	assert_bool(grid.can_see(Vector2i(0, 1), Vector2i(4, 1))).is_true()
	assert_bool(grid.blocks_move(Vector2i(2, 1))).is_true()


func test_line_of_sight_is_symmetric() -> void:
	var grid := TileGrid.from_layout(PackedStringArray([
		"........", "..#.....", ".....#..", "...#....", "........",
	]))
	for ax in 8:
		for ay in 5:
			for bx in 8:
				for by in 5:
					var a := Vector2i(ax, ay)
					var b := Vector2i(bx, by)
					assert_bool(grid.can_see(a, b)).override_failure_message("%s %s" % [a, b]).is_equal(grid.can_see(b, a))


func test_paths_go_round_walls_without_cutting_corners() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["...", ".#.", "..."]))
	assert_bool(grid.can_step(Vector2i(0, 1), Vector2i(1, 0))).is_false()  # would cut the wall's corner
	var steps := grid.path(Vector2i(0, 0), Vector2i(2, 2), {})
	assert_int(steps.size()).is_equal(4)
	assert_bool(steps.has(Vector2i(1, 1))).is_false()


func test_rubble_and_water_cost_more_so_paths_avoid_them() -> void:
	var grid := TileGrid.from_layout(PackedStringArray(["....", ".::.", "...."]))
	var steps := grid.path(Vector2i(0, 1), Vector2i(3, 1), {})
	for p in steps:
		assert_str(grid.terrain(p)).is_not_equal(TileGrid.RUBBLE)


# --- time and intent --------------------------------------------------------------------

func test_faster_enemies_act_more_often() -> void:
	var fight := _arena(["H....e"], _enemy(8))
	var order := fight.timeline(6)
	assert_array(Array(order)).is_equal(["hero", "foe", "foe", "hero", "foe", "foe"])


func test_every_enemy_shows_its_next_action() -> void:
	var fight := Sites.build("platform", "t", _hero(), db)
	for actor_id: String in fight.actors:
		var a: TacticsActor = fight.actors[actor_id]
		if a.team == TacticsActor.TEAM_ENEMY:
			assert_bool(fight.intent_of(actor_id).is_empty()).is_false()
			assert_str(fight.describe_intent(actor_id)).is_not_empty()


func test_shown_melee_lands_if_you_stay() -> void:
	var fight := _arena(["He.."], _enemy(4, 2))
	assert_str(str(fight.intent_of("foe")["kind"])).is_equal("melee")
	var before := fight.hero().body.part("torso").hp
	_ok(fight, {"type": "wait"})
	assert_int(fight.hero().body.part("torso").hp).is_equal(before - 2)


func test_stepping_away_turns_the_blow_into_a_follow() -> void:
	var fight := _arena([".....", ".He..", "....."], _enemy(4, 2))
	var hp := fight.hero().body.part("torso").hp
	_ok(fight, {"type": "step", "to": Vector2i(0, 1)})
	assert_int(fight.hero().body.part("torso").hp).is_equal(hp)
	assert_bool(TileGrid.is_adjacent(fight.actors["foe"].pos, fight.hero().pos)).is_true()  # it followed


func test_ranged_attacks_hit_the_shown_tile_only() -> void:
	var fight := _arena(["H...e", "....."], _enemy(4, 2, PackedStringArray(["ranged"])))
	var it := fight.intent_of("foe")
	assert_str(str(it["kind"])).is_equal("ranged")
	assert_array(it["tiles"]).contains([Vector2i(0, 0)])
	var hp := fight.hero().body.part("torso").hp
	_ok(fight, {"type": "step", "to": Vector2i(0, 1)})
	assert_int(fight.hero().body.part("torso").hp).is_equal(hp)


func test_a_noisemaker_draws_a_sound_hunter_away() -> void:
	var fight := _arena(["H.........", "..........", ".........e"], _enemy(4, 3, PackedStringArray(["hunts_sound"])))
	_ok(fight, {"type": "throw", "item": "noisemaker", "to": Vector2i(5, 2)})
	var it := fight.intent_of("foe")
	assert_bool(bool(it["lured"])).is_true()
	assert_int(int(fight.items["noisemaker"])).is_equal(0)


func test_throws_need_a_clear_line() -> void:
	var fight := _arena(["H.#.e"], _enemy())
	assert_str(fight.act({"type": "throw", "item": "rock", "to": Vector2i(4, 0)})["reason"]).is_equal("no_clear_line")


# --- body and attributes ---------------------------------------------------------------

func test_a_crippled_leg_makes_every_step_slower() -> void:
	var fight := _arena(["H........e"], _enemy(1))
	fight.hero().body.part("leg_l").hp = 0
	fight.hero().body.part("leg_l").wounds.append("crippled")
	var t := fight.hero().next_at
	_ok(fight, {"type": "step", "to": Vector2i(1, 0)})
	assert_int(fight.hero().next_at - t).is_equal(2 * fight.delay(fight.hero()))


func test_critical_condition_then_death() -> void:
	var fight := _arena(["He"], _enemy(4, 20))
	_ok(fight, {"type": "wait"})
	assert_bool(fight.in_critical_condition()).is_true()
	assert_str(fight.outcome).is_equal(TacticsFight.OUTCOME_ONGOING)
	_ok(fight, {"type": "wait"})
	assert_str(fight.outcome).is_equal(TacticsFight.OUTCOME_DEFEAT)


func test_strength_sets_the_strike() -> void:
	var weak := _hero("breaker")
	var strong := Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker", {"str": 5})["hero"] as Hero
	assert_int(int(strong.derived(db)["strike"])).is_greater(int(weak.derived(db)["strike"]) - 1)
	assert_int(int(strong.derived(db)["strike"])).is_equal(4)


# --- archetype actions and energy ------------------------------------------------------

func test_mark_costs_energy_hits_in_sight_and_adds_to_the_next_hit() -> void:
	var caller := _hero("wildcaller", "electrician")
	var fight := _arena(["H...e"], _enemy(1, 1), caller)
	var energy := fight.energy
	_ok(fight, {"type": "mark", "target": "foe"})
	assert_int(fight.energy).is_equal(mini(fight.max_energy, energy - 4 + fight.energy_restored))
	assert_int(fight.actors["foe"].body.part("torso").hp).is_equal(5)
	assert_bool(fight.is_marked("foe")).is_true()


func test_mark_needs_sight_and_energy() -> void:
	var caller := _hero("wildcaller", "electrician")
	var fight := _arena(["H.#.e"], _enemy(1, 1), caller)
	assert_str(fight.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_in_sight")
	fight = _arena(["H...e"], _enemy(1, 1), caller)
	fight.energy = 3
	assert_str(fight.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_enough_energy")


func test_hold_takes_the_edge_off_the_next_blow() -> void:
	var fight := _arena(["He"], _enemy(4, 3))
	var hp := fight.hero().body.part("torso").hp
	_ok(fight, {"type": "hold"})
	assert_int(fight.hero().body.part("torso").hp).is_equal(hp - maxi(0, 3 - fight.hold_value))


func test_salvage_needs_a_wounded_enemy_and_adds_to_the_next_strike() -> void:
	var tinker := _hero("artificer", "electrician")
	var fight := _arena(["He"], _enemy(1, 1), tinker)
	assert_str(fight.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("nothing_to_salvage")
	_ok(fight, {"type": "strike", "target": "foe", "part": "torso"})
	_ok(fight, {"type": "salvage", "target": "foe"})
	assert_int(fight.scrap()).is_equal(1)
	assert_str(fight.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("already_salvaged")


func test_archetype_actions_need_the_archetype() -> void:
	var fight := _arena(["He"], _enemy(1, 1))  # a Breaker
	assert_str(fight.act({"type": "mark", "target": "foe"})["reason"]).is_equal("not_learned")
	assert_str(fight.act({"type": "salvage", "target": "foe"})["reason"]).is_equal("not_learned")


# --- sites -----------------------------------------------------------------------------

func test_a_breaker_wins_the_platform_by_standing_and_fighting() -> void:
	var fight := Sites.build("platform", "t", _hero(), db)
	_brawl(fight)
	assert_str(fight.outcome).is_equal(TacticsFight.OUTCOME_VICTORY)
	assert_int(fight.deeds.of_type("killed").size()).is_equal(2)


func test_the_same_trace_replays_identically() -> void:
	var a := Sites.build("platform", "t", _hero(), db)
	var b := Sites.build("platform", "t", _hero(), db)
	_brawl(a)
	_brawl(b)
	assert_int(a.deeds.entries.size()).is_equal(b.deeds.entries.size())
	for i in a.deeds.entries.size():
		assert_dict(a.deeds.entries[i]).is_equal(b.deeds.entries[i])


func test_the_lighthouse_seal_bull_can_be_lured_and_beaten() -> void:
	var fight := Sites.build("east_light", "t", _hero(), db)
	_ok(fight, {"type": "throw", "item": "noisemaker", "to": Vector2i(4, 5)})
	assert_bool(bool(fight.intent_of("seal_bull")["lured"])).is_true()
	_brawl(fight, 120)
	assert_str(fight.outcome).is_equal(TacticsFight.OUTCOME_VICTORY)
