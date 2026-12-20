extends GdUnitTestSuite
## Q6 Task 3: light and night (Caves of Qud's light sources). Daylight 06:00 to 20:59, dusk to
## 21:59, night to 05:59. Outside light, sight is capped at 4 at dusk and 2 at night; a lit torch
## lights 4 tiles around it.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero(traits: PackedStringArray = []) -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", traits, "coppervein", "breaker")["hero"] as Hero


func _zone(minute: int, hero: Hero = null) -> Zone:
	var z := Zone.new()
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray([
		"H.............",
		"..............",
		"..............",
		"......#.......",
		"..............",
	]))
	z.now = minute * Zone.TICKS_PER_TURN
	z.hero_data = hero if hero != null else _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	z.plan_all()
	return z


func test_daylight_dusk_and_night_caps() -> void:
	assert_int(Light.ambient_cap(6 * 60)).is_equal(Light.NO_CAP)
	assert_int(Light.ambient_cap(20 * 60 + 59)).is_equal(Light.NO_CAP)
	assert_int(Light.ambient_cap(21 * 60)).is_equal(4)
	assert_int(Light.ambient_cap(21 * 60 + 59)).is_equal(4)
	assert_int(Light.ambient_cap(22 * 60)).is_equal(2)
	assert_int(Light.ambient_cap(5 * 60 + 59)).is_equal(2)
	assert_str(Light.phase(12 * 60)).is_equal("day")
	assert_str(Light.phase(21 * 60 + 30)).is_equal("dusk")
	assert_str(Light.phase(23 * 60)).is_equal("night")
	# How far you can see something standing on a tile: the cap applies to unlit tiles only.
	var z := _zone(23 * 60)
	assert_int(Light.sight_to(z, null, Vector2i(5, 1), 8)).is_equal(2)
	var day := _zone(12 * 60)
	assert_int(Light.sight_to(day, null, Vector2i(5, 1), 8)).is_equal(8)


func test_torch_lights_radius_four_and_burns_down() -> void:
	var z := _zone(23 * 60)
	var torch := TestKit.hand(z, ["torch"])[0]
	assert_bool(Light.is_lit(z, Vector2i(2, 0))).is_false()
	var r := z.act({"type": "light", "item": torch})
	assert_bool(r["ok"]).override_failure_message(str(r)).is_true()
	assert_bool(Light.is_lit(z, Vector2i(0, 0))).is_true()
	assert_bool(Light.is_lit(z, Vector2i(4, 0))).is_true()
	assert_bool(Light.is_lit(z, Vector2i(5, 0))).is_false()
	assert_int(Light.sight_to(z, null, Vector2i(4, 0), 8)).is_equal(8)  # lit: full sight
	# A dropped torch lights where it lies.
	z.act({"type": "drop", "item": torch})
	z.hero().pos = Vector2i(13, 4)
	assert_bool(Light.is_lit(z, Vector2i(3, 0))).is_true()
	assert_bool(Light.is_lit(z, Vector2i(13, 4))).is_false()
	# It burns for 300 turns, then goes out for good.
	var flame := (z.entities[torch] as Entity).get_part("LightSource") as LightSource
	assert_int(flame.turns_left).is_equal(LightSource.BURN_TURNS - 2)  # lighting and dropping took a turn each
	z.now += 300 * Zone.TICKS_PER_TURN
	z.advance()
	assert_bool(flame.lit).is_false()
	assert_bool(Light.is_lit(z, Vector2i(0, 0))).is_false()
	z.hero().pos = Vector2i(0, 1)
	z.give(z.hero(), z.entities[torch])
	assert_str(str(z.act({"type": "light", "item": torch})["reason"])).is_equal("burnt_out")
	assert_str(str(z.act({"type": "light", "item": TestKit.hand(z, ["rock"])[0]})["reason"])).is_equal("not_a_light")


func test_light_respects_walls() -> void:
	var z := _zone(23 * 60)
	z.hero().pos = Vector2i(6, 1)
	z.act({"type": "light", "item": TestKit.hand(z, ["torch"])[0]})
	assert_bool(Light.is_lit(z, Vector2i(6, 2))).is_true()
	assert_bool(Light.is_lit(z, Vector2i(6, 4))).is_false()  # behind the wall at (6, 3)


func test_night_traits_change_the_cap() -> void:
	var eyed := _zone(23 * 60, _hero(PackedStringArray(["night_eyed"])))
	assert_int(Light.sight_to(eyed, eyed.hero(), Vector2i(8, 1), 8)).is_equal(4)
	var blind := _zone(23 * 60, _hero(PackedStringArray(["night_blind"])))
	assert_int(Light.sight_to(blind, blind.hero(), Vector2i(8, 1), 8)).is_equal(1)
	# Traits are the hero's: a creature's night sight is the plain cap.
	assert_int(Light.sight_to(blind, null, Vector2i(8, 1), 8)).is_equal(2)
	# Never more than the viewer's own sight.
	assert_int(Light.sight_to(eyed, eyed.hero(), Vector2i(8, 1), 3)).is_equal(3)
