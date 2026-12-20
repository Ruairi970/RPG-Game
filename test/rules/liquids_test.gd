extends GdUnitTestSuite
## Q6 Task 6: liquids (Caves of Qud), a small set: water, seawater, lamp oil and blood, in drams.
## A tile holds 100; more spills to its neighbours north, east, south, west. Pools coat whoever
## enters them. A pool's properties come from whatever makes up a third or more of it.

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


func test_pour_spills_past_one_hundred_drams() -> void:
	var z := _zone([".....", ".....", "..H..", ".....", "....."])
	Liquids.pour(z, Vector2i(2, 2), "water", 150)
	assert_int(Liquids.drams(z, Vector2i(2, 2))).is_equal(100)
	assert_int(Liquids.drams(z, Vector2i(2, 1))).is_equal(50)  # north first
	assert_int(Liquids.drams(z, Vector2i(3, 2))).is_equal(0)
	Liquids.pour(z, Vector2i(2, 2), "water", 260)
	assert_int(Liquids.drams(z, Vector2i(2, 1))).is_equal(100)
	assert_int(Liquids.drams(z, Vector2i(3, 2))).is_equal(100)  # then east
	assert_int(Liquids.drams(z, Vector2i(2, 3))).is_equal(100)  # then south
	assert_int(Liquids.drams(z, Vector2i(1, 2))).is_equal(10)  # then west: 260 = 50 + 100 + 100 + 10
	# Walls take nothing; past the four neighbours it runs away.
	var walled := _zone(["#####", "##.##", "#.H.#", "##.##", "#####"])
	Liquids.pour(walled, Vector2i(2, 2), "lamp_oil", 1000)
	assert_int(Liquids.drams(walled, Vector2i(2, 2))).is_equal(100)
	assert_int(Liquids.drams(walled, Vector2i(2, 0))).is_equal(0)
	# Pools survive a save.
	var back := Zone.from_dict(JSON.parse_string(JSON.stringify(z.to_dict())), db)
	assert_int(Liquids.drams(back, Vector2i(1, 2))).is_equal(10)


func test_fill_from_the_sea() -> void:
	var z := _zone(["H~~", "..."])
	var skin := TestKit.hand(z, ["waterskin"])[0]
	var held := (z.entities[skin] as Entity).get_part("LiquidContainer") as LiquidContainer
	assert_str(held.liquid).is_equal("water")
	assert_int(held.drams).is_equal(64)
	_ok(z, {"type": "pour", "item": skin, "to": Vector2i(0, 1)})
	assert_int(held.drams).is_equal(0)
	assert_int(Liquids.drams(z, Vector2i(0, 1))).is_equal(64)
	_ok(z, {"type": "fill", "item": skin, "from": Vector2i(1, 0)})
	assert_str(held.liquid).is_equal("seawater")
	assert_int(held.drams).is_equal(64)
	assert_str(str(z.act({"type": "fill", "item": skin, "from": Vector2i(2, 1)})["reason"])).is_equal("out_of_reach")


func test_entering_a_pool_coats_you() -> void:
	var z := _zone(["H....", "....."])
	Liquids.pour(z, Vector2i(1, 0), "lamp_oil", 30)
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	var fx := Effects.of(z.hero())
	assert_bool(fx.has("oily")).is_true()
	_ok(z, {"type": "step", "to": Vector2i(2, 0)})
	assert_bool(fx.has("oily")).is_true()  # it lasts 10 turns after you leave
	for i in 11:
		_ok(z, {"type": "wait"})
	assert_bool(fx.has("oily")).is_false()
	# Walking into water rinses oil off and makes you wet.
	Liquids.pour(z, Vector2i(1, 0), "lamp_oil", 30)
	Liquids.pour(z, Vector2i(3, 0), "water", 30)
	_ok(z, {"type": "step", "to": Vector2i(1, 0)})
	_ok(z, {"type": "step", "to": Vector2i(2, 0)})
	_ok(z, {"type": "step", "to": Vector2i(3, 0)})
	assert_bool(fx.has("wet")).is_true()
	assert_bool(fx.has("oily")).is_false()
	# A creature that walks in is coated too.
	var hound := db.blueprints.spawn("rail_hound", "hound")
	z.add(hound, Vector2i(4, 1))
	Liquids.pour(z, Vector2i(4, 1), "water", 30)
	Liquids.coat(z, hound)
	assert_bool(Effects.of(hound).has("wet")).is_true()


func test_thrown_flask_spills_where_it_lands() -> void:
	var z := _zone(["H.....", "......"])
	var flask := TestKit.hand(z, ["lamp_oil_flask"])[0]
	_ok(z, {"type": "throw", "item": flask, "to": Vector2i(4, 0)})
	assert_int(Liquids.drams(z, Vector2i(4, 0))).is_equal(32)
	assert_str(Liquids.main(z, Vector2i(4, 0))).is_equal("lamp_oil")
	assert_bool(z.entities.has(flask)).is_false()  # the flask broke
	# A waterskin is stoppered leather: it lands whole and keeps its water.
	var skin := TestKit.hand(z, ["waterskin"])[0]
	_ok(z, {"type": "throw", "item": skin, "to": Vector2i(2, 1)})
	assert_int(Liquids.drams(z, Vector2i(2, 1))).is_equal(0)
	assert_bool(z.entities.has(skin)).is_true()


func test_pool_properties_from_its_thirds() -> void:
	var z := _zone(["H....."])
	Liquids.pour(z, Vector2i(1, 0), "water", 60)
	Liquids.pour(z, Vector2i(1, 0), "lamp_oil", 40)
	assert_bool(Liquids.is_flammable(z, Vector2i(1, 0))).is_true()
	assert_bool(Liquids.is_conductive(z, Vector2i(1, 0))).is_true()
	Liquids.pour(z, Vector2i(2, 0), "water", 80)
	Liquids.pour(z, Vector2i(2, 0), "lamp_oil", 20)
	assert_bool(Liquids.is_flammable(z, Vector2i(2, 0))).is_false()
	Liquids.pour(z, Vector2i(3, 0), "blood", 10)
	assert_bool(Liquids.is_conductive(z, Vector2i(3, 0))).is_false()
	assert_bool(Liquids.is_flammable(z, Vector2i(3, 0))).is_false()
	# The sea is endless seawater.
	var shore := _zone(["H%~"])
	assert_bool(Liquids.is_conductive(shore, Vector2i(1, 0))).is_true()
	assert_str(Liquids.main(shore, Vector2i(2, 0))).is_equal("seawater")
	assert_str(Liquids.describe(z, Vector2i(1, 0))).is_equal("Water and lamp oil (100 drams): it will burn; it carries lightning.")
