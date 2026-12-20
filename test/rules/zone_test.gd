extends GdUnitTestSuite
## Bones 1, Task 4: a zone with a world clock and Qud's energy timeline.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _zone(rows: Array, start_minute := 0) -> Zone:
	var z := Zone.new()
	z.id = "test_zone"
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.now = start_minute * Zone.TICKS_PER_TURN
	return z


func _hero(z: Zone, at: Vector2i) -> Entity:
	var h := db.blueprints.spawn("survivor", "hero")
	z.add(h, at, true)
	return h


func _legs(e: Entity) -> Body:
	return (e.get_part("Anatomy") as Anatomy).body


func _cripple(e: Entity, part_id: String) -> void:
	_legs(e).take_damage(part_id, 99)


func test_quicker_creatures_act_more_often() -> void:
	var z := _zone(["........"])
	_hero(z, Vector2i(0, 0))
	z.add(db.blueprints.spawn("rail_hound", "hound"), Vector2i(5, 0))
	# Hero delay 1000, hound delay ceil(100000/150) = 667. Both start at 0; the hero wins ties.
	# hero 0, hound 0, hound 667, hero 1000, hound 1334, hero 2000.
	assert_array(Array(z.timeline(6))).is_equal(["hero", "hound", "hound", "hero", "hound", "hero"])
	assert_int(z.delay(z.entities["hound"], Zone.ACTION_COST)).is_equal(667)


func test_step_costs_follow_move_speed_and_terrain() -> void:
	var z := _zone([".:.."])
	_hero(z, Vector2i(2, 0))
	var t: int = z.next_at["hero"]
	assert_bool(z.act({"type": "step", "to": Vector2i(3, 0)})["ok"]).is_true()
	var floor_cost: int = z.next_at["hero"] - t
	assert_int(floor_cost).is_equal(1000)
	t = z.next_at["hero"]
	assert_bool(z.act({"type": "step", "to": Vector2i(2, 0)})["ok"]).is_true()
	t = z.next_at["hero"]
	assert_bool(z.act({"type": "step", "to": Vector2i(1, 0)})["ok"]).is_true()
	assert_int(z.next_at["hero"] - t).is_equal(2 * floor_cost)
	assert_object(z.entities["hero"].pos).is_equal(Vector2i(1, 0))


func test_a_crippled_leg_makes_every_step_slower() -> void:
	var z := _zone(["........"])
	var h := _hero(z, Vector2i(0, 0))
	_cripple(h, "leg_l")
	var t: int = z.next_at["hero"]
	assert_bool(z.act({"type": "step", "to": Vector2i(1, 0)})["ok"]).is_true()
	assert_int(z.next_at["hero"] - t).is_equal(2 * z.delay(h, Zone.ACTION_COST))


func test_vetoed_action_costs_no_time() -> void:
	var z := _zone(["........"])
	var h := _hero(z, Vector2i(0, 0))
	_cripple(h, "leg_l")
	_cripple(h, "leg_r")
	var t: int = z.next_at["hero"]
	var result := z.act({"type": "step", "to": Vector2i(1, 0)})
	assert_bool(result["ok"]).is_false()
	assert_str(result["reason"]).is_equal("cannot_walk")
	assert_int(z.next_at["hero"]).is_equal(t)
	assert_int(z.deeds.entries.size()).is_equal(0)
	assert_object(h.pos).is_equal(Vector2i(0, 0))


func test_cannot_step_into_deep_water_but_can_see_over_it() -> void:
	var z := _zone([".%."])
	_hero(z, Vector2i(0, 0))
	assert_bool(z.act({"type": "step", "to": Vector2i(1, 0)})["ok"]).is_false()
	assert_bool(z.grid.can_see(Vector2i(0, 0), Vector2i(2, 0))).is_true()


func test_clock_counts_turns_into_minutes_of_the_day() -> void:
	var z := _zone(["...."], 360)
	_hero(z, Vector2i(0, 0))
	assert_int(z.minute_of_day()).is_equal(360)
	assert_bool(z.act({"type": "wait"})["ok"]).is_true()
	assert_int(z.minute_of_day()).is_equal(361)


func test_saved_zone_resumes_with_same_intents_and_order() -> void:
	var z := _zone(["#.:.....#", "#...%...#"], 360)
	_hero(z, Vector2i(1, 0))
	z.add(db.blueprints.spawn("rail_hound", "hound"), Vector2i(6, 1))
	z.add(db.blueprints.spawn("rock", "rock_0"), Vector2i(3, 1))
	z.act({"type": "step", "to": Vector2i(2, 0)})
	z.act({"type": "wait"})
	var saved := JSON.stringify(z.to_dict())
	var back := Zone.from_dict(JSON.parse_string(saved), db)
	assert_str(JSON.stringify(back.to_dict())).is_equal(saved)
	assert_array(Array(back.timeline(6))).is_equal(Array(z.timeline(6)))
	assert_str(back.current()).is_equal(z.current())
	assert_dict(back.intent_of("hound")).is_equal(z.intent_of("hound"))
	assert_bool(z.intent_of("hound").is_empty()).is_false()
	assert_int(back.minute_of_day()).is_equal(z.minute_of_day())
