extends GdUnitTestSuite
## Fixes for what the Q7 play-through (an agent playing the real window, 2026-12-23) found in
## the rules: the island's salvage could not pay for the hub, and someone who lived at the hub
## could not be asked to leave it.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _add(into: Dictionary, what: Dictionary, times := 1) -> void:
	for bp: String in what:
		into[bp] = int(into.get(bp, 0)) + int(what[bp]) * times


func test_the_island_salvage_pays_for_every_building_and_a_days_work() -> void:
	var found := {}
	for zone_id: String in ["church_bay", "brockley", "east_light"]:
		var z := Zones.build_zone(zone_id, db)
		for e: Entity in z.entities.values():
			var y := e.get_part("Yield") as Yield
			if y != null and e.pos != Zone.CARRIED and not Zone.is_light(e) and not e.has_part("ItemContainer"):
				_add(found, y.yields)
	var needed := {}
	for kind: String in db.buildings:
		var def: BuildingDef = db.buildings[kind]
		_add(needed, def.cost)
		_add(needed, def.job.get("uses", {}))
	for bp: String in needed:
		assert_int(int(found.get(bp, 0))).override_failure_message("%s: the island has %d, the hub needs %d" % [bp, int(found.get(bp, 0)), int(needed[bp])]).is_greater_equal(int(needed[bp]))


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
	var shelter := db.blueprints.spawn("shelter", "test_shelter")
	(shelter.get_part("Building") as Building).kind = "shelter"
	(shelter.get_part("Building") as Building).owner = z.hero_id
	z.add(shelter, z.hero().pos + Vector2i(2, 0))
	z.plan_all()
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_live")
	return w


func _choice(w: World, id: String) -> Dictionary:
	for c: Dictionary in Talk.view(w)["choices"]:
		if str(c["id"]) == id:
			return c
	return {}


func test_someone_living_here_can_move_out() -> void:
	var w := _world()
	var cathal: Entity = w.active.entities["cathal"]
	assert_object(Hub.home_of(w.active, "cathal")).is_not_null()
	Talk.open(w, "cathal")
	assert_bool(bool(_choice(w, "hub_move_out").get("enabled", false))).is_true()
	Talk.choose(w, "hub_move_out")
	assert_object(Hub.home_of(w.active, "cathal")).is_null()
	assert_str(str((cathal.get_part("Schedule") as Schedule).entry_at(7 * 60)["activity"])).is_equal("mending nets")
	assert_int(w.active.deeds.of_type("moved_out").size()).is_equal(1)


func test_someone_living_here_can_be_asked_to_come_along() -> void:
	var w := _world()
	Talk.open(w, "cathal")
	assert_bool(bool(_choice(w, "base_follow").get("enabled", false))).is_true()
