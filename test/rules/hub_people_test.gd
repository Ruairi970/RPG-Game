extends GdUnitTestSuite
## Q7 Task 5: islanders live and work at the hub (the city-builder half). Someone who follows you
## to the hub can take a free bed in a shelter; then they live there on a day the hub writes. They
## can work a building within 6 steps of their bed. Following you again, or dying, frees the bed.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _world() -> World:
	var hero: Hero = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	var w := World.new_game(hero, db, "brockley", 12 * 60)
	var z := w.active
	for eid: String in z.entities.keys():
		var e: Entity = z.entities[eid]
		if e.blueprint == "stone_warden":
			z.entities.erase(eid)
		elif e.has_part("Sanctuary"):
			(e.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
			z.hero().pos = e.pos + Vector2i(0, 2)
	var cathal: Entity = Zones.build_zone("church_bay", db).entities["cathal"]
	z.add(cathal, z.place_near(cathal, z.hero().pos + Vector2i(-1, 0)))
	(cathal.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": z.hero_id})
	z.plan_all()
	return w


func _put(z: Zone, kind: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn((db.buildings[kind] as BuildingDef).blueprint, "test_%s_%d" % [kind, z.entities.size()])
	(e.get_part("Building") as Building).kind = kind
	(e.get_part("Building") as Building).owner = z.hero_id
	z.add(e, at)
	return e


func _choice(w: World, id: String) -> Dictionary:
	for c: Dictionary in Talk.view(w)["choices"]:
		if str(c["id"]) == id:
			return c
	return {}


func _move_in(w: World) -> Entity:
	var z := w.active
	var shelter := _put(z, "shelter", z.hero().pos + Vector2i(2, 0))
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_live")
	return shelter


func test_live_here_needs_a_free_bed() -> void:
	var w := _world()
	Talk.open(w, "cathal")
	var live := _choice(w, "hub_live")
	assert_bool(live["enabled"]).is_false()
	assert_str(str(live["why"])).contains("no free bed")
	var shelter := _put(w.active, "shelter", w.active.hero().pos + Vector2i(2, 0))
	Talk.open(w, "cathal")
	assert_bool(_choice(w, "hub_live")["enabled"]).is_true()
	Talk.choose(w, "hub_live")
	assert_bool((shelter.get_part("Building") as Building).residents.has("cathal")).is_true()
	var cathal: Entity = w.active.entities["cathal"]
	assert_str((cathal.get_part("Brain") as Brain).leader()).is_equal("")
	var schedule := cathal.get_part("Schedule") as Schedule
	assert_bool(TileGrid.is_adjacent(schedule.home, shelter.pos)).is_true()
	assert_that(schedule.entry_at(22 * 60)["at"]).is_equal(schedule.home)


func test_work_a_building_near_their_bed() -> void:
	var w := _world()
	var z := w.active
	var shelter := _move_in(w)
	var bench := _put(z, "workbench", shelter.pos + Vector2i(0, 2))
	var far_bench := _put(z, "workbench", shelter.pos + Vector2i(-9, 0))
	_put(z, "forge", shelter.pos + Vector2i(0, -2))
	Talk.open(w, "cathal")
	assert_bool(_choice(w, "hub_work:" + bench.id)["enabled"]).is_true()
	var far := _choice(w, "hub_work:" + far_bench.id)
	assert_bool(far["enabled"]).is_false()
	assert_str(str(far["why"])).contains("within 6")
	for c: Dictionary in Talk.view(w)["choices"]:
		assert_bool(str(c["id"]).contains("forge")).is_false()
	Talk.choose(w, "hub_work:" + bench.id)
	assert_str((bench.get_part("Building") as Building).worker).is_equal("cathal")
	var entry := ((z.entities["cathal"] as Entity).get_part("Schedule") as Schedule).entry_at(10 * 60)
	assert_bool(TileGrid.is_adjacent(entry["at"], bench.pos)).is_true()
	assert_str(str(entry["activity"])).contains("workbench")


func test_following_you_again_frees_the_bed_and_the_job() -> void:
	var w := _world()
	var z := w.active
	var shelter := _move_in(w)
	var bench := _put(z, "workbench", shelter.pos + Vector2i(0, 2))
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_work:" + bench.id)
	w.hero_data.flags["will_follow:cathal"] = true
	Talk.open(w, "cathal")
	Talk.choose(w, "base_follow")
	assert_bool((shelter.get_part("Building") as Building).residents.is_empty()).is_true()
	assert_str((bench.get_part("Building") as Building).worker).is_equal("")


func test_a_death_frees_the_bed_and_the_job() -> void:
	var w := _world()
	var z := w.active
	var shelter := _move_in(w)
	var bench := _put(z, "workbench", shelter.pos + Vector2i(0, 2))
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_work:" + bench.id)
	w.talking = {}
	z.hurt(z.entities["cathal"], "head", 99, null)
	assert_bool(z.is_alive(z.entities["cathal"])).is_false()
	assert_bool((shelter.get_part("Building") as Building).residents.is_empty()).is_true()
	assert_str((bench.get_part("Building") as Building).worker).is_equal("")
