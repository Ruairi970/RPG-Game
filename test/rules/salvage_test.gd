extends GdUnitTestSuite
## Q7 Task 2: salvage in the world. Heavy things lying about (driftwood, a broken fence, a
## stove-in boat) can be taken apart where they lie, from beside them, for fixed materials, once.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func test_take_apart_driftwood_where_it_lies() -> void:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["H....", "....."]))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var wood := db.blueprints.spawn("driftwood", "wood")
	z.add(wood, Vector2i(1, 0))
	var far := db.blueprints.spawn("driftwood", "far_wood")
	z.add(far, Vector2i(4, 1))
	z.plan_all()
	assert_bool(z.act({"type": "pick_up", "item": "wood"})["ok"]).is_false()
	assert_str(Crafting.yield_words(z, "wood")).is_equal("Takes apart into 2 timber.")
	assert_bool(z.act({"type": "take_apart", "item": "wood"})["ok"]).is_true()
	assert_int(Crafting.count(z, z.hero(), "timber")).is_equal(2)
	assert_bool(z.entities.has("wood")).is_false()
	assert_str(str(z.act({"type": "take_apart", "item": "far_wood"})["reason"])).is_equal("out_of_reach")


func test_salvage_lies_on_the_island() -> void:
	for spot: Array in [["church_bay", "driftwood"], ["brockley", "broken_fence"], ["east_light", "stove_in_boat"]]:
		var z := Zones.build_zone(spot[0], db)
		var found := false
		for eid: String in z.entities:
			if (z.entities[eid] as Entity).blueprint == spot[1]:
				found = true
		assert_bool(found).override_failure_message("no %s in %s" % [spot[1], spot[0]]).is_true()


func test_a_q6_zone_gains_the_salvage_once() -> void:
	var z := Zones.build_zone("church_bay", db)
	var d := z.to_dict()
	d["built_for"] = 6
	var kept: Array = []
	for ent: Dictionary in d["entities"]:
		if str(ent.get("blueprint", "")) != "driftwood":
			kept.append(ent)
	d["entities"] = kept
	var old := Zone.from_dict(d, db)
	Zones.upgrade(old, db)
	var n := 0
	for eid: String in old.entities:
		if (old.entities[eid] as Entity).blueprint == "driftwood":
			n += 1
	assert_int(n).is_greater(0)
	var again := Zone.from_dict(old.to_dict(), db)
	Zones.upgrade(again, db)
	var m := 0
	for eid: String in again.entities:
		if (again.entities[eid] as Entity).blueprint == "driftwood":
			m += 1
	assert_int(m).is_equal(n)
