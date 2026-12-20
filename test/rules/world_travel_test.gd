extends GdUnitTestSuite
## Bones 2, Task 2: the world map between known places, and the currach across the Sound.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _ok(w: World, action: Dictionary) -> Dictionary:
	var result := w.act(action)
	assert_bool(result["ok"]).override_failure_message("%s failed: %s" % [action, result["reason"]]).is_true()
	return result


func _put(w: World, at: Vector2i) -> void:
	w.active.hero().pos = at
	w.active.plan_all()


func _option(w: World, zone_id: String) -> Dictionary:
	for o: Dictionary in w.travel_options():
		if str(o["zone"]) == zone_id:
			return o
	return {}


func test_travel_needs_a_visited_zone_on_the_same_land() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	assert_str(str(_option(w, "brockley")["reason"])).is_equal("not_visited")
	assert_bool(w.travel("brockley")["ok"]).is_false()
	_put(w, Vector2i(0, 1))
	_ok(w, {"type": "step", "to": Vector2i(-1, 1)})
	_ok(w, {"type": "step", "to": Vector2i(w.active.grid.width, 1)})
	assert_bool(_option(w, "brockley")["ok"]).is_true()
	w.hero_data.visited.append("ballycastle_harbour")
	assert_str(str(_option(w, "ballycastle_harbour")["reason"])).is_equal("across_the_sound")
	assert_str(str(_option(w, "ballycastle_harbour")["name"])).is_equal("Ballycastle harbour")
	var result := w.travel("brockley")
	assert_bool(result["ok"]).is_true()
	assert_str(w.active.id).is_equal("brockley")


func test_travel_refused_with_hostile_in_sight() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 9 * 60)
	w.hero_data.visited.append("brockley")
	w.active.entities["system_ram"].pos = w.active.hero().pos + Vector2i(3, 0)
	w.active.plan_all()
	assert_str(str(_option(w, "brockley")["reason"])).is_equal("hostile_in_sight")
	assert_str(str(w.travel("brockley")["reason"])).is_equal("hostile_in_sight")
	assert_str(w.active.id).is_equal("church_bay")


## Q5 Task 8: each place on the map has a terrain (road 20, grass 30, moor 40, cliff 60 turns);
## travel adds up the places you pass into on the way.
func test_travel_time_adds_terrain() -> void:
	var w := World.new_game(_hero(), db, "brockley", 6 * 60)
	w.active.entities["stone_warden"].pos = Vector2i(13, 19)  # down on the scree, out of sight
	w.active.plan_all()
	w.hero_data.visited.append_array(PackedStringArray(["east_light", "church_bay"]))
	var far := _option(w, "east_light")
	assert_int(int(far["turns"])).is_equal(90)  # Church Bay grass 30 + the East Lighthouse cliff 60
	assert_str(str(far["why"])).is_equal("grass 30 at Church Bay + cliff 60 at the East Lighthouse")
	assert_int(int(_option(w, "church_bay")["turns"])).is_equal(30)
	var before := int(w.active.next_at[w.active.hero_id])
	_ok_travel(w, "east_light")
	assert_str(w.active.id).is_equal("east_light")
	assert_int(int(w.active.next_at[w.active.hero_id]) - before).is_equal(90 * Zone.TICKS_PER_TURN)
	assert_bool(w.frozen.has("brockley")).is_true()
	assert_bool(w.frozen.has("church_bay")).is_false()  # never built: passed through on the map
	# Back the other way it costs the moor of Brockley instead.
	assert_int(int(_option(w, "brockley")["turns"])).is_equal(70)
	for zid: String in Zones.MAP:
		assert_bool(Zones.TERRAIN_TURNS.has(str(Zones.MAP[zid]["terrain"]))).override_failure_message(zid).is_true()


func _ok_travel(w: World, zone_id: String) -> void:
	var result := w.travel(zone_id)
	assert_bool(result["ok"]).override_failure_message("travel %s failed: %s" % [zone_id, result["reason"]]).is_true()


func test_rowing_moves_hero_and_boat_to_the_far_slip() -> void:
	var w := World.new_game(_hero(), db, "ballycastle_harbour", 7 * 60 + 50)
	var boat: Entity = w.active.entities["currach"]
	_put(w, boat.pos + Vector2i(1, 1))
	var before := int(w.active.next_at[w.active.hero_id])
	var result := _ok(w, {"type": "row", "boat": "currach"})
	assert_bool(result["crossed"]).is_true()
	assert_str(w.active.id).is_equal("church_bay")
	var moored: Entity = w.active.entities["currach"]
	assert_object(moored.pos).is_equal(Zones.MOORINGS["church_bay"])
	assert_int(TileGrid.distance(w.active.hero().pos, moored.pos)).is_less_equal(1)
	assert_int(int(w.active.next_at[w.active.hero_id]) - before).is_equal(90 * Zone.TICKS_PER_TURN)
	var left: Array = w.frozen["ballycastle_harbour"]["zone"]["entities"]
	assert_bool(left.any(func(e: Dictionary) -> bool: return str(e["id"]) == "currach")).is_false()
	# The boat waits at Church Bay, so you can row back.
	_ok(w, {"type": "row", "boat": "currach"})
	assert_str(w.active.id).is_equal("ballycastle_harbour")


func test_no_boat_no_crossing() -> void:
	var w := World.new_game(_hero(), db, "church_bay", 6 * 60)
	assert_str(str(w.act({"type": "row", "boat": "currach"})["reason"])).is_equal("no_boat")
	var w2 := World.new_game(_hero(), db, "ballycastle_harbour", 7 * 60 + 50)
	_put(w2, w2.active.entities["currach"].pos + Vector2i(1, 5))
	assert_str(str(w2.act({"type": "row", "boat": "currach"})["reason"])).is_equal("out_of_reach")
	var w3 := World.new_game(_hero(), db, "brockley", 6 * 60)
	w3.hero_data.visited.append("ballycastle_seafront")
	assert_str(str(_option(w3, "ballycastle_seafront")["reason"])).is_equal("across_the_sound")
