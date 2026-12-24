extends GdUnitTestSuite
## Bones 3, Task 1: Caves of Qud's goal stack. The top goal's next step is the shown intent.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hero() -> Hero:
	return Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"] as Hero


func _zone(rows: Array) -> Zone:
	var z := Zone.new()
	z.now = 12 * 60 * Zone.TICKS_PER_TURN  # noon: these fights assume daylight (Q6 light)
	z.id = "test"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(rows))
	z.hero_data = _hero()
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	return z


func _add(z: Zone, blueprint: String, eid: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn(blueprint, eid)
	z.add(e, at)
	z.plan_all()
	return e


func _kinds(e: Entity) -> PackedStringArray:
	var out := PackedStringArray()
	for g: Dictionary in (e.get_part("Brain") as Brain).goals:
		out.append(str(g["kind"]))
	return out


func test_seeing_hostile_pushes_kill() -> void:
	var z := _zone(["H.......", "........"])
	var hound := _add(z, "rail_hound", "hound", Vector2i(5, 0))
	var top := (hound.get_part("Brain") as Brain).top_goal()
	assert_str(str(top["kind"])).is_equal("kill")
	assert_str(str(top["target"])).is_equal(z.hero_id)
	assert_str(str(z.intent_of("hound")["kind"])).is_equal("move")


func test_lost_target_moves_to_last_seen_then_pops() -> void:
	# The hound sees the hero along the bottom row, then the hero steps behind the wall.
	var z := _zone(["H.#.....", "..#.....", "........"])
	var hound := _add(z, "rail_hound", "hound", Vector2i(6, 2))
	z.hero().pos = Vector2i(0, 2)
	z.plan_all()
	assert_str(str((hound.get_part("Brain") as Brain).top_goal()["kind"])).is_equal("kill")
	var seen := z.hero().pos
	z.hero().pos = Vector2i(0, 0)
	z.plan_all()
	var top := (hound.get_part("Brain") as Brain).top_goal()
	assert_str(str(top["kind"])).is_equal("hunt")
	assert_object(top["to"]).is_equal(seen)
	assert_str(str(z.intent_of("hound")["kind"])).is_equal("move")
	z.now += (Zone.HUNT_TURNS + 1) * Zone.TICKS_PER_TURN
	z.plan_all()
	assert_bool(_kinds(hound).has("hunt")).is_false()


func test_fear_pushes_flee_until_safe() -> void:
	var z := _zone(["H...........", "............"])
	var cathal := _add(z, "islander", "cathal", Vector2i(3, 0))
	var ram := _add(z, "system_ram", "ram", Vector2i(6, 0))
	z.plan_all()
	assert_str(str((cathal.get_part("Brain") as Brain).top_goal()["kind"])).is_equal("flee")
	assert_str(str(z.intent_of("cathal")["kind"])).is_equal("flee")
	ram.pos = Vector2i(11, 1)
	(ram.get_part("Brain") as Brain).sight = 1
	z.grid = TileGrid.from_layout(PackedStringArray(["H......#....", ".......#...."]))
	z.plan_all()
	assert_bool(_kinds(cathal).has("flee")).is_false()


func test_wander_and_guard_without_goals() -> void:
	var z := _zone(["H.........", "..........", ".........."])
	var post := _add(z, "islander", "post", Vector2i(8, 2))
	var brain := post.get_part("Brain") as Brain
	brain.push_goal({"kind": "guard", "at": Vector2i(5, 1), "radius": 1})
	z.plan_all()
	assert_str(str(z.intent_of("post")["kind"])).is_equal("move")
	post.pos = Vector2i(5, 1)
	z.plan_all()
	assert_str(str(z.intent_of("post")["kind"])).is_equal("wait")
	assert_str(z.describe_intent("post")).contains("uarding")
	brain.clear_goals()
	brain.push_goal({"kind": "wander", "at": Vector2i(5, 1), "radius": 2})
	var seen := {}
	for i in 8:
		z.plan_all()
		var it := z.intent_of("post")
		assert_bool(["move", "wait"].has(str(it["kind"]))).is_true()
		if str(it["kind"]) == "move":
			var step: Vector2i = it["step"]
			assert_int(TileGrid.distance(step, Vector2i(5, 1))).is_less_equal(2)
			seen[step] = true
			post.pos = step
		z.now += Zone.TICKS_PER_TURN
	assert_int(seen.size()).is_greater(1)
	# Deterministic: the same start gives the same walk.
	var again := _zone(["H.........", "..........", ".........."])
	var twin := _add(again, "islander", "post", Vector2i(5, 1))
	(twin.get_part("Brain") as Brain).push_goal({"kind": "wander", "at": Vector2i(5, 1), "radius": 2})
	again.plan_all()
	post.pos = Vector2i(5, 1)
	z.now = again.now
	z.plan_all()
	assert_object(z.intent_of("post").get("step")).is_equal(again.intent_of("post").get("step"))


func test_follow_survives_a_fight_and_a_crossing() -> void:
	var z := _zone(["H.......", "........", "........"])
	var maren := _add(z, "islander", "maren", Vector2i(1, 1))
	var brain := maren.get_part("Brain") as Brain
	brain.fears = PackedStringArray()
	brain.tags = PackedStringArray()
	brain.push_goal({"kind": "follow", "leader": z.hero_id})
	var hound := _add(z, "rail_hound", "hound", Vector2i(4, 1))
	z.plan_all()
	assert_str(str(brain.top_goal()["kind"])).is_equal("kill")
	z.hurt(hound, "head", 99, z.hero())
	z.plan_all()
	assert_str(brain.leader()).is_equal(z.hero_id)
	# The hero leaves the zone (it freezes and catches up without them): the order stands.
	var moving := z.remove_entity(z.hero_id)
	z.catch_up(z.now + 10 * Zone.TICKS_PER_TURN)
	assert_str(brain.leader()).is_equal("hero")
	assert_int(moving.size()).is_greater(0)
