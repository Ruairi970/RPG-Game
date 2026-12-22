extends GdUnitTestSuite
## Q6 Task 9: walls that break (Caves of Qud's walls take blows). Stone walls have AV 6 and 30 HP,
## field walls (low walls) AV 2 and 8 HP. A blow on a wall uses the penetration rule; axes and
## picks add 2 PV against walls. A broken wall becomes rubble, each blow makes noise, and the
## damage keeps in a save.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func _ok(z: Zone, action: Dictionary) -> void:
	var result := z.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()


func _wield(z: Zone, blueprint: String) -> void:
	_ok(z, {"type": "wield", "item": TestKit.hand(z, [blueprint])[0]})


func test_blows_wear_a_field_wall_to_rubble() -> void:
	var z := _zone(["H=.....", "......."])
	var wall := Vector2i(1, 0)
	z.add(db.blueprints.spawn("stone_warden", "warden"), Vector2i(6, 1))  # hunts by sound
	# Bare fists (PV 1) won't dent a field wall (AV 2): the blow is refused, no turn lost.
	assert_str(str(z.act({"type": "smash", "to": wall})["reason"])).is_equal("wont_dent")
	_wield(z, "cudgel")  # PV 2, 2 damage: one penetration
	var blow := Walls.preview(z, z.hero(), wall)
	assert_int(int(blow["av"])).is_equal(2)
	assert_int(int(blow["damage"])).is_equal(2)
	assert_int(int(blow["hp"])).is_equal(8)
	for i in 3:
		_ok(z, {"type": "smash", "to": wall})
	assert_int(Walls.hp(z, wall)).is_equal(2)
	assert_str(z.grid.terrain(wall)).is_equal(TileGrid.LOW_WALL)
	assert_object(z.lure).is_equal(wall)  # each blow is heard
	z.entities.erase("warden")
	_ok(z, {"type": "smash", "to": wall})
	assert_str(z.grid.terrain(wall)).is_equal(TileGrid.RUBBLE)
	assert_bool(z.grid.can_step(z.hero().pos, wall)).is_true()
	# Only walls beside you, and only walls.
	assert_str(str(z.act({"type": "smash", "to": Vector2i(2, 1)})["reason"])).is_equal("not_a_wall")


func test_axes_and_picks_add_two_against_walls() -> void:
	var z := _zone(["H#=", "..."])
	_wield(z, "hatchet")  # PV 2 + 2 against walls
	var field := Walls.preview(z, z.hero(), Vector2i(1, 1) + Vector2i(1, -1))
	assert_int(int(field["pv"])).is_equal(4)
	# A hatchet still won't dent stone (AV 6)...
	var stone := Walls.preview(z, z.hero(), Vector2i(1, 0))
	assert_int(int(stone["pens"])).is_equal(0)
	assert_str(str(z.act({"type": "smash", "to": Vector2i(1, 0)})["reason"])).is_equal("wont_dent")
	# ...but a pick (PV 4 + 2) does: 30 HP at 3 a blow.
	_wield(z, "pick")
	stone = Walls.preview(z, z.hero(), Vector2i(1, 0))
	assert_int(int(stone["pv"])).is_equal(6)
	assert_int(int(stone["damage"])).is_equal(3)
	assert_int(int(stone["hp"])).is_equal(30)
	assert_str(Walls.explain(z, z.hero(), Vector2i(1, 0))).is_equal("Your pick: PV 6 against AV 6, 3 a blow; the wall has 30 of 30 left (10 blows).")
	# A cudgel gets no bonus.
	_wield(z, "cudgel")
	assert_int(int(Walls.preview(z, z.hero(), Vector2i(1, 1) + Vector2i(1, -1))["pv"])).is_equal(2)


func test_a_broken_wall_stays_broken_after_save() -> void:
	var z := _zone(["H=", "=."])
	_wield(z, "hatchet")
	for i in 3:
		_ok(z, {"type": "smash", "to": Vector2i(1, 0)})
	assert_str(z.grid.terrain(Vector2i(1, 0))).is_equal(TileGrid.RUBBLE)
	_ok(z, {"type": "smash", "to": Vector2i(0, 1)})
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	assert_str(back.grid.terrain(Vector2i(1, 0))).is_equal(TileGrid.RUBBLE)
	assert_int(Walls.hp(back, Vector2i(0, 1))).is_equal(5)
