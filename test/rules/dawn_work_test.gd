extends GdUnitTestSuite
## Q7 Task 6: each dawn's work. At 06:00 every worked building does its job once from your
## stockpiles: a workbench turns 1 cloth and 1 timber into a torch. It counts every dawn that
## passes, in sleep or while the hub is frozen. A job that lacks materials does nothing and says
## why. A worked infirmary heals crippled parts in the next sleep.

var db: ContentDB


func before_test() -> void:
	db = ContentDB.load_default()


func _hub(minute := 5 * 60 + 59) -> Zone:
	var z := Zone.new()
	z.now = minute * Zone.TICKS_PER_TURN
	z.id = "test_hub"
	z.db = db
	z.grid = TileGrid.from_layout(PackedStringArray(["............", "............", "............", "............", "............", "............", "H..........."]))
	z.hero_data = Hero.create(db, "h", "T", "butcher", "ordinary", PackedStringArray(), "coppervein", "breaker")["hero"]
	z.add(Zone.hero_entity(z.hero_data, db), z.grid.markers["H"][0], true)
	var heart := db.blueprints.spawn("heart_stone", "heart")
	z.add(heart, Vector2i(6, 3))
	(heart.get_part("Sanctuary") as Sanctuary).claimed_by = z.hero_id
	z.plan_all()
	z.ticked_turn = z.turn()  # as in play: the clock has been running
	return z


func _put(z: Zone, kind: String, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn((db.buildings[kind] as BuildingDef).blueprint, "test_%s_%d" % [kind, z.entities.size()])
	(e.get_part("Building") as Building).kind = kind
	(e.get_part("Building") as Building).owner = z.hero_id
	var pile := e.get_part("ItemContainer") as ItemContainer
	if pile != null:
		pile.owner = z.hero_id
	z.add(e, at)
	return e


func _worker(z: Zone, at: Vector2i) -> Entity:
	var e := db.blueprints.spawn("islander", "test_worker_%d" % z.entities.size())
	z.add(e, at)
	return e


func _fill(z: Zone, pile: Entity, what: Array) -> void:
	for bp: String in what:
		z.give(pile, db.blueprints.spawn(bp, "test_%s_%d" % [bp, z.entities.size()]))


func test_a_worked_workbench_makes_a_torch_at_dawn() -> void:
	var z := _hub()
	var pile := _put(z, "stockpile", Vector2i(0, 0))
	var bench := _put(z, "workbench", Vector2i(2, 0))
	(bench.get_part("Building") as Building).worker = _worker(z, Vector2i(2, 1)).id
	_fill(z, pile, ["cloth", "timber"])
	z.act({"type": "wait"})
	z.act({"type": "wait"})
	assert_int(z.minute_of_day()).is_greater_equal(6 * 60)
	assert_int(Crafting.count(z, pile, "torch")).is_equal(1)
	assert_int(Crafting.count(z, pile, "cloth")).is_equal(0)
	assert_int(z.deeds.of_type("work_done").size()).is_equal(1)


func test_every_dawn_counts_while_the_hub_is_frozen() -> void:
	var z := _hub(12 * 60)
	var pile := _put(z, "stockpile", Vector2i(0, 0))
	var bench := _put(z, "workbench", Vector2i(2, 0))
	(bench.get_part("Building") as Building).worker = _worker(z, Vector2i(2, 1)).id
	_fill(z, pile, ["cloth", "timber", "cloth", "timber"])
	z.catch_up(z.now + 3 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)
	assert_int(Crafting.count(z, pile, "torch")).is_equal(2)
	assert_str(Hub.work_words(z, bench)).contains("needs 1 cloth and 1 timber")


func test_nobody_working_means_nothing_made() -> void:
	var z := _hub()
	var pile := _put(z, "stockpile", Vector2i(0, 0))
	var bench := _put(z, "workbench", Vector2i(2, 0))
	_fill(z, pile, ["cloth", "timber"])
	z.catch_up(z.now + 2 * Zone.TICKS_PER_TURN)
	assert_int(Crafting.count(z, pile, "torch")).is_equal(0)
	assert_str(Hub.work_words(z, bench)).contains("Nobody works it")


func test_a_worked_infirmary_heals_crippled_parts_in_sleep() -> void:
	var z := _hub(22 * 60)
	var shelter := _put(z, "shelter", Vector2i(1, 5))
	var infirmary := _put(z, "infirmary", Vector2i(3, 4))
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	body.part("arm_l").hp = 0
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).is_true()
	assert_int(body.part("arm_l").hp).is_equal(0)
	(infirmary.get_part("Building") as Building).worker = _worker(z, Vector2i(4, 4)).id
	z.now = (z.turn() + 16 * 60) * Zone.TICKS_PER_TURN
	z.ticked_turn = z.turn()
	assert_bool(z.act({"type": "sleep", "target": shelter.id})["ok"]).override_failure_message("second sleep").is_true()
	assert_int(body.part("arm_l").hp).is_equal(body.part("arm_l").max_hp)
	assert_bool(body.part("arm_l").wounds.has("scar")).is_true()
