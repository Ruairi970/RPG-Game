extends GdUnitTestSuite
## Fixes for what the Q7 whole-branch review found: a hub you leave did no dawn work, taking a
## lying thing apart ignored its owner and lost what it held, moving in wiped an islander's own
## day for good, and taking a building down left its people pointing at it.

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
	z.plan_all()
	return w


func _cathal(w: World) -> Entity:
	var z := w.active
	var cathal: Entity = Zones.build_zone("church_bay", db).entities["cathal"]
	z.add(cathal, z.place_near(cathal, z.hero().pos + Vector2i(-1, 0)))
	(cathal.get_part("Brain") as Brain).push_goal({"kind": "follow", "leader": z.hero_id})
	z.plan_all()
	return cathal


func _put(z: Zone, kind: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn((db.buildings[kind] as BuildingDef).blueprint, "test_%s_%d" % [kind, z.entities.size()])
	(e.get_part("Building") as Building).kind = kind
	(e.get_part("Building") as Building).owner = z.hero_id
	var pile := e.get_part("ItemContainer") as ItemContainer
	if pile != null:
		pile.owner = z.hero_id
	z.add(e, at)
	return e


## The first open tile at or after `from`, going east then south.
func _open(z: Zone, from: Vector2i) -> Vector2i:
	for dy in 4:
		for dx in 8:
			var p := from + Vector2i(dx, dy)
			if z.grid.in_bounds(p) and not z.grid.blocks_move(p) and z.blocker(p) == "" and z.at(p).is_empty():
				return p
	return from


func test_a_hub_you_leave_works_every_dawn_you_are_away() -> void:
	var w := _world()
	var z := w.active
	var here := z.hero().pos
	var pile := _put(z, "stockpile", _open(z, here + Vector2i(2, 0)))
	var bench := _put(z, "workbench", _open(z, pile.pos + Vector2i(1, 0)))
	var worker := db.blueprints.spawn("islander", "test_worker")
	z.add(worker, _open(z, bench.pos + Vector2i(0, 1)))
	assert_bool(z.entities.has(pile.id) and z.entities.has(bench.id) and z.entities.has(worker.id)).is_true()
	(bench.get_part("Building") as Building).worker = worker.id
	for bp: String in ["cloth", "timber", "cloth", "timber", "cloth", "timber"]:
		z.give(pile, db.blueprints.spawn(bp, "test_%s_%d" % [bp, z.entities.size()]))
	var t := z.now
	w.enter("church_bay", Vector2i(2, 2), t)
	w.enter("brockley", here, t + 3 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)
	assert_str(w.active.id).is_equal("brockley")
	assert_int(Crafting.count(w.active, w.active.entities[pile.id], "torch")).is_equal(3)


func test_a_chest_someone_owns_is_not_taken_apart() -> void:
	var hero: Hero = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	var w := World.new_game(hero, db, "church_bay", 12 * 60)
	var z := w.active
	var chest: Entity = z.entities["boathouse_chest"]
	for d: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var p := chest.pos + d
		if not z.grid.blocks_move(p) and z.blocker(p) == "":
			z.hero().pos = p
			break
	assert_bool(TileGrid.is_adjacent(z.hero().pos, chest.pos)).is_true()
	assert_str(Crafting.take_apart(z, z.hero(), "boathouse_chest")).is_equal("not_yours")
	assert_bool(z.entities.has("boathouse_chest")).is_true()


func test_taking_apart_a_box_spills_what_it_held() -> void:
	var w := _world()
	var z := w.active
	var box := db.blueprints.spawn("chest", "test_box")
	z.add(box, z.hero().pos + Vector2i(1, 0))
	var rope := db.blueprints.spawn("rope", "test_rope")
	z.give(box, rope)
	assert_str(Crafting.take_apart(z, z.hero(), "test_box")).is_equal("")
	assert_bool(z.entities.has("test_rope")).is_true()
	assert_object(z.entities["test_rope"].pos).is_equal(z.hero().pos + Vector2i(1, 0))


func test_moving_out_gives_back_their_own_day() -> void:
	var w := _world()
	var cathal := _cathal(w)
	var schedule := cathal.get_part("Schedule") as Schedule
	var own_home := schedule.home
	var own_day: Array = schedule.entries.duplicate(true)
	_put(w.active, "shelter", w.active.hero().pos + Vector2i(2, 0))
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_live")
	assert_object(schedule.home).is_not_equal(own_home)
	w.hero_data.flags["will_follow:cathal"] = true  # he agreed to come along before (the quest's reward)
	Talk.open(w, "cathal")
	Talk.choose(w, "base_follow")
	assert_object(schedule.home).is_equal(own_home)
	assert_array(schedule.entries).is_equal(own_day)


func test_their_own_day_survives_a_save() -> void:
	var w := _world()
	var cathal := _cathal(w)
	var own_day: Array = (cathal.get_part("Schedule") as Schedule).entries.duplicate(true)
	_put(w.active, "shelter", w.active.hero().pos + Vector2i(2, 0))
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_live")
	var z := Zone.from_dict(JSON.parse_string(JSON.stringify(w.active.to_dict())), db)
	Hub.move_out(z, "cathal")
	assert_array((z.entities["cathal"].get_part("Schedule") as Schedule).entries).is_equal(own_day)


func test_taking_down_a_shelter_moves_its_people_out() -> void:
	var w := _world()
	var z := w.active
	var cathal := _cathal(w)
	var own_day: Array = (cathal.get_part("Schedule") as Schedule).entries.duplicate(true)
	var shelter := _put(z, "shelter", z.hero().pos + Vector2i(1, 0))
	var bench := _put(z, "workbench", _open(z, z.hero().pos + Vector2i(3, 0)))
	assert_bool(z.entities.has(shelter.id) and z.entities.has(bench.id)).is_true()
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_live")
	Talk.open(w, "cathal")
	Talk.choose(w, "hub_work:" + bench.id)
	assert_str((bench.get_part("Building") as Building).worker).is_equal("cathal")
	assert_str(Buildings.take_down(z, z.hero(), shelter.id)).is_equal("")
	assert_str((bench.get_part("Building") as Building).worker).is_equal("")
	assert_array((cathal.get_part("Schedule") as Schedule).entries).is_equal(own_day)
