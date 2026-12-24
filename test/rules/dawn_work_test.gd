extends GdUnitTestSuite
## Q7 Task 6: each dawn's work. At 06:00 every worked building does its job once from your
## stockpiles: a workbench turns 1 cloth and 1 timber into a torch, a forge 1 timber and 1 scrap iron
## into 6 arrows. It counts every dawn that passes, asleep or while the hub is frozen. A job that
## lacks materials does nothing and says why. A worked infirmary mends crippled parts within reach.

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
	return Buildings.raise(z, z.hero_id, kind, at)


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
	var bench := _put(z, "workbench", Vector2i(3, 0))
	(bench.get_part("Building") as Building).worker = _worker(z, Vector2i(4, 1)).id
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
	var bench := _put(z, "workbench", Vector2i(3, 0))
	(bench.get_part("Building") as Building).worker = _worker(z, Vector2i(4, 1)).id
	_fill(z, pile, ["cloth", "timber", "cloth", "timber"])
	z.catch_up(z.now + 3 * Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)
	assert_int(Crafting.count(z, pile, "torch")).is_equal(2)
	assert_str(Hub.work_words(z, bench)).contains("needs 1 cloth and 1 timber")


func test_nobody_working_means_nothing_made() -> void:
	var z := _hub()
	var pile := _put(z, "stockpile", Vector2i(0, 0))
	var bench := _put(z, "workbench", Vector2i(3, 0))
	_fill(z, pile, ["cloth", "timber"])
	z.catch_up(z.now + 2 * Zone.TICKS_PER_TURN)
	assert_int(Crafting.count(z, pile, "torch")).is_equal(0)
	assert_str(Hub.work_words(z, bench)).contains("Nobody works it")


func test_a_worked_forge_makes_arrows_at_dawn() -> void:
	var z := _hub()
	var pile := _put(z, "stockpile", Vector2i(0, 0))
	var forge := _put(z, "forge", Vector2i(3, 0))
	(forge.get_part("Building") as Building).worker = _worker(z, Vector2i(4, 1)).id
	_fill(z, pile, ["scrap_iron", "timber"])
	z.act({"type": "wait"})
	z.act({"type": "wait"})
	assert_int(Crafting.count(z, pile, "arrow")).is_equal(6)


func test_a_worked_infirmary_mends_crippled_parts_at_dawn() -> void:
	var z := _hub()
	var infirmary := _put(z, "infirmary", Vector2i(3, 4))
	var body := (z.hero().get_part("Anatomy") as Anatomy).body
	body.part("arm_l").hp = 0
	body.part("arm_l").wounds.append("crippled")
	z.hero().pos = Vector2i(2, 6)
	z.act({"type": "wait"})
	z.act({"type": "wait"})
	assert_bool(body.part("arm_l").is_crippled()).is_true()
	(infirmary.get_part("Building") as Building).worker = _worker(z, Vector2i(7, 6)).id
	z.catch_up(z.now + Zone.TURNS_PER_DAY * Zone.TICKS_PER_TURN)
	assert_bool(body.part("arm_l").is_crippled()).is_false()
	assert_bool(body.part("arm_l").wounds.has("scar")).is_false()
	assert_int(body.part("arm_l").hp).is_greater_equal(1)
