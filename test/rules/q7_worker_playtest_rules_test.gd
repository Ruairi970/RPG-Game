extends GdUnitTestSuite
## Fixes for what the worker's play-through of the Q7 rework (the real window, 2026-12-24) found in
## the rules: people whose shelter came down were left in the hub on their home zone's day, the
## forge could never be worked from a bunk, you could sleep through a fire, an unhurt sleep at dawn
## lasted a day, and nothing said what woke you.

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
	z.hero().pos = Vector2i(17, 12)
	z.plan_all()
	return w


func _move_in(w: World, id: String, blueprint := "islander") -> Entity:
	var z := w.active
	var npc: Entity
	if id == "cathal":
		npc = Zones.build_zone("church_bay", db).entities["cathal"]
	else:
		npc = db.blueprints.spawn(blueprint, id)
	z.add(npc, z.place_near(npc, z.hero().pos + Vector2i(0, 1)))
	(npc.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": z.hero_id})
	z.plan_all()
	w.hero_data.flags["will_follow:" + id] = true
	Talk.open(w, id)
	Talk.choose(w, "hub_live")
	w.talking = {}
	return npc


func test_people_whose_shelter_comes_down_follow_you_again() -> void:
	var w := _world()
	var z := w.active
	var hut := Buildings.raise(z, z.hero_id, "shelter", Vector2i(18, 12))
	var cathal := _move_in(w, "cathal")
	assert_object(Hub.home_of(z, "cathal")).is_equal(hut)
	z.hero().pos = Vector2i(17, 12)
	assert_str(Buildings.take_down(z, z.hero(), hut.id)).is_equal("")
	assert_str((cathal.get_part("Brain") as Brain).leader()).is_equal(z.hero_id)
	var d: Dictionary = z.deeds.of_type("taken_down")[-1]
	assert_array(d["moved_out"]).contains(["cathal"])


func test_someone_moving_out_comes_with_you() -> void:
	var w := _world()
	var z := w.active
	Buildings.raise(z, z.hero_id, "shelter", Vector2i(18, 12))
	var cathal := _move_in(w, "cathal")
	Talk.open(w, "cathal")
	var ids: Array = (Talk.view(w)["choices"] as Array).map(func(c: Dictionary) -> String: return str(c["id"]))
	assert_array(ids).not_contains(["hub_move_out"])  # "Will you come with me?" moves them out
	Talk.choose(w, "base_follow")
	assert_object(Hub.home_of(z, "cathal")).is_null()
	assert_str((cathal.get_part("Brain") as Brain).leader()).is_equal(z.hero_id)
	assert_int(z.deeds.of_type("moved_out").size()).is_equal(1)


func test_work_reach_is_counted_to_the_nearest_tile_of_the_building() -> void:
	var w := _world()
	var z := w.active
	var hut := Buildings.raise(z, z.hero_id, "shelter", Vector2i(18, 12))
	_move_in(w, "cathal")
	var bunk := Hub.home_of(z, "cathal")
	assert_object(bunk).is_equal(hut)
	var forge := Buildings.raise(z, z.hero_id, "forge", Vector2i(25, 14))  # tiles 25..27, 14..15; core 26,14
	var near := Buildings.distance_to(z, forge, hut.pos)
	assert_int(near).is_less_equal(Hub.WORK_REACH)
	assert_int(TileGrid.distance(hut.pos, forge.pos)).is_greater(near)
	Talk.open(w, "cathal")
	var work := (Talk.view(w)["choices"] as Array).filter(func(c: Dictionary) -> bool: return str(c["id"]) == "hub_work:" + forge.id)
	assert_bool(bool(work[0]["enabled"])).is_true()


func test_you_cannot_sleep_while_you_burn() -> void:
	var w := _world()
	var z := w.active
	var t := Fire.temperature(z.hero())
	t.temperature = t.flame_point + 50
	assert_str(Rest.refusal(z, z.hero())).is_equal("on_fire")


func test_unhurt_you_cannot_sleep_away_the_morning() -> void:
	var hero: Hero = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	var w := World.new_game(hero, db, "brockley", 6 * 60)
	var z := w.active
	z.entities.erase("stone_warden")
	z.plan_all()
	assert_str(Rest.refusal(z, z.hero())).is_equal("rested")
	(z.hero().get_part("Anatomy") as Anatomy).body.part("torso").hp -= 2
	assert_str(Rest.refusal(z, z.hero())).is_equal("")


func test_a_burn_is_recorded_with_its_damage_and_the_hover_counts_the_legs() -> void:
	var w := _world()
	var z := w.active
	var h := z.hero()
	var t := Fire.temperature(h)
	t.temperature = t.flame_point
	Liquids.pour(z, h.pos, "lamp_oil", 20)
	Fire._heat_tile(z, h.pos, 1000, "")
	assert_bool(Fire.burning(z, h.pos)).is_true()
	assert_str(Fire.describe(h, z)).is_equal("Burning: 3 a turn")  # 1 to the torso, 1 to each leg
	z.act({"type": "wait"})
	assert_int(z.deeds.of_type("burned").size()).is_greater(0)
	assert_int(int(z.deeds.of_type("burned")[0]["damage"])).is_greater(0)
